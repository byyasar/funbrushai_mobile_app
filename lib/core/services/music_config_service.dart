import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_locales.dart';
import '../utils/beep_wav_generator.dart';
import 'device_config_service.dart';

enum AlertSoundType {
  beep,
  tts,
  shortBeep, // 30 saniyelik kısa bip sesi (sesli yönlendirmenin altına)
}

class UserMusicSelection {
  final String? musicPath;
  final String? musicName;

  const UserMusicSelection({this.musicPath, this.musicName});

  bool get hasValidMusic =>
      musicPath != null && musicPath!.isNotEmpty && File(musicPath!).existsSync();
}

class MusicConfig {
  final String? musicPath;
  final String? musicName;
  final AlertSoundType alertType;
  final String singleTtsText;
  final List<String> intervalTtsTexts;
  final bool useSeparateTexts;
  final double musicVolume;
  final double alertVolume;
  final bool shortBeepEnabled; // Her 30 sn'de bir kez kısa bip (bölge geçişinde)
  final bool hourglassTickEnabled; // Kum saati modunda her saniye tik sesi

  const MusicConfig({
    this.musicPath,
    this.musicName,
    this.alertType = AlertSoundType.tts,
    this.singleTtsText = '',
    this.intervalTtsTexts = const ['', '', '', ''],
    this.useSeparateTexts = false,
    this.musicVolume = 0.8,
    this.alertVolume = 1.0,
    this.shortBeepEnabled = false,
    this.hourglassTickEnabled = false,
  });

  MusicConfig copyWith({
    String? musicPath,
    String? musicName,
    AlertSoundType? alertType,
    String? singleTtsText,
    List<String>? intervalTtsTexts,
    bool? useSeparateTexts,
    double? musicVolume,
    double? alertVolume,
    bool? shortBeepEnabled,
    bool? hourglassTickEnabled,
  }) {
    return MusicConfig(
      musicPath: musicPath ?? this.musicPath,
      musicName: musicName ?? this.musicName,
      alertType: alertType ?? this.alertType,
      singleTtsText: singleTtsText ?? this.singleTtsText,
      intervalTtsTexts: intervalTtsTexts ?? this.intervalTtsTexts,
      useSeparateTexts: useSeparateTexts ?? this.useSeparateTexts,
      musicVolume: musicVolume ?? this.musicVolume,
      alertVolume: alertVolume ?? this.alertVolume,
      shortBeepEnabled: shortBeepEnabled ?? this.shortBeepEnabled,
      hourglassTickEnabled: hourglassTickEnabled ?? this.hourglassTickEnabled,
    );
  }
}

class MusicConfigService {
  static const String _keyMusicPath = 'brushing_music_path';
  static const String _keyMusicName = 'brushing_music_name';
  static const String _keyAlertType = 'brushing_alert_type';
  static const String _keySingleTts = 'brushing_single_tts';
  static const String _keyIntervalTtsPrefix = 'brushing_interval_tts_';
  static const String _keyUseSeparate = 'brushing_use_separate_tts';
  static const String _keyMusicVol = 'brushing_music_vol';
  static const String _keyAlertVol = 'brushing_alert_vol';
  static const String _keyUserMusicPathPrefix = 'brushing_user_music_path_';
  static const String _keyUserMusicNamePrefix = 'brushing_user_music_name_';
  static const String _keyUserVoiceGuidancePrefix = 'brushing_user_voice_guidance_';
  static const String _keyUserContinueMusicPrefix = 'brushing_user_continue_music_';
  static const String _keyUserMusicVolumePrefix = 'brushing_user_music_vol_';
  static const String _keyUserResumeMusicPrefix = 'brushing_user_resume_music_';
  static const String _keyUserMusicLastPosPrefix = 'brushing_user_music_last_pos_';
  static const String _keyUserMusicLastPathPrefix = 'brushing_user_music_last_path_';
  static const String _keyShortBeepEnabled = 'brushing_short_beep_enabled';
  static const String _keyHourglassTickEnabled = 'brushing_hourglass_tick_enabled';

  static String get defaultSingleTtsText => 'tts.switch_zone'.tr();

  static String defaultIntervalTtsText(int index) {
    switch (index) {
      case 0:
        return 'tts.interval_1'.tr();
      case 1:
        return 'tts.interval_2'.tr();
      case 2:
        return 'tts.interval_3'.tr();
      case 3:
        return 'tts.finish_short'.tr();
      default:
        return 'tts.switch_zone'.tr();
    }
  }

  static final MusicConfigService _instance = MusicConfigService._internal();
  factory MusicConfigService() => _instance;
  MusicConfigService._internal();

  final AudioPlayer _musicPlayer = AudioPlayer();
  final AudioPlayer _alertPlayer = AudioPlayer();
  final AudioPlayer _tickPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  final Map<String, String> _beepFileCache = {};
  bool _alertAudioContextConfigured = false;
  DateTime? _lastTickPlayedAt;

  MusicConfig _config = const MusicConfig();
  MusicConfig get config => _config;

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  Duration _currentPosition = Duration.zero;
  Duration get currentPosition => _currentPosition;

  Duration _totalDuration = Duration.zero;
  Duration get totalDuration => _totalDuration;

  final Set<int> _triggeredIntervals = {};
  StreamSubscription? _posSubscription;
  StreamSubscription? _durSubscription;
  StreamSubscription? _stateSubscription;

  final ValueNotifier<MusicConfig> configNotifier = ValueNotifier(const MusicConfig());
  final ValueNotifier<Duration> positionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier(false);

  Future<void> init() async {
    await DeviceConfigService.isBackgroundRunEnabled();
    DeviceConfigService.backgroundRunEnabledNotifier
        .removeListener(_onBackgroundSettingChanged);
    DeviceConfigService.backgroundRunEnabledNotifier
        .addListener(_onBackgroundSettingChanged);
    await _initTts();
    await _configureAudioContexts(force: true);
    await loadConfig();
    _initAudioListeners();
  }

  void _onBackgroundSettingChanged() {
    _configureAudioContexts(force: true);
    _configureIosTtsAudioCategory();
  }

  Future<void> _configureAudioContexts({bool force = false}) async {
    if (_alertAudioContextConfigured && !force) return;
    final bgEnabled = DeviceConfigService.backgroundRunEnabledNotifier.value;
    final iosCategory = bgEnabled
        ? AVAudioSessionCategory.playback
        : AVAudioSessionCategory.ambient;
    final iosOptions = bgEnabled
        ? const {AVAudioSessionOptions.mixWithOthers}
        : const <AVAudioSessionOptions>{};
    try {
      final alertContext = AudioContext(
        iOS: AudioContextIOS(
          category: iosCategory,
          options: iosOptions,
        ),
        android: AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.assistanceSonification,
          audioFocus: AndroidAudioFocus.none,
        ),
      );
      await _alertPlayer.setReleaseMode(ReleaseMode.stop);
      await _alertPlayer.setAudioContext(alertContext);
      await _tickPlayer.setReleaseMode(ReleaseMode.stop);
      await _tickPlayer.setAudioContext(alertContext);
      await _musicPlayer.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: iosCategory,
            options: iosOptions,
          ),
          android: AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: bgEnabled,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
      _alertAudioContextConfigured = true;
    } catch (e) {
      debugPrint('Error configuring alert audio context: $e');
    }
  }

  Future<void> _configureIosTtsAudioCategory() async {
    if (!Platform.isIOS) return;
    final bgEnabled = DeviceConfigService.backgroundRunEnabledNotifier.value;
    try {
      await _flutterTts.setSharedInstance(true);
      await _flutterTts.setIosAudioCategory(
        bgEnabled
            ? IosTextToSpeechAudioCategory.playback
            : IosTextToSpeechAudioCategory.ambient,
        [
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
          IosTextToSpeechAudioCategoryOptions.duckOthers,
        ],
        IosTextToSpeechAudioMode.defaultMode,
      );
    } catch (e) {
      debugPrint('Error configuring iOS TTS audio category: $e');
    }
  }

  Future<String?> _ensureBeepFilePath(
    String fileName,
    Uint8List Function() wavBuilder,
  ) async {
    final cached = _beepFileCache[fileName];
    if (cached != null && File(cached).existsSync()) {
      return cached;
    }
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      if (!file.existsSync() || file.lengthSync() < 44) {
        await file.writeAsBytes(wavBuilder(), flush: true);
      }
      _beepFileCache[fileName] = file.path;
      return file.path;
    } catch (e) {
      debugPrint('Error preparing beep wav file ($fileName): $e');
      return null;
    }
  }

  Future<void> _playWavCue({
    required String fileName,
    required Uint8List Function() wavBuilder,
    required double volume,
  }) async {
    await _configureAudioContexts();
    final path = await _ensureBeepFilePath(fileName, wavBuilder);
    await _alertPlayer.stop();
    await _alertPlayer.setVolume(volume.clamp(0.0, 1.0));
    if (path != null) {
      await _alertPlayer.play(DeviceFileSource(path));
    } else {
      await _alertPlayer.play(
        BytesSource(wavBuilder(), mimeType: 'audio/wav'),
      );
    }
  }

  Future<void> _initTts() async {
    try {
      await _configureIosTtsAudioCategory();
      await _flutterTts.setLanguage(AppLocales.activeTtsCode);
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setCompletionHandler(() {
        _restoreMusicVolume();
      });
      _flutterTts.setErrorHandler((msg) {
        debugPrint('TTS Error: $msg');
        _restoreMusicVolume();
      });
    } catch (e) {
      debugPrint('Error initializing TTS: $e');
    }
  }

  void _initAudioListeners() {
    _posSubscription = _musicPlayer.onPositionChanged.listen((pos) {
      _currentPosition = pos;
      positionNotifier.value = pos;
      _checkIntervals(pos);
    });

    _durSubscription = _musicPlayer.onDurationChanged.listen((dur) {
      _totalDuration = dur;
    });

    _stateSubscription = _musicPlayer.onPlayerStateChanged.listen((state) {
      _isPlaying = (state == PlayerState.playing);
      isPlayingNotifier.value = _isPlaying;
    });
  }

  Future<void> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final musicPath = prefs.getString(_keyMusicPath);
      final musicName = prefs.getString(_keyMusicName);
      final alertTypeStr = prefs.getString(_keyAlertType) ?? 'tts';
      final singleTts = prefs.getString(_keySingleTts) ?? '';
      final useSeparate = prefs.getBool(_keyUseSeparate) ?? false;
      final musicVol = prefs.getDouble(_keyMusicVol) ?? 0.8;
      final alertVol = prefs.getDouble(_keyAlertVol) ?? 1.0;
      final shortBeepEnabled = prefs.getBool(_keyShortBeepEnabled) ?? false;
      final hourglassTickEnabled = prefs.getBool(_keyHourglassTickEnabled) ?? false;

      final intervalTexts = <String>[];
      for (int i = 0; i < 4; i++) {
        final text = prefs.getString('$_keyIntervalTtsPrefix$i');
        intervalTexts.add((text != null && text.isNotEmpty) ? text : '');
      }

      _config = MusicConfig(
        musicPath: (musicPath != null && File(musicPath).existsSync()) ? musicPath : null,
        musicName: musicName,
        alertType: alertTypeStr == 'beep' ? AlertSoundType.beep : AlertSoundType.tts,
        singleTtsText: singleTts,
        intervalTtsTexts: intervalTexts,
        useSeparateTexts: useSeparate,
        musicVolume: musicVol,
        alertVolume: alertVol,
        shortBeepEnabled: shortBeepEnabled,
        hourglassTickEnabled: hourglassTickEnabled,
      );
      configNotifier.value = _config;
    } catch (e) {
      debugPrint('Error loading music config: $e');
    }
  }

  Future<void> saveConfig(MusicConfig newConfig) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (newConfig.musicPath != null) {
        await prefs.setString(_keyMusicPath, newConfig.musicPath!);
      } else {
        await prefs.remove(_keyMusicPath);
      }

      if (newConfig.musicName != null) {
        await prefs.setString(_keyMusicName, newConfig.musicName!);
      } else {
        await prefs.remove(_keyMusicName);
      }

      await prefs.setString(
        _keyAlertType,
        newConfig.alertType == AlertSoundType.beep ? 'beep' : 'tts',
      );
      await prefs.setString(_keySingleTts, newConfig.singleTtsText);
      await prefs.setBool(_keyUseSeparate, newConfig.useSeparateTexts);
      await prefs.setDouble(_keyMusicVol, newConfig.musicVolume);
      await prefs.setDouble(_keyAlertVol, newConfig.alertVolume);
      await prefs.setBool(_keyShortBeepEnabled, newConfig.shortBeepEnabled);
      await prefs.setBool(_keyHourglassTickEnabled, newConfig.hourglassTickEnabled);

      for (int i = 0; i < newConfig.intervalTtsTexts.length; i++) {
        await prefs.setString('$_keyIntervalTtsPrefix$i', newConfig.intervalTtsTexts[i]);
      }

      _config = newConfig;
      configNotifier.value = _config;
    } catch (e) {
      debugPrint('Error saving music config: $e');
    }
  }

  Future<String?> copyMusicToAppStorage(String sourcePath, String fileName) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final musicDir = Directory('${appDir.path}/brushing_music');
      if (!await musicDir.exists()) {
        await musicDir.create(recursive: true);
      }

      final ext = sourcePath.split('.').last;
      final targetPath = '${musicDir.path}/custom_brushing_music.$ext';
      final targetFile = File(targetPath);

      if (await targetFile.exists()) {
        await targetFile.delete();
      }

      final savedFile = await File(sourcePath).copy(targetPath);
      return savedFile.path;
    } catch (e) {
      debugPrint('Error copying music file: $e');
      return null;
    }
  }

  String _sanitizeBrushKey(String brushId) {
    final cleaned = brushId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return cleaned.isEmpty ? 'default' : cleaned;
  }

  /// Belirli bir kişi (brushId) için son seçilen müziği yükler.
  /// Kişiye özel seçim yoksa mevcut global müzik varsa onu döndürür.
  Future<UserMusicSelection> loadMusicForBrush(String brushId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      final userPath = prefs.getString('$_keyUserMusicPathPrefix$key');
      final userName = prefs.getString('$_keyUserMusicNamePrefix$key');

      if (userPath != null && userPath.isNotEmpty && File(userPath).existsSync()) {
        return UserMusicSelection(musicPath: userPath, musicName: userName);
      }

      // Henüz kişiye özel seçim yoksa global ayarı varsayılan olarak kullan
      if (_config.musicPath != null && File(_config.musicPath!).existsSync()) {
        return UserMusicSelection(
          musicPath: _config.musicPath,
          musicName: _config.musicName,
        );
      }
      return const UserMusicSelection();
    } catch (e) {
      debugPrint('Error loading music for brush $brushId: $e');
      return const UserMusicSelection();
    }
  }

  /// Seçilen müzik dosyasını kişiye özel olarak uygulama depolamasına kopyalar ve kaydeder.
  Future<UserMusicSelection?> saveMusicForBrush({
    required String brushId,
    required String sourcePath,
    required String fileName,
  }) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final musicDir = Directory('${appDir.path}/brushing_music');
      if (!await musicDir.exists()) {
        await musicDir.create(recursive: true);
      }

      final key = _sanitizeBrushKey(brushId);
      final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'mp3';
      final targetPath =
          '${musicDir.path}/user_music_${key}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      final savedFile = await File(sourcePath).copy(targetPath);

      // Aynı kişiye ait eski müzik dosyalarını temizle (yeni dosya yolu benzersiz kalır)
      try {
        final legacyPrefix = 'user_music_$key.';
        final stampedPrefix = 'user_music_${key}_';
        await for (final entity in musicDir.list()) {
          if (entity is File && entity.path != savedFile.path) {
            final name = entity.uri.pathSegments.last;
            if (name.startsWith(legacyPrefix) ||
                name.startsWith(stampedPrefix)) {
              await entity.delete();
            }
          }
        }
      } catch (_) {}

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_keyUserMusicPathPrefix$key', savedFile.path);
      await prefs.setString('$_keyUserMusicNamePrefix$key', fileName);
      // Yeni müzik seçildiğinde eski şarkının kaldığı pozisyonu sıfırla
      await prefs.remove('$_keyUserMusicLastPosPrefix$key');
      await prefs.remove('$_keyUserMusicLastPathPrefix$key');

      return UserMusicSelection(musicPath: savedFile.path, musicName: fileName);
    } catch (e) {
      debugPrint('Error saving music for brush $brushId: $e');
      return null;
    }
  }

  /// Kişiye özel seçili müziği temizler.
  Future<void> clearMusicForBrush(String brushId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      final userPath = prefs.getString('$_keyUserMusicPathPrefix$key');
      if (userPath != null && userPath.isNotEmpty) {
        final f = File(userPath);
        if (await f.exists()) {
          await f.delete();
        }
      }
      await prefs.remove('$_keyUserMusicPathPrefix$key');
      await prefs.remove('$_keyUserMusicNamePrefix$key');
    } catch (e) {
      debugPrint('Error clearing music for brush $brushId: $e');
    }
  }

  /// Belirli bir kişi (brushId) için sesli yönlendirme tercihini yükler (varsayılan: açık).
  Future<bool> loadVoiceGuidanceForBrush(String brushId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      return prefs.getBool('$_keyUserVoiceGuidancePrefix$key') ?? true;
    } catch (e) {
      debugPrint('Error loading voice guidance for brush $brushId: $e');
      return true;
    }
  }

  /// Belirli bir kişi (brushId) için sesli yönlendirme tercihini kaydeder.
  Future<void> saveVoiceGuidanceForBrush({
    required String brushId,
    required bool enabled,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      await prefs.setBool('$_keyUserVoiceGuidancePrefix$key', enabled);
    } catch (e) {
      debugPrint('Error saving voice guidance for brush $brushId: $e');
    }
  }

  /// Belirli bir kişi (brushId) için 2 dakika bitince müziğin devam etmesi tercihini yükler.
  Future<bool> loadContinueMusicAfterFinishForBrush(String brushId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      return prefs.getBool('$_keyUserContinueMusicPrefix$key') ?? false;
    } catch (e) {
      debugPrint('Error loading continue music pref for brush $brushId: $e');
      return false;
    }
  }

  /// Belirli bir kişi (brushId) için 2 dakika bitince müziğin devam etmesi tercihini kaydeder.
  Future<void> saveContinueMusicAfterFinishForBrush({
    required String brushId,
    required bool enabled,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      await prefs.setBool('$_keyUserContinueMusicPrefix$key', enabled);
    } catch (e) {
      debugPrint('Error saving continue music pref for brush $brushId: $e');
    }
  }

  /// Kısa bip sesi (30 sn) özelliğinin genel ayarını yükler.
  Future<bool> loadShortBeepEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyShortBeepEnabled) ?? false;
    } catch (e) {
      debugPrint('Error loading short beep enabled: $e');
      return false;
    }
  }

  /// Kısa bip sesi (30 sn) özelliğinin genel ayarını kaydeder.
  Future<void> saveShortBeepEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyShortBeepEnabled, enabled);
    } catch (e) {
      debugPrint('Error saving short beep enabled: $e');
    }
  }

  /// Kum saati tik sesi (her saniye) özelliğinin genel ayarını yükler.
  Future<bool> loadHourglassTickEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyHourglassTickEnabled) ?? false;
    } catch (e) {
      debugPrint('Error loading hourglass tick enabled: $e');
      return false;
    }
  }

  /// Kum saati tik sesi (her saniye) özelliğinin genel ayarını kaydeder.
  Future<void> saveHourglassTickEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHourglassTickEnabled, enabled);
    } catch (e) {
      debugPrint('Error saving hourglass tick enabled: $e');
    }
  }

  /// Belirli bir kişi (brushId) için fırçalama müziği ses seviyesini (0.0 - 1.0) yükler.
  Future<double> loadMusicVolumeForBrush(String brushId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      final saved = prefs.getDouble('$_keyUserMusicVolumePrefix$key');
      if (saved != null) {
        return saved.clamp(0.0, 1.0);
      }
      return _config.musicVolume.clamp(0.0, 1.0);
    } catch (e) {
      debugPrint('Error loading music volume for brush $brushId: $e');
      return _config.musicVolume.clamp(0.0, 1.0);
    }
  }

  /// Belirli bir kişi (brushId) için fırçalama müziği ses seviyesini (0.0 - 1.0) kaydeder.
  Future<void> saveMusicVolumeForBrush({
    required String brushId,
    required double volume,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      await prefs.setDouble(
        '$_keyUserMusicVolumePrefix$key',
        volume.clamp(0.0, 1.0),
      );
    } catch (e) {
      debugPrint('Error saving music volume for brush $brushId: $e');
    }
  }

  /// Belirli bir kişi (brushId) için aynı müziğin kaldığı yerden devam etmesi tercihini yükler.
  Future<bool> loadResumeMusicForBrush(String brushId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      return prefs.getBool('$_keyUserResumeMusicPrefix$key') ?? false;
    } catch (e) {
      debugPrint('Error loading resume music pref for brush $brushId: $e');
      return false;
    }
  }

  /// Belirli bir kişi (brushId) için aynı müziğin kaldığı yerden devam etmesi tercihini kaydeder.
  Future<void> saveResumeMusicForBrush({
    required String brushId,
    required bool enabled,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      await prefs.setBool('$_keyUserResumeMusicPrefix$key', enabled);
    } catch (e) {
      debugPrint('Error saving resume music pref for brush $brushId: $e');
    }
  }

  /// Belirli bir kişi ve müzik dosyası için son çalma pozisyonunu (ms) kaydeder.
  Future<void> saveLastMusicPositionForBrush({
    required String brushId,
    required String musicPath,
    required Duration position,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      await prefs.setString('$_keyUserMusicLastPathPrefix$key', musicPath);
      await prefs.setInt(
        '$_keyUserMusicLastPosPrefix$key',
        position.inMilliseconds.clamp(0, 1 << 30),
      );
    } catch (e) {
      debugPrint('Error saving last music position for brush $brushId: $e');
    }
  }

  /// Yalnızca aynı müzik dosyası seçiliyse kayıtlı son çalma pozisyonunu döndürür.
  Future<Duration> loadLastMusicPositionForBrush({
    required String brushId,
    required String musicPath,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _sanitizeBrushKey(brushId);
      final savedPath = prefs.getString('$_keyUserMusicLastPathPrefix$key');
      if (savedPath == null || savedPath != musicPath) {
        return Duration.zero;
      }
      final ms = prefs.getInt('$_keyUserMusicLastPosPrefix$key') ?? 0;
      return Duration(milliseconds: ms > 0 ? ms : 0);
    } catch (e) {
      debugPrint('Error loading last music position for brush $brushId: $e');
      return Duration.zero;
    }
  }

  /// Fırçalama seansı sırasında 30 sn çeyrek uyarısını (Bip veya TTS) çalar.
  Future<void> playSessionCue(int intervalIndex) async {
    // Ana uyarı (Bip veya TTS)
    if (_config.alertType == AlertSoundType.beep) {
      await _playBeepSound(isFinal: intervalIndex == 3);
    } else {
      await _playTtsSpeech(intervalIndex);
    }
    // Not: Kısa bip (30 sn) artık BrushingSessionScreen'den doğrudan çağrılıyor
    // çünkü sesli yönlendirme (voiceGuidance) kapalıyken de çalması gerekiyor.
  }

  /// Bölge geçişinde (30, 60, 90, 120 sn) net WAV bip sesi çalar.
  Future<void> playShortBeepOnce({bool isFinal = false}) async {
    try {
      HapticFeedback.mediumImpact();
      await _playWavCue(
        fileName: isFinal ? 'funbrush_short_beep_final_v1.wav' : 'funbrush_short_beep_v1.wav',
        wavBuilder: () => BeepWavGenerator.generateShortBeep(isFinal: isFinal),
        volume: _config.alertVolume.clamp(0.6, 1.0),
      );
    } catch (e) {
      debugPrint('Error playing short beep: $e');
    }
  }

  /// Kum saati modunda kum tanesi düşerken iOS/Android'de güvenilir WAV tik sesi çalar.
  Future<void> playHourglassTick() async {
    final now = DateTime.now();
    if (_lastTickPlayedAt != null &&
        now.difference(_lastTickPlayedAt!).inMilliseconds < 120) {
      return;
    }
    _lastTickPlayedAt = now;

    try {
      await _configureAudioContexts();
      final path = await _ensureBeepFilePath(
        'funbrush_hourglass_tick_v1.wav',
        BeepWavGenerator.generateHourglassTick,
      );
      await _tickPlayer.stop();
      await _tickPlayer.setVolume(_config.alertVolume.clamp(0.5, 1.0));
      if (path != null) {
        await _tickPlayer.play(DeviceFileSource(path));
      } else {
        await _tickPlayer.play(
          BytesSource(
            BeepWavGenerator.generateHourglassTick(),
            mimeType: 'audio/wav',
          ),
        );
      }
    } catch (e) {
      debugPrint('Error playing hourglass tick: $e');
    }
  }

  Future<void> stopSessionSpeech() async {
    try {
      await _flutterTts.stop();
    } catch (_) {}
  }

  void _checkIntervals(Duration pos) {
    final seconds = pos.inSeconds;
    // 4 çeyrek aralıkları: 30., 60., 90., 120. saniyeler
    final intervals = [30, 60, 90, 120];

    for (int i = 0; i < intervals.length; i++) {
      final intervalSec = intervals[i];
      if (seconds >= intervalSec && !_triggeredIntervals.contains(intervalSec)) {
        _triggeredIntervals.add(intervalSec);
        _triggerCueAlert(i);
        break;
      }
    }
  }

  Future<void> _triggerCueAlert(int intervalIndex) async {
    // 1. Ducking: Müziğin sesini kıs
    await _musicPlayer.setVolume(_config.musicVolume * 0.25);

    if (_config.alertType == AlertSoundType.beep) {
      await _playBeepSound(isFinal: intervalIndex == 3);
    } else {
      await _playTtsSpeech(intervalIndex);
    }
  }

  Future<void> _playBeepSound({bool isFinal = false}) async {
    try {
      HapticFeedback.heavyImpact();
      await _playWavCue(
        fileName: isFinal ? 'funbrush_chime_final_v1.wav' : 'funbrush_chime_v1.wav',
        wavBuilder: () => BeepWavGenerator.generateChimeCue(isFinal: isFinal),
        volume: _config.alertVolume.clamp(0.5, 1.0),
      );

      // Bip sonrası müziği 1.2 saniye sonra normale döndür
      Future.delayed(const Duration(milliseconds: 1200), () {
        _restoreMusicVolume();
      });
    } catch (e) {
      debugPrint('Error playing beep sound: $e');
      _restoreMusicVolume();
    }
  }

  Future<void> _playTtsSpeech(int intervalIndex) async {
    try {
      HapticFeedback.mediumImpact();
      final String textToSpeak;
      if (intervalIndex == 3) {
        // 2 dakika (120 sn) tamamlandığında tek metin modunda bile "diğer bölgeye geçin" yerine tamamlama mesajı okunur
        textToSpeak = (_config.intervalTtsTexts.length > 3 &&
                _config.intervalTtsTexts[3].trim().isNotEmpty)
            ? _config.intervalTtsTexts[3]
            : defaultIntervalTtsText(3);
      } else {
        if (_config.useSeparateTexts) {
          final raw = (_config.intervalTtsTexts.length > intervalIndex)
              ? _config.intervalTtsTexts[intervalIndex].trim()
              : '';
          textToSpeak = raw.isNotEmpty
              ? raw
              : (_config.singleTtsText.trim().isNotEmpty
                  ? _config.singleTtsText.trim()
                  : defaultIntervalTtsText(intervalIndex));
        } else {
          textToSpeak = _config.singleTtsText.trim().isNotEmpty
              ? _config.singleTtsText.trim()
              : defaultSingleTtsText;
        }
      }

      await _flutterTts.setLanguage(AppLocales.activeTtsCode);
      await _flutterTts.setVolume(_config.alertVolume);
      await _flutterTts.speak(textToSpeak);
      // Not: completion handler'da _restoreMusicVolume çağrılır
    } catch (e) {
      debugPrint('Error speaking TTS: $e');
      _restoreMusicVolume();
    }
  }

  Future<void> _restoreMusicVolume() async {
    if (_isPlaying) {
      await _musicPlayer.setVolume(_config.musicVolume);
    }
  }

  Future<void> playPreview() async {
    if (_config.musicPath == null || !File(_config.musicPath!).existsSync()) {
      return;
    }

    try {
      _triggeredIntervals.clear();
      await _musicPlayer.setVolume(_config.musicVolume);
      await _musicPlayer.play(DeviceFileSource(_config.musicPath!));
    } catch (e) {
      debugPrint('Error playing preview: $e');
    }
  }

  Future<void> pausePreview() async {
    try {
      await _musicPlayer.pause();
      await _flutterTts.stop();
    } catch (e) {
      debugPrint('Error pausing preview: $e');
    }
  }

  /// Arka planda çalışma kapalıyken uygulama arka plana alındığında önizleme ve TTS'i duraklatır.
  Future<void> pauseForBackground() async {
    try {
      if (_isPlaying) {
        await _musicPlayer.pause();
      }
      await _flutterTts.stop();
    } catch (e) {
      debugPrint('Error pausing audio for background: $e');
    }
  }

  Future<void> stopPreview() async {
    try {
      await _musicPlayer.stop();
      await _flutterTts.stop();
      _triggeredIntervals.clear();
      _currentPosition = Duration.zero;
      positionNotifier.value = Duration.zero;
    } catch (e) {
      debugPrint('Error stopping preview: $e');
    }
  }

  Future<void> seekPreview(Duration pos) async {
    try {
      _triggeredIntervals.removeWhere((sec) => sec > pos.inSeconds);
      await _musicPlayer.seek(pos);
    } catch (e) {
      debugPrint('Error seeking preview: $e');
    }
  }

  Future<void> testCue(int intervalIndex) async {
    final prevPlaying = _isPlaying;
    if (_isPlaying) {
      await _musicPlayer.setVolume(_config.musicVolume * 0.25);
    }

    if (_config.alertType == AlertSoundType.beep) {
      await _playBeepSound(isFinal: intervalIndex == 3);
    } else {
      await _playTtsSpeech(intervalIndex);
    }

    if (!prevPlaying) {
      // Çalmıyorsa sadece dinleme amaçlı
      Future.delayed(const Duration(milliseconds: 1500), () {
        _restoreMusicVolume();
      });
    }
  }

  void dispose() {
    _posSubscription?.cancel();
    _durSubscription?.cancel();
    _stateSubscription?.cancel();
    _musicPlayer.dispose();
    _alertPlayer.dispose();
    _tickPlayer.dispose();
    _flutterTts.stop();
  }
}

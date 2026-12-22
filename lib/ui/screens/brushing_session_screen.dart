import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_button_styles.dart';
import '../../core/services/device_config_service.dart';
import '../../core/services/music_config_service.dart';
import '../../core/utils/avatar_image_helper.dart';
import '../../data/models/social_user.dart';
import '../../data/services/supabase_service.dart';
import '../widgets/app_banner.dart';
import '../widgets/dental_quadrant_view.dart';
import '../widgets/dot_matrix_hourglass_timer.dart';
import '../widgets/toothbrush_icon.dart';

class BrushingSessionScreen extends StatefulWidget {
  final SocialUser user;

  const BrushingSessionScreen({
    super.key,
    required this.user,
  });

  @override
  State<BrushingSessionScreen> createState() => _BrushingSessionScreenState();
}

class _BrushingSessionScreenState extends State<BrushingSessionScreen>
    with WidgetsBindingObserver {
  static const int _targetSeconds = 120; // 2 dakika

  final MusicConfigService _musicService = MusicConfigService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  Timer? _timer;
  DateTime? _sessionRunStartedAt;
  int _elapsedBeforeCurrentRun = 0;
  int _elapsedSeconds = 0;
  bool _isRunning = false;
  bool _isSaving = false;
  bool _isSaved = false;
  bool _isLoadingMusic = false;
  bool _isMusicPlaying = false;
  bool _isMuted = false;
  double _musicVolume = 0.8;
  bool _voiceGuidanceEnabled = true;
  bool _shortBeepEnabled = false;
  bool _hourglassTickEnabled = false;
  bool _continueMusicAfterFinish = false;
  bool _resumeSameMusicFromLastPos = false;
  Duration _pendingResumePosition = Duration.zero;
  BrushingTimerStyle _timerStyle = BrushingTimerStyle.digital;
  bool _isHourglassFullscreen = false;
  final DotMatrixHourglassController _hourglassController =
      DotMatrixHourglassController();
  String? _loadedAudioSourcePath;

  String? _musicPath;
  String? _musicName;
  Duration _musicPosition = Duration.zero;
  Duration _musicDuration = Duration.zero;

  final Set<int> _triggeredCues = {};
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;

  bool get _isCompleted => _elapsedSeconds >= _targetSeconds;
  int get _remainingSeconds => (_targetSeconds - _elapsedSeconds).clamp(0, _targetSeconds);
  bool get _hasValidMusic =>
      _musicPath != null && _musicPath!.isNotEmpty && File(_musicPath!).existsSync();

  int get _activeQuarterIndex {
    if (_elapsedSeconds >= _targetSeconds) return 3;
    return (_elapsedSeconds ~/ 30).clamp(0, 3);
  }

  static List<String> get _quarterLabels => [
        'brushing.quarter_upper_right'.tr(),
        'brushing.quarter_upper_left'.tr(),
        'brushing.quarter_lower_left'.tr(),
        'brushing.quarter_lower_right'.tr(),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    DeviceConfigService.backgroundRunEnabledNotifier
        .addListener(_onBackgroundSettingChanged);
    _initAudioPlayer();
    _loadUserMusic();
    _loadUserMusicVolume();
    _loadUserVoiceGuidance();
    _loadContinueMusicPreference();
    _loadShortBeepPreference();
    _loadHourglassTickPreference();
    _loadResumeMusicPreference();
    _loadUserTimerStyle();
  }

  void _onBackgroundSettingChanged() {
    _applyAudioContext();
  }

  void _applyAudioContext() {
    final bgEnabled = DeviceConfigService.backgroundRunEnabledNotifier.value;
    _audioPlayer.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(
          category: bgEnabled
              ? AVAudioSessionCategory.playback
              : AVAudioSessionCategory.ambient,
          options: bgEnabled
              ? const {AVAudioSessionOptions.mixWithOthers}
              : const <AVAudioSessionOptions>{},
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
  }

  void _initAudioPlayer() {
    _audioPlayer.setReleaseMode(ReleaseMode.loop);
    _applyAudioContext();

    _posSub = _audioPlayer.onPositionChanged.listen((pos) {
      if (mounted) {
        setState(() => _musicPosition = pos);
      }
    });

    _durSub = _audioPlayer.onDurationChanged.listen((dur) {
      if (mounted) {
        setState(() => _musicDuration = dur);
      }
    });

    _stateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _isMusicPlaying = state == PlayerState.playing);
      }
    });
  }

  Future<void> _loadUserMusic() async {
    final selection = await _musicService.loadMusicForBrush(widget.user.brushId);
    Duration savedPos = Duration.zero;
    if (selection.musicPath != null && selection.musicPath!.isNotEmpty) {
      savedPos = await _musicService.loadLastMusicPositionForBrush(
        brushId: widget.user.brushId,
        musicPath: selection.musicPath!,
      );
    }
    if (!mounted) return;
    setState(() {
      _musicPath = selection.musicPath;
      _musicName = selection.musicName;
      _pendingResumePosition = savedPos;
      if (_resumeSameMusicFromLastPos && savedPos > Duration.zero) {
        _musicPosition = savedPos;
      }
    });
  }

  Future<void> _loadResumeMusicPreference() async {
    final enabled =
        await _musicService.loadResumeMusicForBrush(widget.user.brushId);
    if (!mounted) return;
    setState(() {
      _resumeSameMusicFromLastPos = enabled;
      if (enabled &&
          _pendingResumePosition > Duration.zero &&
          !_isMusicPlaying &&
          _musicPosition == Duration.zero) {
        _musicPosition = _pendingResumePosition;
      }
    });
  }

  Future<void> _toggleResumeSameMusic(bool enabled) async {
    setState(() {
      _resumeSameMusicFromLastPos = enabled;
      if (!enabled && !_isMusicPlaying && _loadedAudioSourcePath == null) {
        _musicPosition = Duration.zero;
      } else if (enabled &&
          !_isMusicPlaying &&
          _loadedAudioSourcePath == null &&
          _pendingResumePosition > Duration.zero) {
        _musicPosition = _pendingResumePosition;
      }
    });
    await _musicService.saveResumeMusicForBrush(
      brushId: widget.user.brushId,
      enabled: enabled,
    );
  }

  void _persistCurrentMusicPosition() {
    final path = _musicPath;
    if (path == null || path.isEmpty) return;
    if (_musicPosition > Duration.zero) {
      _musicService.saveLastMusicPositionForBrush(
        brushId: widget.user.brushId,
        musicPath: path,
        position: _musicPosition,
      );
    }
  }

  Future<void> _loadUserMusicVolume() async {
    final vol =
        await _musicService.loadMusicVolumeForBrush(widget.user.brushId);
    if (!mounted) return;
    setState(() {
      _musicVolume = vol;
      _isMuted = vol <= 0.0;
    });
    try {
      await _audioPlayer.setVolume(_effectiveVolume);
    } catch (_) {}
  }

  Future<void> _onMusicVolumeChanged(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    setState(() {
      _musicVolume = clamped;
      _isMuted = clamped <= 0.0;
    });
    try {
      await _audioPlayer.setVolume(_effectiveVolume);
    } catch (_) {}
  }

  Future<void> _onMusicVolumeChangeEnd(double value) async {
    await _musicService.saveMusicVolumeForBrush(
      brushId: widget.user.brushId,
      volume: value.clamp(0.0, 1.0),
    );
  }

  Future<void> _loadUserVoiceGuidance() async {
    final enabled =
        await _musicService.loadVoiceGuidanceForBrush(widget.user.brushId);
    if (!mounted) return;
    setState(() {
      _voiceGuidanceEnabled = enabled;
    });
  }

  Future<void> _loadContinueMusicPreference() async {
    final enabled = await _musicService
        .loadContinueMusicAfterFinishForBrush(widget.user.brushId);
    if (!mounted) return;
    setState(() {
      _continueMusicAfterFinish = enabled;
    });
  }

  Future<void> _loadShortBeepPreference() async {
    final enabled = await _musicService.loadShortBeepEnabled();
    if (!mounted) return;
    setState(() {
      _shortBeepEnabled = enabled;
    });
  }

  Future<void> _toggleShortBeep(bool enabled) async {
    setState(() => _shortBeepEnabled = enabled);
    await _musicService.saveShortBeepEnabled(enabled);
    if (enabled) {
      await _musicService.playShortBeepOnce();
    }
  }

  Future<void> _loadHourglassTickPreference() async {
    final enabled = await _musicService.loadHourglassTickEnabled();
    if (!mounted) return;
    setState(() {
      _hourglassTickEnabled = enabled;
    });
  }

  Future<void> _toggleHourglassTick(bool enabled) async {
    setState(() => _hourglassTickEnabled = enabled);
    await _musicService.saveHourglassTickEnabled(enabled);
    if (enabled) {
      await _musicService.playHourglassTick();
    }
  }

  Future<void> _toggleContinueMusicAfterFinish(bool enabled) async {
    setState(() => _continueMusicAfterFinish = enabled);
    await _musicService.saveContinueMusicAfterFinishForBrush(
      brushId: widget.user.brushId,
      enabled: enabled,
    );
    if (_isCompleted && !enabled && _isMusicPlaying) {
      await _audioPlayer.stop();
      if (mounted) {
        setState(() => _musicPosition = Duration.zero);
      }
    }
  }

  Future<void> _loadUserTimerStyle() async {
    final deviceId = await DeviceConfigService.getDeviceId();
    final style = await DeviceConfigService.getBrushTimerStyle(
      deviceId,
      widget.user.brushId,
      role: widget.user.role,
    );
    if (!mounted) return;
    setState(() {
      _timerStyle = style;
    });
  }

  Future<void> _toggleVoiceGuidance(bool enabled) async {
    setState(() => _voiceGuidanceEnabled = enabled);
    if (!enabled) {
      await _musicService.stopSessionSpeech();
      if (_isRunning && _isMusicPlaying && !_isMuted) {
        try {
          await _audioPlayer.setVolume(_effectiveVolume);
        } catch (_) {}
      }
    }
    await _musicService.saveVoiceGuidanceForBrush(
      brushId: widget.user.brushId,
      enabled: enabled,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final allowBackground =
        DeviceConfigService.backgroundRunEnabledNotifier.value;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _persistCurrentMusicPosition();
      if (!allowBackground) {
        _pauseSessionForBackground();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_isRunning && allowBackground) {
        _syncElapsedFromClock();
      }
    }
  }

  Future<void> _pauseSessionForBackground() async {
    if (_isRunning) {
      _syncElapsedFromClock(triggerCues: false);
      _timer?.cancel();
      _sessionRunStartedAt = null;
      _elapsedBeforeCurrentRun = _elapsedSeconds;
      if (mounted) {
        setState(() => _isRunning = false);
      }
    }
    await _musicService.stopSessionSpeech();
    if (_isMusicPlaying) {
      try {
        await _audioPlayer.pause();
      } catch (_) {}
    }
  }

  void _syncElapsedFromClock({bool triggerCues = true}) {
    if (!_isRunning || _sessionRunStartedAt == null) return;
    final delta = DateTime.now().difference(_sessionRunStartedAt!).inSeconds;
    final computed = (_elapsedBeforeCurrentRun + delta).clamp(0, _targetSeconds);
    if (computed == _elapsedSeconds) return;

    final prev = _elapsedSeconds;
    if (mounted) {
      setState(() {
        _elapsedSeconds = computed;
      });
    } else {
      _elapsedSeconds = computed;
    }

    if (triggerCues) {
      // Yalnızca son geçilen çeyrek uyarısını tetikle (arka planda birden fazla eşik atlandıysa üst üste binmesin)
      const intervals = [30, 60, 90, 120];
      int? latestCrossed;
      for (final sec in intervals) {
        if (prev < sec && computed >= sec && !_triggeredCues.contains(sec)) {
          latestCrossed = sec;
        }
      }
      if (latestCrossed != null) {
        for (final sec in intervals) {
          if (sec < latestCrossed) {
            _triggeredCues.add(sec);
          }
        }
        _checkQuarterCue(latestCrossed);
      }
    }

    if (_elapsedSeconds >= _targetSeconds) {
      _onSessionCompleted();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DeviceConfigService.backgroundRunEnabledNotifier
        .removeListener(_onBackgroundSettingChanged);
    _persistCurrentMusicPosition();
    _timer?.cancel();
    _hourglassController.dispose();
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    _musicService.stopSessionSpeech();
    super.dispose();
  }

  Future<void> _pickUserMusic() async {
    setState(() => _isLoadingMusic = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'm4a', 'wav', 'aac', 'ogg'],
      );

      if (result != null && result.files.single.path != null) {
        final rawPath = result.files.single.path!;
        final fileName = result.files.single.name;
        final shouldAutoPlay = _isRunning || _isMusicPlaying;

        // Önce mevcut native player kaynağını tamamen serbest bırak
        try {
          await _audioPlayer.stop();
          await _audioPlayer.release();
        } catch (_) {}
        _loadedAudioSourcePath = null;

        final saved = await _musicService.saveMusicForBrush(
          brushId: widget.user.brushId,
          sourcePath: rawPath,
          fileName: fileName,
        );

        if (saved != null && mounted) {
          setState(() {
            _musicPath = saved.musicPath;
            _musicName = saved.musicName;
            _musicPosition = Duration.zero;
            _musicDuration = Duration.zero;
            _pendingResumePosition = Duration.zero;
          });

          if (_hasValidMusic) {
            try {
              await _audioPlayer.setReleaseMode(ReleaseMode.loop);
              await _audioPlayer.setVolume(_effectiveVolume);
              if (shouldAutoPlay) {
                await _startMusicPlayback(forceReload: true);
              } else {
                await _audioPlayer.setSource(DeviceFileSource(_musicPath!));
                _loadedAudioSourcePath = _musicPath;
              }
            } catch (e) {
              debugPrint('Error preparing newly selected music: $e');
            }
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('brushing.music_selected'.tr(args: [widget.user.name, fileName])),
                backgroundColor: AppColors.greenSuccess,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('brushing.music_pick_error'.tr(args: ['$e'])),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingMusic = false);
      }
    }
  }

  double get _effectiveVolume => _isMuted ? 0.0 : _musicVolume;

  Future<void> _startMusicPlayback({bool forceReload = false}) async {
    if (!_hasValidMusic) return;
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(_effectiveVolume);
      final sourceChanged = _loadedAudioSourcePath != _musicPath;
      if (!forceReload && !sourceChanged) {
        if (_audioPlayer.state == PlayerState.playing || _isMusicPlaying) {
          // Müzik zaten çalıyorsa başa almadan kaldığı yerden devam et
          return;
        }
        if (_audioPlayer.state == PlayerState.paused) {
          await _audioPlayer.resume();
          return;
        }
      }
      await _audioPlayer.stop();
      final bool shouldSeekSaved = !forceReload &&
          _resumeSameMusicFromLastPos &&
          _pendingResumePosition > Duration.zero;
      final Duration resumeAt =
          shouldSeekSaved ? _pendingResumePosition : Duration.zero;
      await _audioPlayer.play(
        DeviceFileSource(_musicPath!),
        position: resumeAt > Duration.zero ? resumeAt : null,
      );
      _pendingResumePosition = Duration.zero;
      _loadedAudioSourcePath = _musicPath;
    } catch (e) {
      debugPrint('Error playing session music: $e');
    }
  }

  Future<void> _toggleMusicPreview() async {
    if (!_hasValidMusic) return;
    if (_isMusicPlaying) {
      _persistCurrentMusicPosition();
      await _audioPlayer.pause();
    } else {
      await _startMusicPlayback();
    }
  }

  Future<void> _toggleMute() async {
    setState(() {
      if (_isMuted) {
        _isMuted = false;
        if (_musicVolume <= 0.0) {
          _musicVolume = 0.8;
        }
      } else {
        _isMuted = true;
      }
    });
    try {
      await _audioPlayer.setVolume(_effectiveVolume);
    } catch (_) {}
  }

  Future<void> _startOrPauseSession() async {
    if (_isCompleted) return;

    if (_isRunning) {
      // Duraklat (yalnızca sayacı ve sesli yönlendirmeyi duraklatır; müziğe dokunmaz)
      _syncElapsedFromClock(triggerCues: false);
      _timer?.cancel();
      _sessionRunStartedAt = null;
      _elapsedBeforeCurrentRun = _elapsedSeconds;
      _persistCurrentMusicPosition();
      setState(() => _isRunning = false);
      await _musicService.stopSessionSpeech();
      if (_isMusicPlaying && !_isMuted) {
        try {
          await _audioPlayer.setVolume(_effectiveVolume);
        } catch (_) {}
      }
      return;
    }

    // Başlat / Devam Et
    HapticFeedback.mediumImpact();
    _elapsedBeforeCurrentRun = _elapsedSeconds;
    _sessionRunStartedAt = DateTime.now();
    setState(() => _isRunning = true);
    if (_hasValidMusic) {
      await _startMusicPlayback();
    }

    _timer?.cancel();
    // Set up hourglass tick callback (called when a sand grain drops)
    _hourglassController.onGrainDrop = () {
      if (_hourglassTickEnabled &&
          _timerStyle == BrushingTimerStyle.hourglass &&
          _isRunning) {
        _musicService.playHourglassTick();
      }
    };

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _syncElapsedFromClock();
    });
  }

  Future<void> _checkQuarterCue(int elapsed) async {
    const intervals = [30, 60, 90, 120];
    for (int i = 0; i < intervals.length; i++) {
      final sec = intervals[i];
      if (elapsed == sec && !_triggeredCues.contains(sec)) {
        _triggeredCues.add(sec);

        final bool duckMusic = _isMusicPlaying && !_isMuted;
        final bool willPlayVoice = _voiceGuidanceEnabled;
        final bool willPlayShortBeep = _shortBeepEnabled;

        if (duckMusic && (willPlayShortBeep || willPlayVoice)) {
          await _audioPlayer.setVolume(_effectiveVolume * 0.25);
        }

        // 30/60/90/120 sn kısa bip sesi (sesli yönlendirmeden ve müzik sesinden bağımsız)
        if (willPlayShortBeep) {
          await _musicService.playShortBeepOnce(isFinal: i == 3);
        }

        // Sesli yönlendirme (TTS/Bip) - sadece açıkken
        if (willPlayVoice) {
          final isVoiceBeep =
              _musicService.config.alertType == AlertSoundType.beep;
          if (!willPlayShortBeep || !isVoiceBeep) {
            if (willPlayShortBeep) {
              // Kısa bip ile TTS üst üste binmesin
              await Future.delayed(const Duration(milliseconds: 450));
            }
            if (mounted) {
              await _musicService.playSessionCue(i);
            }
          }
        }

        if (duckMusic &&
            (willPlayShortBeep || willPlayVoice) &&
            (elapsed < _targetSeconds || _continueMusicAfterFinish)) {
          final restoreDelayMs = willPlayVoice ? 2200 : 900;
          Future.delayed(Duration(milliseconds: restoreDelayMs), () {
            if (mounted &&
                (_isRunning || (_isCompleted && _continueMusicAfterFinish)) &&
                !_isMuted) {
              _audioPlayer.setVolume(_effectiveVolume);
            }
          });
        }
        break;
      }
    }
  }

  Future<void> _onSessionCompleted() async {
    _timer?.cancel();
    _sessionRunStartedAt = null;
    _elapsedBeforeCurrentRun = _targetSeconds;
    _persistCurrentMusicPosition();
    HapticFeedback.heavyImpact();
    setState(() {
      _isRunning = false;
    });
    if (!_continueMusicAfterFinish) {
      await _audioPlayer.stop();
      if (mounted) {
        setState(() => _musicPosition = Duration.zero);
      }
    }
  }

  Future<void> _resetSession() async {
    // Sıfırla (yalnızca fırçalama sayacını ve sesli yönlendirmeyi sıfırlar; müziğe dokunmaz)
    _timer?.cancel();
    _sessionRunStartedAt = null;
    _elapsedBeforeCurrentRun = 0;
    _persistCurrentMusicPosition();
    await _musicService.stopSessionSpeech();
    _triggeredCues.clear();
    if (_isMusicPlaying && !_isMuted) {
      try {
        await _audioPlayer.setVolume(_effectiveVolume);
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _elapsedSeconds = 0;
        _isRunning = false;
      });
    }
  }

  Future<void> _saveBrushingRecord() async {
    if (!_isCompleted || _isSaving) return;
    setState(() => _isSaving = true);

    try {
      await SupabaseService().addBrushingRecord(
        brushId: widget.user.brushId,
        durationSeconds: _targetSeconds,
      );

      _isSaved = true;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'brushing.saved_for_user'.tr(args: [widget.user.name]),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.greenSuccess,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('brushing.save_error'.tr(args: ['$e'])),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<bool> _confirmLeaveIfActive() async {
    if (_elapsedSeconds == 0 || _isSaved) return true;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('brushing.leave_dialog_title'.tr()),
        content: Text(
          _isCompleted
              ? 'brushing.leave_dialog_completed'.tr()
              : 'brushing.leave_dialog_active'.tr(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('brushing.leave_stay'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: AppButtonStyles.destructive(ctx),
            child: Text('brushing.leave_confirm'.tr()),
          ),
        ],
      ),
    );
    return shouldLeave == true;
  }

  String _formatSeconds(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardColor;
    final mutedColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    return PopScope(
      canPop: !_isHourglassFullscreen && (_elapsedSeconds == 0 || _isSaved),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_isHourglassFullscreen) {
          setState(() => _isHourglassFullscreen = false);
          return;
        }
        final navigator = Navigator.of(context);
        final leave = await _confirmLeaveIfActive();
        if (leave && mounted) {
          navigator.pop(false);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              top: false,
              child: Column(
                children: [
                  AppBanner(
                    title: 'brushing.title'.tr(),
                    subtitle: widget.user.name,
                    showBackButton: true,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTimerCard(context, cardColor, isDark, mutedColor),
                          const SizedBox(height: 6),
                          _buildMusicPlayerCard(context, cardColor, isDark, mutedColor),
                        ],
                      ),
                    ),
                  ),
                  _buildBottomSaveBar(context, isDark),
                ],
              ),
            ),
            if (_isHourglassFullscreen &&
                _timerStyle == BrushingTimerStyle.hourglass)
              _buildFullscreenHourglassOverlay(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerCard(
    BuildContext context,
    Color cardColor,
    bool isDark,
    Color mutedColor,
  ) {
    final progress = (_elapsedSeconds / _targetSeconds).clamp(0.0, 1.0);
    final ringColor = _isCompleted ? AppColors.greenSuccess : AppColors.primary;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _isCompleted
              ? AppColors.greenSuccess.withValues(alpha: 0.45)
              : (isDark
                  ? AppColors.borderDark.withValues(alpha: 0.45)
                  : AppColors.borderLight),
          width: _isCompleted ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Kişi bilgisi üst satır
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: resolveAvatarImage(widget.user.avatarUrl),
                onBackgroundImageError:
                    resolveAvatarImage(widget.user.avatarUrl) != null
                        ? (_, __) {}
                        : null,
                child: resolveAvatarImage(widget.user.avatarUrl) == null
                    ? Text(
                        widget.user.name.isNotEmpty
                            ? widget.user.name[0].toUpperCase()
                            : '?',
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      _isCompleted
                          ? 'brushing.completed_2min'.tr()
                          : (_isRunning
                              ? 'brushing.active_quarter'.tr(args: [_quarterLabels[_activeQuarterIndex]])
                              : 'brushing.target_duration'.tr()),
                      style: TextStyle(
                        fontSize: 12,
                        color: _isCompleted ? AppColors.greenSuccess : mutedColor,
                        fontWeight:
                            _isCompleted ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: ringColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: ringColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Sol: Geri Sayım Sayacı (Dijital Saat veya 2 Dot-Matrix LED Kum Saati) | Sağ: 4 Bölgeli Aktif Diş Haritası
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_timerStyle == BrushingTimerStyle.hourglass)
                DotMatrixHourglassTimer(
                  controller: _hourglassController,
                  elapsedSeconds: _elapsedSeconds,
                  targetSeconds: _targetSeconds,
                  isRunning: _isRunning,
                  isCompleted: _isCompleted,
                  width: 146,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isHourglassFullscreen = true);
                  },
                )
              else
                SizedBox(
                  width: 146,
                  height: 146,
                  child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(146, 146),
                      painter: _TimerRingPainter(
                        progress: progress,
                        activeColor: ringColor,
                        trackColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.borderLight,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isCompleted)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.greenSuccess,
                            size: 28,
                          )
                        else if (_isRunning)
                          const ToothbrushIcon(
                            color: AppColors.primary,
                            size: 26,
                          )
                        else
                          const Icon(
                            Icons.timer_outlined,
                            color: AppColors.primary,
                            size: 22,
                          ),
                        const SizedBox(height: 3),
                        Text(
                          _isCompleted
                              ? '02:00'
                              : _formatSeconds(_remainingSeconds),
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: _isCompleted
                                ? AppColors.greenSuccess
                                : (isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A)),
                          ),
                        ),
                        Text(
                          _isCompleted
                              ? 'brushing.congrats'.tr()
                              : 'brushing.elapsed_value'.tr(args: [_formatSeconds(_elapsedSeconds)]),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: _isCompleted
                                ? AppColors.greenSuccess
                                : mutedColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DentalQuadrantView(
                  elapsedSeconds: _elapsedSeconds,
                  targetSeconds: _targetSeconds,
                  activeQuarterIndex: _activeQuarterIndex,
                  isRunning: _isRunning,
                  isCompleted: _isCompleted,
                  quarterLabels: _quarterLabels,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 4 Çeyrek Diş Bölgesi Göstergesi
          Row(
            children: List.generate(4, (i) {
              final qStart = i * 30;
              final qEnd = (i + 1) * 30;
              final isDone = _elapsedSeconds >= qEnd;
              final isActive = _isRunning &&
                  _elapsedSeconds >= qStart &&
                  _elapsedSeconds < qEnd;

              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  decoration: BoxDecoration(
                    color: isDone
                        ? AppColors.greenSuccess.withValues(alpha: 0.16)
                        : (isActive
                            ? AppColors.primary.withValues(alpha: 0.16)
                            : (isDark
                                ? AppColors.inputFillDark
                                : AppColors.inputFillLight)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDone
                          ? AppColors.greenSuccess
                          : (isActive ? AppColors.primary : Colors.transparent),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'brushing.quarter_number'.tr(args: ['${i + 1}']),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isDone
                              ? AppColors.greenSuccess
                              : (isActive ? AppColors.primary : mutedColor),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _quarterLabels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: isDone
                              ? AppColors.greenSuccess
                              : (isActive ? AppColors.primary : mutedColor),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),

          // Başlat / Duraklat & Sıfırla Butonları
          Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _isCompleted ? null : _startOrPauseSession,
                  icon: Icon(
                    _isCompleted
                        ? Icons.check_rounded
                        : (_isRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded),
                    size: 22,
                  ),
                  label: Text(
                    _isCompleted
                        ? 'common.done'.tr()
                        : (_isRunning
                            ? 'brushing.pause'.tr()
                            : (_elapsedSeconds > 0
                                ? 'brushing.resume'.tr()
                                : 'brushing.start'.tr())),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: _isCompleted
                      ? AppButtonStyles.tonal(
                          context,
                          color: AppColors.greenSuccess,
                          size: AppButtonSize.large,
                        ).copyWith(
                          backgroundColor: WidgetStatePropertyAll(
                            AppColors.greenSuccess.withValues(alpha: 0.22),
                          ),
                          foregroundColor: const WidgetStatePropertyAll(
                            AppColors.greenSuccess,
                          ),
                        )
                      : (_isRunning
                          ? AppButtonStyles.warning(
                              context,
                              size: AppButtonSize.large,
                            )
                          : AppButtonStyles.primary(
                              context,
                              size: AppButtonSize.large,
                            )),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _elapsedSeconds == 0 ? null : _resetSession,
                icon: const Icon(Icons.replay_rounded, size: 19),
                label: Text('brushing.reset'.tr()),
                style: AppButtonStyles.outlined(
                  context,
                  size: AppButtonSize.large,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sesli yönlendirme onay kutusu (kişiye özel hatırlanır)
          Material(
            color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => _toggleVoiceGuidance(!_voiceGuidanceEnabled),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _voiceGuidanceEnabled,
                        onChanged: (val) => _toggleVoiceGuidance(val ?? true),
                        activeColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      _voiceGuidanceEnabled
                          ? Icons.record_voice_over_rounded
                          : Icons.voice_over_off_rounded,
                      size: 18,
                      color: _voiceGuidanceEnabled
                          ? AppColors.primary
                          : mutedColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'brushing.voice_guidance_title'.tr(),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _voiceGuidanceEnabled
                                ? 'brushing.voice_guidance_on'.tr()
                                : 'brushing.voice_guidance_off'.tr(),
                            style: TextStyle(
                              fontSize: 11,
                              color: mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // 30 sn kısa bip sesi onay kutusu (her 30 sn'de bir kez, bölge geçişinde)
          Material(
            color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => _toggleShortBeep(!_shortBeepEnabled),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _shortBeepEnabled,
                        onChanged: (val) => _toggleShortBeep(val ?? false),
                        activeColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      _shortBeepEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      size: 18,
                      color: _shortBeepEnabled
                          ? AppColors.primary
                          : mutedColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'brushing.short_beep_title'.tr(),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _shortBeepEnabled
                                ? 'brushing.short_beep_on'.tr()
                                : 'brushing.short_beep_off'.tr(),
                            style: TextStyle(
                              fontSize: 11,
                              color: mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Kum saati tik sesi onay kutusu (sadece kum saati modunda görünür)
          if (_timerStyle == BrushingTimerStyle.hourglass)
            Material(
              color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => _toggleHourglassTick(!_hourglassTickEnabled),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _hourglassTickEnabled,
                          onChanged: (val) => _toggleHourglassTick(val ?? false),
                          activeColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(
                        _hourglassTickEnabled
                            ? Icons.timer_rounded
                            : Icons.timer_off_rounded,
                        size: 18,
                        color: _hourglassTickEnabled
                            ? AppColors.primary
                            : mutedColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'brushing.hourglass_tick_title'.tr(),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _hourglassTickEnabled
                                  ? 'brushing.hourglass_tick_on'.tr()
                                  : 'brushing.hourglass_tick_off'.tr(),
                              style: TextStyle(
                                fontSize: 11,
                                color: mutedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMusicPlayerCard(
    BuildContext context,
    Color cardColor,
    bool isDark,
    Color mutedColor,
  ) {
    final maxMs =
        _musicDuration.inMilliseconds > 0 ? _musicDuration.inMilliseconds.toDouble() : 1.0;
    final posMs = _musicPosition.inMilliseconds.toDouble().clamp(0.0, maxMs);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _hasValidMusic
              ? AppColors.purpleAccent.withValues(alpha: 0.35)
              : (isDark
                  ? AppColors.borderDark.withValues(alpha: 0.45)
                  : AppColors.borderLight),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.purpleAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.music_note_rounded,
                  color: AppColors.purpleAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'brushing.music_title'.tr(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      _hasValidMusic
                          ? (_musicName ?? 'brushing.selected_music'.tr())
                          : 'brushing.no_music_for_user'.tr(args: [widget.user.name]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: _hasValidMusic ? AppColors.purpleAccent : mutedColor,
                        fontWeight:
                            _hasValidMusic ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _isLoadingMusic ? null : _pickUserMusic,
                icon: _isLoadingMusic
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.library_music_rounded, size: 16),
                label: Text(
                  _hasValidMusic
                      ? 'brushing.change_music'.tr()
                      : 'brushing.select_music'.tr(),
                  style: const TextStyle(fontSize: 12),
                ),
                style: AppButtonStyles.outlined(
                  context,
                  color: AppColors.purpleAccent,
                  size: AppButtonSize.compact,
                ),
              ),
            ],
          ),
          if (_hasValidMusic) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.inputFillDark
                    : AppColors.inputFillLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: _toggleMusicPreview,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.purpleAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isMusicPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 12,
                            ),
                          ),
                          child: Slider(
                            value: posMs,
                            min: 0,
                            max: maxMs,
                            activeColor: AppColors.purpleAccent,
                            inactiveColor: AppColors.purpleAccent
                                .withValues(alpha: 0.2),
                            onChanged: _musicDuration.inMilliseconds > 0
                                ? (v) {
                                    _audioPlayer.seek(
                                      Duration(milliseconds: v.round()),
                                    );
                                  }
                                : null,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(_musicPosition),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: mutedColor,
                                ),
                              ),
                              Text(
                                _musicDuration.inMilliseconds > 0
                                    ? _formatDuration(_musicDuration)
                                    : '--:--',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: mutedColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _toggleMute,
                    tooltip: _isMuted
                        ? 'brushing.unmute'.tr()
                        : 'brushing.mute'.tr(),
                    icon: Icon(
                      _isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: _isMuted ? mutedColor : AppColors.purpleAccent,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Ses seviyesi ayarlama çubuğu (kişiye özel hatırlanır)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.inputFillDark
                    : AppColors.inputFillLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    _isMuted || _musicVolume <= 0.0
                        ? Icons.volume_off_rounded
                        : (_musicVolume < 0.5
                            ? Icons.volume_down_rounded
                            : Icons.volume_up_rounded),
                    size: 18,
                    color: _isMuted || _musicVolume <= 0.0
                        ? mutedColor
                        : AppColors.purpleAccent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'brushing.volume_label'.tr(),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: mutedColor,
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3.5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6.5,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 12,
                        ),
                      ),
                      child: Slider(
                        value: _isMuted ? 0.0 : _musicVolume,
                        min: 0.0,
                        max: 1.0,
                        activeColor: AppColors.purpleAccent,
                        inactiveColor:
                            AppColors.purpleAccent.withValues(alpha: 0.2),
                        onChanged: _onMusicVolumeChanged,
                        onChangeEnd: _onMusicVolumeChangeEnd,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text(
                      '${((_isMuted ? 0.0 : _musicVolume) * 100).round()}%',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _isMuted || _musicVolume <= 0.0
                            ? mutedColor
                            : AppColors.purpleAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'brushing.music_hint'.tr(),
              style: TextStyle(fontSize: 11.5, color: mutedColor),
            ),
          ],
          const SizedBox(height: 10),
          // Süre bittiğinde müzik devam etsin onay kutusu (kişiye özel hatırlanır)
          Material(
            color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () =>
                  _toggleContinueMusicAfterFinish(!_continueMusicAfterFinish),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _continueMusicAfterFinish,
                        onChanged: (val) =>
                            _toggleContinueMusicAfterFinish(val ?? false),
                        activeColor: AppColors.purpleAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      _continueMusicAfterFinish
                          ? Icons.all_inclusive_rounded
                          : Icons.stop_circle_outlined,
                      size: 18,
                      color: _continueMusicAfterFinish
                          ? AppColors.purpleAccent
                          : mutedColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'brushing.continue_music_title'.tr(),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _continueMusicAfterFinish
                                ? 'brushing.continue_music_on'.tr()
                                : 'brushing.continue_music_off'.tr(),
                            style: TextStyle(
                              fontSize: 11,
                              color: mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Aynı müzik kaldığı yerden devam etsin onay kutusu (kişiye özel hatırlanır)
          Material(
            color: isDark ? AppColors.inputFillDark : AppColors.inputFillLight,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () =>
                  _toggleResumeSameMusic(!_resumeSameMusicFromLastPos),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _resumeSameMusicFromLastPos,
                        onChanged: (val) =>
                            _toggleResumeSameMusic(val ?? false),
                        activeColor: AppColors.purpleAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      _resumeSameMusicFromLastPos
                          ? Icons.play_circle_outline_rounded
                          : Icons.replay_rounded,
                      size: 18,
                      color: _resumeSameMusicFromLastPos
                          ? AppColors.purpleAccent
                          : mutedColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'brushing.resume_music_title'.tr(),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _resumeSameMusicFromLastPos
                                ? 'brushing.resume_music_on'.tr()
                                : 'brushing.resume_music_off'.tr(),
                            style: TextStyle(
                              fontSize: 11,
                              color: mutedColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullscreenHourglassOverlay(BuildContext context) {
    final media = MediaQuery.of(context);
    final availableW = media.size.width - 32;
    final availableH = media.size.height - media.padding.top - media.padding.bottom - 140;
    // İki 45° elmas üst üste (toplam yükseklik ≈ width * 1.85 + alt rozet ~36px)
    final double fullscreenWidth = math
        .min(availableW * 0.92, (availableH - 44) / 1.85)
        .clamp(180.0, 360.0);

    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _isHourglassFullscreen = false);
        },
        child: Container(
          color: Colors.black,
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.user.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _isCompleted
                                ? 'brushing.completed_2min'.tr()
                                : 'brushing.active_quarter'.tr(args: [_quarterLabels[_activeQuarterIndex]]),
                            style: TextStyle(
                              color: _isCompleted
                                  ? AppColors.greenSuccess
                                  : Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.close_fullscreen_rounded,
                              color: Colors.white70,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'brushing.minimize'.tr(),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        brightness: Brightness.dark,
                      ),
                      child: DotMatrixHourglassTimer(
                        controller: _hourglassController,
                        elapsedSeconds: _elapsedSeconds,
                        targetSeconds: _targetSeconds,
                        isRunning: _isRunning,
                        isCompleted: _isCompleted,
                        width: fullscreenWidth,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _isHourglassFullscreen = false);
                        },
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    'brushing.tap_to_minimize'.tr(),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSaveBar(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          top: BorderSide(
            color: isDark
                ? AppColors.borderDark.withValues(alpha: 0.5)
                : AppColors.borderLight,
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: (_isCompleted && !_isSaving) ? _saveBrushingRecord : null,
          icon: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Icon(
                  _isCompleted ? Icons.check_circle_rounded : Icons.lock_clock,
                  size: 20,
                ),
          label: Text(
            _isSaving
                ? 'brushing.saving'.tr()
                : (_isCompleted
                    ? 'brushing.save_brushing'.tr()
                    : 'brushing.save_brushing_remaining'.tr(args: [_formatSeconds(_remainingSeconds)])),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          style: AppButtonStyles.success(
            context,
            size: AppButtonSize.large,
            fullWidth: true,
          ),
        ),
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  const _TimerRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}

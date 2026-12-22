import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../../data/services/supabase_service.dart';
import '../constants/app_locales.dart';
import 'device_config_service.dart';
import 'music_config_service.dart';
import 'sync_service.dart';

/// Uygulama açılışındaki servis başlatmalarını splash animasyonu oynarken
/// paralel, idempotent ve hata toleranslı şekilde yürüten merkezi servis.
class AppBootstrapService {
  static final AppBootstrapService _instance = AppBootstrapService._internal();
  factory AppBootstrapService() => _instance;
  AppBootstrapService._internal()
      : _customSteps = null,
        _timeout = const Duration(seconds: 8);

  /// Birim testler için özelleştirilebilir adımlar ve zaman aşımı ile örnek oluşturur.
  @visibleForTesting
  AppBootstrapService.forTesting({
    required List<Future<void> Function()> steps,
    Duration timeout = const Duration(seconds: 8),
  })  : _customSteps = steps,
        _timeout = timeout;

  final List<Future<void> Function()>? _customSteps;
  final Duration _timeout;

  Future<void>? _inFlight;
  bool _completed = false;

  /// Başlatma sürecinin tamamlanıp tamamlanmadığını döndürür.
  bool get isCompleted => _completed;

  /// Servis başlatmalarını bir kez çalıştırır.
  /// Aynı anda birden fazla kez çağrılırsa mevcut işlemi paylaşır.
  Future<void> initialize() {
    if (_completed) {
      return Future<void>.value();
    }
    return _inFlight ??= _runWithTimeout();
  }

  Future<void> _runWithTimeout() async {
    try {
      await _runAllSteps().timeout(
        _timeout,
        onTimeout: () {
          debugPrint(
            'AppBootstrapService: Başlatma ${_timeout.inSeconds} sn zaman aşımına uğradı, akış devam ediyor.',
          );
        },
      );
    } catch (e) {
      debugPrint('AppBootstrapService beklenmeyen hata: $e');
    } finally {
      _completed = true;
    }
  }

  Future<void> _runAllSteps() async {
    final steps = _customSteps ?? _defaultSteps();
    for (final step in steps) {
      try {
        await step();
      } catch (e) {
        debugPrint('AppBootstrapService adım hatası (atlandı): $e');
      }
    }
  }

  List<Future<void> Function()> _defaultSteps() {
    return [
      () async {
        try {
          await dotenv.load(fileName: '.env');
        } catch (e) {
          debugPrint('dotenv load error: $e');
        }
      },
      () async {
        for (final opt in AppLocales.options) {
          try {
            await initializeDateFormatting(opt.intlCode, null);
          } catch (e) {
            debugPrint('initializeDateFormatting(${opt.intlCode}) error: $e');
          }
        }
      },
      () async {
        // Sadece Supabase modu seçiliyse açılışta Supabase'i başlat.
        // Tamamen çevrimdışı (local) modda sıfır ağ çağrısı ile açılır.
        final storageMode = await DeviceConfigService.getStorageMode();
        final hasSelectedMode =
            await DeviceConfigService.hasSelectedStorageMode();
        if (hasSelectedMode && storageMode == StorageMode.supabase) {
          try {
            await SupabaseService().ensureInitialized();
          } catch (e) {
            debugPrint('Supabase initialize error: $e');
          }
        }
      },
      () async {
        try {
          await DeviceConfigService.isBackgroundRunEnabled();
        } catch (e) {
          debugPrint('Background setting load error: $e');
        }
      },
      () async {
        try {
          await MusicConfigService().init();
        } catch (e) {
          debugPrint('MusicConfigService init error: $e');
        }
      },
      () async {
        try {
          await SyncService().init();
        } catch (e) {
          debugPrint('SyncService init error: $e');
        }
      },
    ];
  }
}

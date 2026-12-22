import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_locales.dart';
import 'core/providers/mascot_provider.dart';
import 'core/providers/theme_provider.dart';
import 'core/services/device_config_service.dart';
import 'core/services/music_config_service.dart';
import 'core/services/sync_service.dart';
import 'core/theme/app_theme.dart';
import 'data/services/supabase_service.dart';
import 'ui/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  // Ekran yönünü sadece dikey (portrait) olarak kilitle
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint('dotenv load error: $e');
  }

  for (final opt in AppLocales.options) {
    try {
      await initializeDateFormatting(opt.intlCode, null);
    } catch (e) {
      debugPrint('initializeDateFormatting(${opt.intlCode}) error: $e');
    }
  }

  // Sadece Supabase modu seçiliyse açılışta Supabase'i başlat.
  // Tamamen çevrimdışı (local) modda sıfır ağ çağrısı ile açılır;
  // kullanıcı sonradan Supabase'e geçerse lazy olarak başlatılır.
  final storageMode = await DeviceConfigService.getStorageMode();
  final hasSelectedMode = await DeviceConfigService.hasSelectedStorageMode();
  if (hasSelectedMode && storageMode == StorageMode.supabase) {
    try {
      await SupabaseService().ensureInitialized();
    } catch (e) {
      debugPrint('Supabase initialize error: $e');
    }
  }

  try {
    await DeviceConfigService.isBackgroundRunEnabled();
  } catch (e) {
    debugPrint('Background setting load error: $e');
  }

  try {
    await MusicConfigService().init();
  } catch (e) {
    debugPrint('MusicConfigService init error: $e');
  }

  final syncService = SyncService();
  try {
    await syncService.init();
  } catch (e) {
    debugPrint('SyncService init error: $e');
  }

  runApp(
    EasyLocalization(
      supportedLocales: AppLocales.supportedLocales,
      path: AppLocales.translationsPath,
      fallbackLocale: AppLocales.fallbackLocale,
      useOnlyLangCode: false,
      saveLocale: true,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => MascotProvider()),
          ChangeNotifierProvider.value(value: syncService),
        ],
        child: const FunBrushAiApp(),
      ),
    ),
  );
}

class FunBrushAiApp extends StatefulWidget {
  const FunBrushAiApp({super.key});

  @override
  State<FunBrushAiApp> createState() => _FunBrushAiAppState();
}

class _FunBrushAiAppState extends State<FunBrushAiApp>
    with WidgetsBindingObserver {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    // Handle initial link if app was launched via deep link
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }
    } catch (e) {
      debugPrint('getInitialLink error: $e');
    }

    // Listen for subsequent deep links
    _sub = _appLinks.uriLinkStream.listen(
      (Uri uri) {
        _handleDeepLink(uri);
      },
      onError: (err) {
        debugPrint('uriLinkStream error: $err');
      },
    );
  }

  Future<void> _handleDeepLink(Uri uri) async {
    debugPrint('Deep link received: $uri');
    if (uri.scheme == 'funbrushai') {
      await SupabaseService().handleAuthCallbackUri(uri);
    } else {
      await SupabaseService().ensureInitialized();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !SyncService().isLocalMode) {
      SyncService().tryAutoSyncPending();
    } else if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        !DeviceConfigService.backgroundRunEnabledNotifier.value) {
      MusicConfigService().pauseForBackground();
    }
  }

  @override
  Widget build(BuildContext context) {
    AppLocales.setActiveLocale(context.locale);

    return MaterialApp(
      title: 'FunBrush AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: Provider.of<ThemeProvider>(context).themeMode,
      home: const HomeScreen(),
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/mascot_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/services/device_config_service.dart';
import 'core/services/music_config_service.dart';
import 'core/services/sync_service.dart';
import 'core/theme/app_theme.dart';
import 'data/services/supabase_service.dart';
import 'ui/screens/home_screen.dart';
import 'package:uni_links/uni_links.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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

  try {
    await initializeDateFormatting('tr', null);
  } catch (e) {
    debugPrint('initializeDateFormatting error: $e');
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
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => MascotProvider()),
        ChangeNotifierProvider.value(value: syncService),
      ],
      child: const FunBrushAiApp(),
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
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    // Handle initial link if app was launched via deep link
    try {
      final initialUri = await getInitialUri();
      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }
    } catch (e) {
      debugPrint('getInitialUri error: $e');
    }

    // Listen for subsequent deep links
    _sub = uriLinkStream.listen(
      (Uri? uri) {
        if (uri != null) {
          _handleDeepLink(uri);
        }
      },
      onError: (err) {
        debugPrint('uriLinkStream error: $err');
      },
    );
  }

  void _handleDeepLink(Uri uri) {
    debugPrint('Deep link received: $uri');
    // Supabase Flutter SDK automatically handles auth deep links
    // when the app is already initialized. The session will be restored.
    // We just need to ensure Supabase is initialized.
    SupabaseService().ensureInitialized();
  }

  @override
  void dispose() {
    _sub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !SyncService().isLocalMode) {
      SyncService().tryAutoSyncPending();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FunBrush AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: Provider.of<ThemeProvider>(context).themeMode,
      home: const HomeScreen(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr', 'TR'),
      ],
    );
  }
}

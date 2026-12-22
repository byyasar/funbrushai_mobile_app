import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocaleOption {
  final Locale locale;
  final String nativeName;
  final String englishName;
  final String flag;
  final String ttsCode;
  final String intlCode;
  final bool isCjk;

  const AppLocaleOption({
    required this.locale,
    required this.nativeName,
    required this.englishName,
    required this.flag,
    required this.ttsCode,
    required this.intlCode,
    this.isCjk = false,
  });

  String get tag => '${locale.languageCode}-${locale.countryCode ?? ''}';
}

/// Uygulamanın desteklediği 10 dil için merkezi yapılandırma ve yardımcı metodlar.
class AppLocales {
  AppLocales._();

  static const String translationsPath = 'assets/translations';
  static const String useSystemLocalePrefsKey = 'app_use_system_locale';

  static const Locale fallbackLocale = Locale('en', 'US');

  static const List<AppLocaleOption> options = [
    AppLocaleOption(
      locale: Locale('tr', 'TR'),
      nativeName: 'Türkçe',
      englishName: 'Turkish',
      flag: '🇹🇷',
      ttsCode: 'tr-TR',
      intlCode: 'tr_TR',
    ),
    AppLocaleOption(
      locale: Locale('en', 'US'),
      nativeName: 'English',
      englishName: 'English',
      flag: '🇺🇸',
      ttsCode: 'en-US',
      intlCode: 'en_US',
    ),
    AppLocaleOption(
      locale: Locale('ja', 'JP'),
      nativeName: '日本語',
      englishName: 'Japanese',
      flag: '🇯🇵',
      ttsCode: 'ja-JP',
      intlCode: 'ja_JP',
      isCjk: true,
    ),
    AppLocaleOption(
      locale: Locale('de', 'DE'),
      nativeName: 'Deutsch',
      englishName: 'German',
      flag: '🇩🇪',
      ttsCode: 'de-DE',
      intlCode: 'de_DE',
    ),
    AppLocaleOption(
      locale: Locale('fr', 'FR'),
      nativeName: 'Français',
      englishName: 'French',
      flag: '🇫🇷',
      ttsCode: 'fr-FR',
      intlCode: 'fr_FR',
    ),
    AppLocaleOption(
      locale: Locale('es', 'ES'),
      nativeName: 'Español',
      englishName: 'Spanish',
      flag: '🇪🇸',
      ttsCode: 'es-ES',
      intlCode: 'es_ES',
    ),
    AppLocaleOption(
      locale: Locale('ko', 'KR'),
      nativeName: '한국어',
      englishName: 'Korean',
      flag: '🇰🇷',
      ttsCode: 'ko-KR',
      intlCode: 'ko_KR',
      isCjk: true,
    ),
    AppLocaleOption(
      locale: Locale('zh', 'CN'),
      nativeName: '简体中文',
      englishName: 'Chinese (Simplified)',
      flag: '🇨🇳',
      ttsCode: 'zh-CN',
      intlCode: 'zh_CN',
      isCjk: true,
    ),
    AppLocaleOption(
      locale: Locale('zh', 'TW'),
      nativeName: '繁體中文',
      englishName: 'Chinese (Traditional)',
      flag: '🇹🇼',
      ttsCode: 'zh-TW',
      intlCode: 'zh_TW',
      isCjk: true,
    ),
    AppLocaleOption(
      locale: Locale('pt', 'BR'),
      nativeName: 'Português (Brasil)',
      englishName: 'Portuguese (Brazil)',
      flag: '🇧🇷',
      ttsCode: 'pt-BR',
      intlCode: 'pt_BR',
    ),
  ];

  static List<Locale> get supportedLocales =>
      options.map((e) => e.locale).toList(growable: false);

  static AppLocaleOption optionFor(Locale locale) {
    for (final opt in options) {
      if (opt.locale.languageCode == locale.languageCode &&
          opt.locale.countryCode == locale.countryCode) {
        return opt;
      }
    }
    for (final opt in options) {
      if (opt.locale.languageCode == locale.languageCode) {
        return opt;
      }
    }
    return options.firstWhere((o) => o.locale == fallbackLocale);
  }

  static String ttsLanguageFor(Locale locale) => optionFor(locale).ttsCode;

  static String intlLocaleFor(Locale locale) => optionFor(locale).intlCode;

  static bool isCjk(Locale locale) => optionFor(locale).isCjk;

  static String nativeNameFor(Locale locale) => optionFor(locale).nativeName;

  static String flagFor(Locale locale) => optionFor(locale).flag;

  /// Uygulamanın son aktif TTS dil kodunu saklar (BuildContext olmayan servisler için).
  static String _activeTtsCode = 'en-US';
  static Locale _activeLocale = fallbackLocale;

  static Locale get activeLocale => _activeLocale;
  static String get activeTtsCode => _activeTtsCode;

  static void setActiveLocale(Locale locale) {
    final opt = optionFor(locale);
    _activeLocale = opt.locale;
    _activeTtsCode = opt.ttsCode;
  }

  static Future<bool> isUsingSystemLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(useSystemLocalePrefsKey) ?? true;
  }

  static Future<void> setUsingSystemLocale(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(useSystemLocalePrefsKey, value);
  }
}

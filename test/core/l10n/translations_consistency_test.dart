import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/constants/app_locales.dart';

Map<String, String> _flatten(Map<String, dynamic> map, [String prefix = '']) {
  final result = <String, String>{};
  map.forEach((key, value) {
    final fullKey = prefix.isEmpty ? key : '$prefix.$key';
    if (value is Map<String, dynamic>) {
      result.addAll(_flatten(value, fullKey));
    } else if (value is String) {
      result[fullKey] = value;
    } else {
      fail('Unexpected value type for key "$fullKey": ${value.runtimeType}');
    }
  });
  return result;
}

int _countPlaceholders(String value) => RegExp(r'\{\}').allMatches(value).length;

void main() {
  test('All 10 translation JSON files share the exact same key set and placeholders', () {
    final baseFile = File('${AppLocales.translationsPath}/tr-TR.json');
    expect(baseFile.existsSync(), isTrue, reason: 'Base file tr-TR.json missing');
    final baseMap = _flatten(jsonDecode(baseFile.readAsStringSync()) as Map<String, dynamic>);
    expect(baseMap.isNotEmpty, isTrue);

    for (final opt in AppLocales.options) {
      final file = File('${AppLocales.translationsPath}/${opt.tag}.json');
      expect(file.existsSync(), isTrue, reason: 'Missing translation file: ${file.path}');

      final currentMap = _flatten(jsonDecode(file.readAsStringSync()) as Map<String, dynamic>);
      final missingKeys = baseMap.keys.toSet().difference(currentMap.keys.toSet());
      final extraKeys = currentMap.keys.toSet().difference(baseMap.keys.toSet());

      expect(missingKeys, isEmpty, reason: '${opt.tag} missing keys: $missingKeys');
      expect(extraKeys, isEmpty, reason: '${opt.tag} extra keys: $extraKeys');

      for (final entry in baseMap.entries) {
        final translated = currentMap[entry.key]!;
        expect(translated.trim(), isNotEmpty, reason: '${opt.tag} has empty value for ${entry.key}');
        expect(
          _countPlaceholders(translated),
          equals(_countPlaceholders(entry.value)),
          reason: '${opt.tag} placeholder count mismatch for ${entry.key}',
        );
      }
    }
  });
}

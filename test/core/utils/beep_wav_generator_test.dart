import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/utils/beep_wav_generator.dart';

void main() {
  group('BeepWavGenerator', () {
    void expectValidWav(Uint8List bytes) {
      expect(bytes.length, greaterThan(44));
      final header = String.fromCharCodes(bytes.sublist(0, 4));
      final wave = String.fromCharCodes(bytes.sublist(8, 12));
      final fmt = String.fromCharCodes(bytes.sublist(12, 16));
      final data = String.fromCharCodes(bytes.sublist(36, 40));

      expect(header, 'RIFF');
      expect(wave, 'WAVE');
      expect(fmt, 'fmt ');
      expect(data, 'data');

      final bd = ByteData.sublistView(bytes);
      final riffSize = bd.getUint32(4, Endian.little);
      final dataSize = bd.getUint32(40, Endian.little);
      expect(riffSize, bytes.length - 8);
      expect(dataSize, bytes.length - 44);

      // Ses verisinin sıfırdan farklı (gerçek sinyal içerdiğini) doğrula
      int peak = 0;
      for (int i = 44; i < bytes.length - 1; i += 2) {
        final sample = bd.getInt16(i, Endian.little).abs();
        if (sample > peak) peak = sample;
      }
      expect(peak, greaterThan(5000));
    }

    test('generateShortBeep produces valid non-silent WAV for quarter & final', () {
      final quarter = BeepWavGenerator.generateShortBeep(isFinal: false);
      final fin = BeepWavGenerator.generateShortBeep(isFinal: true);

      expectValidWav(quarter);
      expectValidWav(fin);
      expect(fin.length, greaterThan(quarter.length));
    });

    test('generateChimeCue produces valid non-silent WAV for quarter & final', () {
      final quarter = BeepWavGenerator.generateChimeCue(isFinal: false);
      final fin = BeepWavGenerator.generateChimeCue(isFinal: true);

      expectValidWav(quarter);
      expectValidWav(fin);
      expect(fin.length, greaterThan(quarter.length));
    });

    test('generateHourglassTick produces valid non-silent short WAV', () {
      final tick = BeepWavGenerator.generateHourglassTick();
      expectValidWav(tick);
      expect(tick.length, lessThan(10000));
    });
  });
}

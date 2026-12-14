import 'dart:math' as math;
import 'dart:typed_data';

/// 30/60/90/120 sn bölge geçiş uyarıları için bellek içi 16-bit PCM WAV sesleri üretir.
/// iOS ve Android'de `SystemSoundType.alert` sessiz kalabildiği için gerçek WAV
/// dosyası sentezlenip `AudioPlayer` ile çalınır.
class BeepWavGenerator {
  static const int sampleRate = 44100;

  /// Kısa bölge geçiş bipsi (30, 60, 90 sn) veya bitiş bipsi (120 sn).
  static Uint8List generateShortBeep({bool isFinal = false}) {
    final notes = isFinal
        ? const <_BeepNote>[
            _BeepNote(freqHz: 1046.50, startSec: 0.00, durationSec: 0.18), // C6
            _BeepNote(freqHz: 1318.51, startSec: 0.16, durationSec: 0.18), // E6
            _BeepNote(freqHz: 1567.98, startSec: 0.32, durationSec: 0.34), // G6
          ]
        : const <_BeepNote>[
            _BeepNote(freqHz: 1046.50, startSec: 0.00, durationSec: 0.13), // C6
            _BeepNote(freqHz: 1396.91, startSec: 0.16, durationSec: 0.18), // F6
          ];
    return _synthesizeWav(notes, gain: 0.92, decayRate: 3.2);
  }

  /// Uyarı tipi "Bip" seçiliyse çalınan net çift-tonlu çan/bip (30, 60, 90, 120 sn).
  static Uint8List generateChimeCue({bool isFinal = false}) {
    final notes = isFinal
        ? const <_BeepNote>[
            _BeepNote(freqHz: 1046.50, startSec: 0.00, durationSec: 0.26), // C6
            _BeepNote(freqHz: 1318.51, startSec: 0.20, durationSec: 0.26), // E6
            _BeepNote(freqHz: 1567.98, startSec: 0.40, durationSec: 0.46), // G6
          ]
        : const <_BeepNote>[
            _BeepNote(freqHz: 880.00, startSec: 0.00, durationSec: 0.22), // A5
            _BeepNote(freqHz: 1174.66, startSec: 0.17, durationSec: 0.34), // D6
          ];
    return _synthesizeWav(notes, gain: 0.90, decayRate: 4.2);
  }

  /// Kum saati modunda her kum tanesi düştüğünde çalınan kısa, net tik sesi.
  static Uint8List generateHourglassTick() {
    const durationSec = 0.055;
    final totalFrames = (durationSec * sampleRate).ceil();
    final attackFrames = math.max(1, (0.002 * sampleRate).round());
    final dataSize = totalFrames * 2;
    final buffer = ByteData(44 + dataSize);

    _writeAscii(buffer, 0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    _writeAscii(buffer, 8, 'WAVE');
    _writeAscii(buffer, 12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little);
    buffer.setUint16(22, 1, Endian.little);
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    _writeAscii(buffer, 36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int f = 0; f < totalFrames; f++) {
      final t = f / sampleRate;
      final attack = f < attackFrames ? f / attackFrames : 1.0;
      final env = attack * math.exp(-75.0 * t);
      // Kısa, net mekanik tik tonu (1650 Hz + 3100 Hz üst harmonik)
      final wave = math.sin(2.0 * math.pi * 1650.0 * t) * 0.65 +
          math.sin(2.0 * math.pi * 3100.0 * t) * 0.35;
      final sample = (wave * env * 0.85).clamp(-1.0, 1.0);
      final pcm = (sample * 32767.0).round().clamp(-32768, 32767);
      buffer.setInt16(44 + f * 2, pcm, Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  static Uint8List _synthesizeWav(
    List<_BeepNote> notes, {
    required double gain,
    required double decayRate,
  }) {
    double totalSec = 0.0;
    for (final note in notes) {
      final end = note.startSec + note.durationSec;
      if (end > totalSec) totalSec = end;
    }

    final totalFrames = (totalSec * sampleRate).ceil();
    final mix = Float64List(totalFrames);

    for (final note in notes) {
      final startFrame = (note.startSec * sampleRate).round();
      final noteFrames = (note.durationSec * sampleRate).round();
      final attackFrames = math.max(1, (0.010 * sampleRate).round());
      final releaseFrames = math.max(1, (0.015 * sampleRate).round());

      for (int f = 0; f < noteFrames; f++) {
        final outIdx = startFrame + f;
        if (outIdx >= totalFrames) break;

        final t = f / sampleRate;
        final attack = f < attackFrames ? f / attackFrames : 1.0;
        final decay = math.exp(-decayRate * (f / noteFrames));
        final release = f > noteFrames - releaseFrames
            ? (noteFrames - f) / releaseFrames
            : 1.0;
        final env = attack * decay * release;

        // Temel frekans + hafif 2. harmonik ile net ve kulağa hoş bip tonu
        final wave = math.sin(2.0 * math.pi * note.freqHz * t) * 0.80 +
            math.sin(2.0 * math.pi * note.freqHz * 2.0 * t) * 0.20;
        mix[outIdx] += wave * env * gain;
      }
    }

    final dataSize = totalFrames * 2; // 16-bit mono
    final buffer = ByteData(44 + dataSize);

    // RIFF header
    _writeAscii(buffer, 0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    _writeAscii(buffer, 8, 'WAVE');

    // fmt chunk
    _writeAscii(buffer, 12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM
    buffer.setUint16(20, 1, Endian.little); // AudioFormat = PCM
    buffer.setUint16(22, 1, Endian.little); // NumChannels = 1
    buffer.setUint32(24, sampleRate, Endian.little); // SampleRate
    buffer.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    buffer.setUint16(32, 2, Endian.little); // BlockAlign
    buffer.setUint16(34, 16, Endian.little); // BitsPerSample

    // data chunk
    _writeAscii(buffer, 36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < totalFrames; i++) {
      final clamped = mix[i].clamp(-1.0, 1.0);
      final pcm = (clamped * 32767.0).round().clamp(-32768, 32767);
      buffer.setInt16(44 + i * 2, pcm, Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  static void _writeAscii(ByteData data, int offset, String value) {
    for (int i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }
}

class _BeepNote {
  final double freqHz;
  final double startSec;
  final double durationSec;

  const _BeepNote({
    required this.freqHz,
    required this.startSec,
    required this.durationSec,
  });
}

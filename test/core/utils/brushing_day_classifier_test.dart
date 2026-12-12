import 'package:flutter_test/flutter_test.dart';
import 'package:fun_brush_ai_mobile_app/core/utils/brushing_day_classifier.dart';
import 'package:fun_brush_ai_mobile_app/data/models/brushing_record.dart';

BrushingRecord _rec(
  int year,
  int month,
  int day,
  int hour,
  int minute, {
  String? id,
}) {
  return BrushingRecord(
    id: id ?? '$year-$month-$day-$hour:$minute',
    brushId: 'brush-1',
    createdAt: DateTime(year, month, day, hour, minute),
    durationSeconds: 120,
  );
}

void main() {
  group('BrushingDayClassifier.logicalDateOf', () {
    test('03:59 bir önceki takvim gününe aittir', () {
      final logical = BrushingDayClassifier.logicalDateOf(
        DateTime(2026, 3, 15, 3, 59),
      );
      expect(logical, DateTime(2026, 3, 14));
    });

    test('04:00 yeni takvim gününe aittir', () {
      final logical = BrushingDayClassifier.logicalDateOf(
        DateTime(2026, 3, 15, 4, 0),
      );
      expect(logical, DateTime(2026, 3, 15));
    });

    test('Ay sonu geçişi: 1 Nisan 01:15 -> 31 Mart', () {
      final logical = BrushingDayClassifier.logicalDateOf(
        DateTime(2026, 4, 1, 1, 15),
      );
      expect(logical, DateTime(2026, 3, 31));
    });
  });

  group('BrushingDayClassifier.classifyByDay', () {
    test('Normal gün: 08:30 ve 22:00 -> Tam Gün (Sabah + Akşam)', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 8, 30),
        _rec(2026, 3, 10, 22, 0),
      ]);

      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.isFullDay, isTrue);
      expect(day.effectiveSessionCount, 2);
      expect(day.morning.length, 1);
      expect(day.morning.first.createdAt.hour, 8);
      expect(day.evening.length, 1);
      expect(day.evening.first.createdAt.hour, 22);
    });

    test('Geç sabah (12:00+): 13:30 ve 22:30 -> Tam Gün (Sabah + Akşam)', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 13, 30),
        _rec(2026, 3, 10, 22, 30),
      ]);

      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.isFullDay, isTrue);
      expect(day.effectiveSessionCount, 2);
      expect(day.morning.first.createdAt.hour, 13);
      expect(day.evening.first.createdAt.hour, 22);
    });

    test('Gece yarısı sonrası (24:00+): 09:00 ve ertesi gün 00:45 -> Tam Gün', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 9, 0),
        _rec(2026, 3, 11, 0, 45),
      ]);

      expect(map.length, 1);
      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.isFullDay, isTrue);
      expect(day.morning.first.createdAt.hour, 9);
      expect(day.evening.first.createdAt.hour, 0);
      expect(day.evening.first.createdAt.minute, 45);
    });

    test('Hem geç sabah hem 24:00+: 14:00 ve ertesi gün 01:15 -> Tam Gün', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 14, 0),
        _rec(2026, 3, 11, 1, 15),
      ]);

      expect(map.length, 1);
      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.isFullDay, isTrue);
      expect(day.morning.first.createdAt.hour, 14);
      expect(day.evening.first.createdAt.hour, 1);
    });

    test('Spam koruması: 13:00 ve 13:15 (15 dk ara) -> Sadece Sabah', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 13, 0),
        _rec(2026, 3, 10, 13, 15),
      ]);

      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.isFullDay, isFalse);
      expect(day.hasMorning, isTrue);
      expect(day.hasEvening, isFalse);
      expect(day.effectiveSessionCount, 1);
      expect(day.morning.length, 2);
    });

    test('12:00 sınırında kısa tekrar: 11:30 ve 12:30 (1 saat ara) -> Sadece Sabah', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 11, 30),
        _rec(2026, 3, 10, 12, 30),
      ]);

      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.isFullDay, isFalse);
      expect(day.hasMorning, isTrue);
      expect(day.hasEvening, isFalse);
      expect(day.effectiveSessionCount, 1);
    });

    test('Tek kayıt 13:30 (< 15:00) -> Sadece Sabah', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 13, 30),
      ]);

      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.hasMorning, isTrue);
      expect(day.hasEvening, isFalse);
    });

    test('Tek kayıt 15:00 ve 21:30 (>= 15:00) -> Sadece Akşam', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 15, 0),
        _rec(2026, 3, 11, 21, 30),
      ]);

      expect(map[DateTime(2026, 3, 10)]!.hasMorning, isFalse);
      expect(map[DateTime(2026, 3, 10)]!.hasEvening, isTrue);
      expect(map[DateTime(2026, 3, 11)]!.hasMorning, isFalse);
      expect(map[DateTime(2026, 3, 11)]!.hasEvening, isTrue);
    });

    test('Tek kayıt ertesi gün 00:30 -> Önceki günün Akşamı', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 11, 0, 30),
      ]);

      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.hasMorning, isFalse);
      expect(day.hasEvening, isTrue);
      expect(day.evening.first.createdAt.minute, 30);
    });

    test('3 fırçalamalı gün (08:30, 13:00, 22:30) -> doğal 12:00 ayrımı', () {
      final map = BrushingDayClassifier.classifyByDay([
        _rec(2026, 3, 10, 8, 30),
        _rec(2026, 3, 10, 13, 0),
        _rec(2026, 3, 10, 22, 30),
      ]);

      final day = map[DateTime(2026, 3, 10)]!;
      expect(day.isFullDay, isTrue);
      expect(day.morning.length, 1);
      expect(day.evening.length, 2);
    });
  });

  group('BrushingDayClassifier.classifyForMonth ve ay sorgu aralığı', () {
    test('31 Mart 13:00 ve 1 Nisan 01:00 sadece Mart 31. güne yazılır', () {
      final records = [
        _rec(2026, 3, 31, 13, 0),
        _rec(2026, 4, 1, 1, 0),
      ];

      final march = BrushingDayClassifier.classifyForMonth(
        records,
        DateTime(2026, 3),
      );
      final april = BrushingDayClassifier.classifyForMonth(
        records,
        DateTime(2026, 4),
      );

      expect(march[31]?.isFullDay, isTrue);
      expect(april.isEmpty, isTrue);
    });

    test('monthQueryStart ve monthQueryEnd sınırları doğru', () {
      final start = BrushingDayClassifier.monthQueryStart(DateTime(2026, 3));
      final end = BrushingDayClassifier.monthQueryEnd(DateTime(2026, 3));

      expect(start, DateTime(2026, 3, 1, 4, 0, 0));
      expect(end, DateTime(2026, 4, 1, 3, 59, 59));
    });
  });
}

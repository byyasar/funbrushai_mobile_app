import '../../data/models/brushing_record.dart';

/// Tek bir mantıksal fırçalama gününe (04:00 - ertesi gün 03:59) ait
/// Sabah (1. oturum) ve Akşam (2. oturum) kayıtları.
class DailyBrushingSessions {
  final DateTime date;
  final List<BrushingRecord> morning;
  final List<BrushingRecord> evening;

  const DailyBrushingSessions({
    required this.date,
    required this.morning,
    required this.evening,
  });

  bool get hasMorning => morning.isNotEmpty;
  bool get hasEvening => evening.isNotEmpty;
  bool get isFullDay => hasMorning && hasEvening;
  bool get isEmpty => !hasMorning && !hasEvening;

  /// Günlük geçerli oturum sayısı (0, 1 veya 2).
  int get effectiveSessionCount => (hasMorning ? 1 : 0) + (hasEvening ? 1 : 0);

  /// Tüm kayıtlar kronolojik sırada.
  List<BrushingRecord> get allRecords => [...morning, ...evening]
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
}

/// Geç sabah (12:00+) ve gece yarısı sonrası (24:00+) fırçalamaları
/// doğru güne ve doğru oturuma (Sabah / Akşam) yerleştiren merkezi sınıflandırıcı.
///
/// Kurallar:
/// 1. Fırçalama günü 04:00'te başlar, ertesi gün 03:59'da biter ([dayCutoffHour]).
///    00:00 - 03:59 arası yapılan fırçalamalar bir önceki günün devamı sayılır.
/// 2. Aynı fırçalama günü içinde en az [minSessionGap] (3 saat) arayla
///    yapılan 2 veya daha fazla fırçalama, saatleri 12:00 sonrası olsa bile
///    Sabah (1. oturum) ve Akşam (2. oturum) olarak iki oturumu doldurur.
/// 3. Gün içinde tek oturum (veya < 3 saat aralıklı kısa tekrarlar) varsa
///    04:00 - 14:59 arası Sabah, 15:00 - 03:59 arası Akşam sayılır.
class BrushingDayClassifier {
  BrushingDayClassifier._();

  /// Gece yarısından sonra bir önceki güne dahil edilen saat eşiği (04:00 hariç).
  static const int dayCutoffHour = 4;

  /// İki kaydın ayrı oturum (Sabah + Akşam) sayılması için gereken minimum süre.
  static const Duration minSessionGap = Duration(hours: 3);

  /// Gün içinde yalnızca tek oturum varsa Sabah sayılacak üst saat sınırı (15:00 hariç).
  static const int singleRecordMorningCutoffHour = 15;

  /// Doğal sabah/akşam ayrım saati (gün içinde iki tarafta da kayıt varsa).
  static const int naturalMiddayHour = 12;

  /// Verilen yerel zamanın ait olduğu mantıksal fırçalama gününü döndürür (00:00:00).
  static DateTime logicalDateOf(DateTime dateTime) {
    final local = dateTime.toLocal();
    final calendarDay = DateTime(local.year, local.month, local.day);
    if (local.hour < dayCutoffHour) {
      return calendarDay.subtract(const Duration(days: 1));
    }
    return calendarDay;
  }

  /// Verilen ayın mantıksal başlangıç zamanı: ayın 1'i 04:00:00 (yerel).
  static DateTime monthQueryStart(DateTime month) {
    return DateTime(month.year, month.month, 1, dayCutoffHour);
  }

  /// Verilen ayın mantıksal bitiş zamanı: sonraki ayın 1'i 03:59:59 (yerel).
  static DateTime monthQueryEnd(DateTime month) {
    return DateTime(month.year, month.month + 1, 1, dayCutoffHour)
        .subtract(const Duration(seconds: 1));
  }

  /// Tüm kayıtları mantıksal gün bazında gruplayıp Sabah/Akşam olarak sınıflandırır.
  static Map<DateTime, DailyBrushingSessions> classifyByDay(
    List<BrushingRecord> records,
  ) {
    if (records.isEmpty) return {};

    final Map<DateTime, List<BrushingRecord>> grouped = {};
    for (final rec in records) {
      final day = logicalDateOf(rec.createdAt);
      grouped.putIfAbsent(day, () => []).add(rec);
    }

    final Map<DateTime, DailyBrushingSessions> result = {};
    for (final entry in grouped.entries) {
      final dayRecords = List<BrushingRecord>.from(entry.value)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      result[entry.key] = _classifySingleDay(entry.key, dayRecords);
    }
    return result;
  }

  /// Belirli bir ay için 1..daysInMonth gün anahtarlı sınıflandırma döndürür.
  static Map<int, DailyBrushingSessions> classifyForMonth(
    List<BrushingRecord> records,
    DateTime month,
  ) {
    final byDate = classifyByDay(records);
    final Map<int, DailyBrushingSessions> monthMap = {};
    for (final entry in byDate.entries) {
      if (entry.key.year == month.year && entry.key.month == month.month) {
        monthMap[entry.key.day] = entry.value;
      }
    }
    return monthMap;
  }

  static DailyBrushingSessions _classifySingleDay(
    DateTime logicalDate,
    List<BrushingRecord> sortedRecords,
  ) {
    if (sortedRecords.isEmpty) {
      return DailyBrushingSessions(
        date: logicalDate,
        morning: const [],
        evening: const [],
      );
    }

    final firstTime = sortedRecords.first.createdAt.toLocal();
    final lastTime = sortedRecords.last.createdAt.toLocal();
    final totalSpan = lastTime.difference(firstTime);

    // Tek oturum veya aralarında minimum süre olmayan ardışık tekrarlar
    if (sortedRecords.length == 1 || totalSpan < minSessionGap) {
      final isMorning = firstTime.hour >= dayCutoffHour &&
          firstTime.hour < singleRecordMorningCutoffHour;
      return DailyBrushingSessions(
        date: logicalDate,
        morning: isMorning ? sortedRecords : const [],
        evening: isMorning ? const [] : sortedRecords,
      );
    }

    // Gün içinde en az [minSessionGap] aralıklı 2+ oturum var.
    // Önce doğal 12:00 ayrımına bak: hem 04:00-11:59 hem 12:00-03:59 doluysa
    // doğal ayrımı koru.
    final naturalMorning = <BrushingRecord>[];
    final naturalEvening = <BrushingRecord>[];
    for (final rec in sortedRecords) {
      final local = rec.createdAt.toLocal();
      if (local.hour >= dayCutoffHour && local.hour < naturalMiddayHour) {
        naturalMorning.add(rec);
      } else {
        naturalEvening.add(rec);
      }
    }

    if (naturalMorning.isNotEmpty && naturalEvening.isNotEmpty) {
      return DailyBrushingSessions(
        date: logicalDate,
        morning: naturalMorning,
        evening: naturalEvening,
      );
    }

    // Tüm kayıtlar 12:00 sonrasında (örn. 13:30 + 22:30 veya 14:00 + 01:15)
    // veya tüm kayıtlar 12:00 öncesinde ama aralarında >= 3 saat var.
    // İlk kayıt ve ona < minSessionGap yakınlıktakiler Sabah, sonrakiler Akşam olur.
    final morning = <BrushingRecord>[];
    final evening = <BrushingRecord>[];
    for (final rec in sortedRecords) {
      final local = rec.createdAt.toLocal();
      if (local.difference(firstTime) < minSessionGap) {
        morning.add(rec);
      } else {
        evening.add(rec);
      }
    }

    return DailyBrushingSessions(
      date: logicalDate,
      morning: morning,
      evening: evening,
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../data/models/brushing_record.dart';
import '../../ui/widgets/user_role_badge.dart';
import '../utils/brushing_day_classifier.dart';

enum AchievementStarStatus { none, morningOnly, eveningOnly, full }

class AchievementPeriodData {
  final int startDay;
  final int endDay;
  final List<AchievementStarStatus> dailyStatus;

  const AchievementPeriodData({
    required this.startDay,
    required this.endDay,
    required this.dailyStatus,
  });
}

class BrushingReportPdfService {
  static final PdfColor _primaryColor = PdfColor.fromHex('#2563EB');
  static final PdfColor _primarySoft = PdfColor.fromHex('#EFF6FF');
  static final PdfColor _borderColor = PdfColor.fromHex('#CBD5E1');
  static final PdfColor _rowAltColor = PdfColor.fromHex('#F8FAFC');
  static final PdfColor _textDark = PdfColor.fromHex('#0F172A');
  static final PdfColor _textMuted = PdfColor.fromHex('#64748B');
  static final PdfColor _greenColor = PdfColor.fromHex('#16A34A');
  static final PdfColor _greenSoft = PdfColor.fromHex('#DCFCE7');
  static final PdfColor _amberColor = PdfColor.fromHex('#D97706');
  static final PdfColor _amberSoft = PdfColor.fromHex('#FEF3C7');
  static final PdfColor _graySoft = PdfColor.fromHex('#F1F5F9');

  static String buildSafeFileName(
    String prefix,
    String userName,
    DateTime month,
  ) {
    final normalizedName = userName
        .trim()
        .toLowerCase()
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeUser = normalizedName.isEmpty ? 'kullanici' : normalizedName;
    final monthTag = DateFormat('yyyy_MM').format(month);
    return '${prefix}_${safeUser}_$monthTag.pdf';
  }

  static Future<pw.ImageProvider?> _tryLoadNetworkImage(String? url) async {
    if (url == null || url.trim().isEmpty) return null;
    try {
      return await networkImage(url.trim());
    } catch (e) {
      debugPrint('PDF profil görseli yüklenemedi: $e');
      return null;
    }
  }

  static Future<pw.Font> _loadLocalFont(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    return pw.Font.ttf(data);
  }

  /// Kişi bilgisi ve günlük sabah/akşam saatleriyle Aylık Fırçalama Raporu PDF'i üretir.
  static Future<Uint8List> generateMonthlyBrushingReportPdf({
    required String userName,
    required DateTime month,
    required List<BrushingRecord> records,
    String? avatarUrl,
    String? brushId,
    String? role,
    DateTime? brushStartDate,
    int? renewalPeriodDays,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
  }) async {
    final pdf = pw.Document();
    final font = await _loadLocalFont('assets/fonts/Poppins-Regular.ttf');
    final boldFont = await _loadLocalFont('assets/fonts/Poppins-Bold.ttf');
    final profileImage = await _tryLoadNetworkImage(avatarUrl);

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final monthTitle = DateFormat('MMMM yyyy', 'tr').format(month);
    final createdAtStr = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());
    final roleLabel = UserRoles.labelOf(role);

    // Gün bazında akıllı sabah ve akşam sınıflandırması (04:00 - 03:59 günü, min 3 saat aralık)
    final classifiedMonth = BrushingDayClassifier.classifyForMonth(
      records,
      month,
    );
    final Map<int, List<BrushingRecord>> morningByDay = {};
    final Map<int, List<BrushingRecord>> eveningByDay = {};
    for (final entry in classifiedMonth.entries) {
      if (entry.value.hasMorning) {
        morningByDay[entry.key] = entry.value.morning;
      }
      if (entry.value.hasEvening) {
        eveningByDay[entry.key] = entry.value.evening;
      }
    }

    int fullDays = 0;
    int morningDays = 0;
    int eveningDays = 0;
    int monthRecordCount = 0;

    for (int d = 1; d <= daysInMonth; d++) {
      final mList = morningByDay[d] ?? const [];
      final eList = eveningByDay[d] ?? const [];
      if (mList.isNotEmpty) morningDays++;
      if (eList.isNotEmpty) eveningDays++;
      if (mList.isNotEmpty && eList.isNotEmpty) fullDays++;
      monthRecordCount += mList.length + eList.length;
    }

    final totalPossibleSessions = daysInMonth * 2;
    final completedSessions = morningDays + eveningDays;
    final successRate = totalPossibleSessions > 0
        ? ((completedSessions / totalPossibleSessions) * 100).round()
        : 0;

    String formatSessionList(List<BrushingRecord> list) {
      if (list.isEmpty) return '-';
      return list
          .map((r) => DateFormat('HH:mm').format(r.createdAt.toLocal()))
          .join(', ');
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 32),
        theme: pw.ThemeData.withFont(base: font, bold: boldFont),
        footer: (pw.Context ctx) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 10),
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _borderColor, width: 0.6),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'FunBrush AI • Aylık Fırçalama Raporu',
                  style: pw.TextStyle(font: font, fontSize: 8.5, color: _textMuted),
                ),
                pw.Text(
                  'Sayfa ${ctx.pageNumber} / ${ctx.pagesCount}',
                  style: pw.TextStyle(font: boldFont, fontSize: 8.5, color: _textMuted),
                ),
              ],
            ),
          );
        },
        build: (pw.Context ctx) {
          return [
            // Üst Banner
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: pw.BoxDecoration(
                color: _primaryColor,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Aylık Fırçalama Raporu',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 18,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Sabah ve Akşam Saatli Günlük Takip Çıktısı',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 9.5,
                          color: PdfColor.fromHex('#DBEAFE'),
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        monthTitle,
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 13,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Oluşturma: $createdAtStr',
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 8.5,
                          color: PdfColor.fromHex('#DBEAFE'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // Kişi Bilgi Kartı
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: _primarySoft,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: PdfColor.fromHex('#BFDBFE'), width: 0.8),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (profileImage != null)
                    pw.Container(
                      width: 44,
                      height: 44,
                      margin: const pw.EdgeInsets.only(right: 12),
                      decoration: pw.BoxDecoration(
                        shape: pw.BoxShape.circle,
                        border: pw.Border.all(color: _primaryColor, width: 1.5),
                        image: pw.DecorationImage(
                          image: profileImage,
                          fit: pw.BoxFit.cover,
                        ),
                      ),
                    )
                  else
                    pw.Container(
                      width: 44,
                      height: 44,
                      margin: const pw.EdgeInsets.only(right: 12),
                      alignment: pw.Alignment.center,
                      decoration: pw.BoxDecoration(
                        shape: pw.BoxShape.circle,
                        color: _primaryColor,
                      ),
                      child: pw.Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 18,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          children: [
                            pw.Text(
                              userName,
                              style: pw.TextStyle(
                                font: boldFont,
                                fontSize: 14,
                                color: _textDark,
                              ),
                            ),
                            if (roleLabel.isNotEmpty) ...[
                              pw.SizedBox(width: 8),
                              pw.Container(
                                padding: const pw.EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: pw.BoxDecoration(
                                  color: PdfColors.white,
                                  borderRadius: pw.BorderRadius.circular(6),
                                  border: pw.Border.all(
                                    color: _primaryColor,
                                    width: 0.6,
                                  ),
                                ),
                                child: pw.Text(
                                  roleLabel,
                                  style: pw.TextStyle(
                                    font: boldFont,
                                    fontSize: 8.5,
                                    color: _primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        pw.SizedBox(height: 4),
                        pw.Wrap(
                          spacing: 14,
                          runSpacing: 2,
                          children: [
                            if (brushId != null && brushId.trim().isNotEmpty)
                              pw.Text(
                                'Fırça ID: $brushId',
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 9.5,
                                  color: _textMuted,
                                ),
                              ),
                            if (brushStartDate != null)
                              pw.Text(
                                'Fırça Başlangıç: ${DateFormat('dd.MM.yyyy').format(brushStartDate)}',
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 9.5,
                                  color: _textMuted,
                                ),
                              ),
                            if (renewalPeriodDays != null && renewalPeriodDays > 0)
                              pw.Text(
                                'Yenilenme Periyodu: $renewalPeriodDays gün',
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 9.5,
                                  color: _textMuted,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // Aylık Özet İstatistik Kutuları
            pw.Row(
              children: [
                _buildStatBox(
                  title: 'Toplam Fırçalama',
                  value: '$monthRecordCount',
                  subtitle: '$completedSessions / $totalPossibleSessions seans',
                  font: font,
                  boldFont: boldFont,
                ),
                pw.SizedBox(width: 8),
                _buildStatBox(
                  title: 'Tam Gün (Sabah+Akşam)',
                  value: '$fullDays / $daysInMonth',
                  subtitle: 'Hedef: Günde 2 kez',
                  font: font,
                  boldFont: boldFont,
                ),
                pw.SizedBox(width: 8),
                _buildStatBox(
                  title: 'Sabah / Akşam',
                  value: '$morningDays / $eveningDays',
                  subtitle: 'Gün sayısı',
                  font: font,
                  boldFont: boldFont,
                ),
                pw.SizedBox(width: 8),
                _buildStatBox(
                  title: 'Başarı Oranı',
                  value: '%$successRate',
                  subtitle: '$completedSessions / $totalPossibleSessions seans',
                  font: font,
                  boldFont: boldFont,
                ),
              ],
            ),
            pw.SizedBox(height: 14),

            // Günlük Tablo Başlığı
            pw.Text(
              'Günlük Sabah & Akşam Fırçalama Detayları',
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 11.5,
                color: _textDark,
              ),
            ),
            pw.SizedBox(height: 6),

            // Günlük Tablo
            pw.Table(
              border: pw.TableBorder.all(color: _borderColor, width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(1.5),
                1: pw.FlexColumnWidth(2.1),
                2: pw.FlexColumnWidth(2.1),
                3: pw.FlexColumnWidth(1.1),
              },
              defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
              children: [
                pw.TableRow(
                  repeat: true,
                  decoration: pw.BoxDecoration(color: _primaryColor),
                  children: [
                    _tableHeaderCell('Tarih / Gün', boldFont),
                    _tableHeaderCell('Sabah Zamanı', boldFont),
                    _tableHeaderCell('Akşam Zamanı', boldFont),
                    _tableHeaderCell('Durum', boldFont, center: true),
                  ],
                ),
                ...List.generate(daysInMonth, (index) {
                  final day = index + 1;
                  final date = DateTime(month.year, month.month, day);
                  final dateLabel = DateFormat('dd MMM E', 'tr').format(date);
                  final mList = morningByDay[day] ?? const [];
                  final eList = eveningByDay[day] ?? const [];
                  final hasMorning = mList.isNotEmpty;
                  final hasEvening = eList.isNotEmpty;

                  String statusText;
                  PdfColor statusBg;
                  PdfColor statusFg;
                  if (hasMorning && hasEvening) {
                    statusText = 'Tam';
                    statusBg = _greenSoft;
                    statusFg = _greenColor;
                  } else if (hasMorning || hasEvening) {
                    statusText = 'Tek Sefer';
                    statusBg = _amberSoft;
                    statusFg = _amberColor;
                  } else {
                    statusText = 'Yok';
                    statusBg = _graySoft;
                    statusFg = _textMuted;
                  }

                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: index.isOdd ? _rowAltColor : PdfColors.white,
                    ),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4.5,
                        ),
                        child: pw.Text(
                          dateLabel,
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 8.5,
                            color: _textDark,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4.5,
                        ),
                        child: pw.Text(
                          formatSessionList(mList),
                          style: pw.TextStyle(
                            font: hasMorning ? boldFont : font,
                            fontSize: 8.5,
                            color: hasMorning ? _textDark : _textMuted,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4.5,
                        ),
                        child: pw.Text(
                          formatSessionList(eList),
                          style: pw.TextStyle(
                            font: hasEvening ? boldFont : font,
                            fontSize: 8.5,
                            color: hasEvening ? _textDark : _textMuted,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 3.5,
                        ),
                        child: pw.Center(
                          child: pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: pw.BoxDecoration(
                              color: statusBg,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              statusText,
                              style: pw.TextStyle(
                                font: boldFont,
                                fontSize: 7.5,
                                color: statusFg,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              'Not: Fırçalama günü 04:00 - 03:59 aralığını kapsar; 00:00 - 03:59 kayıtları önceki günün akşam oturumu sayılır. Aynı gün içinde en az 3 saat arayla yapılan iki fırçalama Sabah ve Akşam olarak sınıflandırılır.',
              style: pw.TextStyle(font: font, fontSize: 8, color: _textMuted),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  /// Başarı Panosu PDF'i üretir.
  static Future<Uint8List> generateAchievementBoardPdf({
    required String userName,
    required DateTime month,
    required List<AchievementPeriodData> periods,
    String? avatarUrl,
    String? brushId,
    String? role,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
  }) async {
    final pdf = pw.Document();
    final font = await _loadLocalFont('assets/fonts/Poppins-Regular.ttf');
    final boldFont = await _loadLocalFont('assets/fonts/Poppins-Bold.ttf');
    final profileImage = await _tryLoadNetworkImage(avatarUrl);
    final roleLabel = UserRoles.labelOf(role);
    final monthTitle = DateFormat('MMMM yyyy', 'tr').format(month);
    final createdAtStr = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());

    int fullStars = 0;
    int morningOnlyStars = 0;
    int eveningOnlyStars = 0;
    for (final p in periods) {
      for (final s in p.dailyStatus) {
        if (s == AchievementStarStatus.full) fullStars++;
        if (s == AchievementStarStatus.morningOnly) morningOnlyStars++;
        if (s == AchievementStarStatus.eveningOnly) eveningOnlyStars++;
      }
    }

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Üst Başlık
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: pw.BoxDecoration(
                  color: _primaryColor,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Başarı Panosu',
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 20,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'FunBrush AI • Haftalık Yıldız Takibi',
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 9.5,
                            color: PdfColor.fromHex('#DBEAFE'),
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          monthTitle,
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 14,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          createdAtStr,
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 8.5,
                            color: PdfColor.fromHex('#DBEAFE'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 16),

              // Kişi Bilgisi
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _primarySoft,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(
                    color: PdfColor.fromHex('#BFDBFE'),
                    width: 0.8,
                  ),
                ),
                child: pw.Row(
                  children: [
                    if (profileImage != null)
                      pw.Container(
                        width: 46,
                        height: 46,
                        margin: const pw.EdgeInsets.only(right: 12),
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(color: _primaryColor, width: 1.5),
                          image: pw.DecorationImage(
                            image: profileImage,
                            fit: pw.BoxFit.cover,
                          ),
                        ),
                      )
                    else
                      pw.Container(
                        width: 46,
                        height: 46,
                        margin: const pw.EdgeInsets.only(right: 12),
                        alignment: pw.Alignment.center,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          color: _primaryColor,
                        ),
                        child: pw.Text(
                          userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 18,
                            color: PdfColors.white,
                          ),
                        ),
                      ),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Row(
                            children: [
                              pw.Text(
                                userName,
                                style: pw.TextStyle(
                                  font: boldFont,
                                  fontSize: 15,
                                  color: _textDark,
                                ),
                              ),
                              if (roleLabel.isNotEmpty) ...[
                                pw.SizedBox(width: 8),
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: pw.BoxDecoration(
                                    color: PdfColors.white,
                                    borderRadius: pw.BorderRadius.circular(6),
                                    border: pw.Border.all(
                                      color: _primaryColor,
                                      width: 0.6,
                                    ),
                                  ),
                                  child: pw.Text(
                                    roleLabel,
                                    style: pw.TextStyle(
                                      font: boldFont,
                                      fontSize: 8.5,
                                      color: _primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            [
                              if (brushId != null && brushId.trim().isNotEmpty)
                                'Fırça ID: $brushId',
                              'Tam: $fullStars',
                              'Sadece Sabah: $morningOnlyStars',
                              'Sadece Akşam: $eveningOnlyStars',
                            ].join('  •  '),
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 9.5,
                              color: _textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),

              // Haftalık Yıldız Tablosu
              pw.Table(
                border: pw.TableBorder.all(color: _borderColor, width: 0.7),
                columnWidths: const {
                  0: pw.FlexColumnWidth(1.5),
                  1: pw.FlexColumnWidth(2.5),
                },
                defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: _primaryColor),
                    children: [
                      _tableHeaderCell('Dönem', boldFont),
                      _tableHeaderCell('Yıldızlar', boldFont, center: true),
                    ],
                  ),
                  ...periods.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final period = entry.value;
                    return pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color: idx.isOdd ? _rowAltColor : PdfColors.white,
                      ),
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(10),
                          child: pw.Text(
                            '${period.startDay}-${period.endDay} ${DateFormat('MMMM', 'tr').format(month)}',
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 10.5,
                              color: _textDark,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(10),
                          child: pw.Center(
                            child: pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.center,
                              children: period.dailyStatus
                                  .map((status) => _PdfStar(status: status))
                                  .toList(),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: 18),

              // Yıldız Açıklamaları
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: _rowAltColor,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: _borderColor, width: 0.5),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Yıldız Açıklamaları',
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 9.5,
                        color: _textDark,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      children: [
                        _PdfStar(status: AchievementStarStatus.full, size: 13),
                        pw.SizedBox(width: 4),
                        pw.Text(
                          'Tam Sarı Yıldız: Hem sabah hem akşam fırçalama yapıldı.',
                          style: pw.TextStyle(font: font, fontSize: 9, color: _textMuted),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                    pw.Row(
                      children: [
                        _PdfStar(status: AchievementStarStatus.morningOnly, size: 13),
                        pw.SizedBox(width: 4),
                        pw.Text(
                          'Sol Yarım Sarı Yıldız: Sadece sabah fırçalama yapıldı.',
                          style: pw.TextStyle(font: font, fontSize: 9, color: _textMuted),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                    pw.Row(
                      children: [
                        _PdfStar(status: AchievementStarStatus.eveningOnly, size: 13),
                        pw.SizedBox(width: 4),
                        pw.Text(
                          'Sağ Yarım Sarı Yıldız: Sadece akşam fırçalama yapıldı.',
                          style: pw.TextStyle(font: font, fontSize: 9, color: _textMuted),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 3),
                    pw.Row(
                      children: [
                        _PdfStar(status: AchievementStarStatus.none, size: 13),
                        pw.SizedBox(width: 4),
                        pw.Text(
                          'Boş Yıldız: Hiç fırçalama yapılmadı.',
                          style: pw.TextStyle(font: font, fontSize: 9, color: _textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Aylık fırçalama verisinin metin tabanlı paylaşım özetini üretir.
  static String buildMonthlyPlainTextSummary({
    required String userName,
    required DateTime month,
    required List<BrushingRecord> records,
    String? brushId,
    String? role,
  }) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final monthTitle = DateFormat('MMMM yyyy', 'tr').format(month);
    final roleLabel = UserRoles.labelOf(role);

    final classifiedMonth = BrushingDayClassifier.classifyForMonth(
      records,
      month,
    );
    final Map<int, List<BrushingRecord>> morningByDay = {};
    final Map<int, List<BrushingRecord>> eveningByDay = {};
    for (final entry in classifiedMonth.entries) {
      if (entry.value.hasMorning) {
        morningByDay[entry.key] = entry.value.morning;
      }
      if (entry.value.hasEvening) {
        eveningByDay[entry.key] = entry.value.evening;
      }
    }

    int fullDays = 0;
    int morningDays = 0;
    int eveningDays = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final m = (morningByDay[d] ?? const []).isNotEmpty;
      final e = (eveningByDay[d] ?? const []).isNotEmpty;
      if (m) morningDays++;
      if (e) eveningDays++;
      if (m && e) fullDays++;
    }

    final buffer = StringBuffer();
    buffer.writeln('🦷 FunBrush AI - Aylık Fırçalama Raporu ($monthTitle)');
    buffer.writeln(
      '👤 Kişi: $userName${roleLabel.isNotEmpty ? ' ($roleLabel)' : ''}',
    );
    if (brushId != null && brushId.trim().isNotEmpty) {
      buffer.writeln('🪥 Fırça ID: $brushId');
    }
    buffer.writeln(
      '📊 Özet: $fullDays/$daysInMonth tam gün | Sabah: $morningDays | Akşam: $eveningDays',
    );
    buffer.writeln('');
    buffer.writeln('Günlük Saatler:');

    bool hasAnyRecord = false;
    for (int d = 1; d <= daysInMonth; d++) {
      final mList = morningByDay[d] ?? const [];
      final eList = eveningByDay[d] ?? const [];
      if (mList.isEmpty && eList.isEmpty) continue;
      hasAnyRecord = true;
      final dateStr = DateFormat('dd.MM (E)', 'tr')
          .format(DateTime(month.year, month.month, d));
      final mStr = mList.isEmpty
          ? '-'
          : mList
              .map((r) => DateFormat('HH:mm').format(r.createdAt.toLocal()))
              .join(', ');
      final eStr = eList.isEmpty
          ? '-'
          : eList
              .map((r) => DateFormat('HH:mm').format(r.createdAt.toLocal()))
              .join(', ');
      buffer.writeln('• $dateStr  Sabah: $mStr | Akşam: $eStr');
    }

    if (!hasAnyRecord) {
      buffer.writeln('Bu ay için fırçalama kaydı bulunamadı.');
    }

    return buffer.toString().trim();
  }

  static pw.Widget _buildStatBox({
    required String title,
    required String value,
    required String subtitle,
    required pw.Font font,
    required pw.Font boldFont,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: _borderColor, width: 0.7),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(font: font, fontSize: 7.5, color: _textMuted),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 13,
                color: _primaryColor,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              subtitle,
              style: pw.TextStyle(font: font, fontSize: 7.5, color: _textMuted),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _tableHeaderCell(
    String text,
    pw.Font boldFont, {
    bool center = false,
  }) {
    final child = pw.Text(
      text,
      style: pw.TextStyle(
        font: boldFont,
        fontSize: 8.5,
        color: PdfColors.white,
      ),
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: center ? pw.Center(child: child) : child,
    );
  }
}

class _PdfStar extends pw.StatelessWidget {
  final AchievementStarStatus status;
  final double size;

  _PdfStar({required this.status, this.size = 18});

  @override
  pw.Widget build(pw.Context context) {
    const fullStarPath =
        'M 12 0 L 14.5 9 L 24 9 L 16 14 L 19 23 L 12 17 L 5 23 L 8 14 L 0 9 L 9.5 9 Z';
    const leftHalfStarPath =
        'M 12 0 L 9.5 9 L 0 9 L 8 14 L 5 23 L 12 17 Z';
    const rightHalfStarPath =
        'M 12 0 L 14.5 9 L 24 9 L 16 14 L 19 23 L 12 17 Z';

    final String svgContent;
    switch (status) {
      case AchievementStarStatus.full:
        final amber = PdfColors.amber.toHex();
        svgContent =
            '<svg viewBox="0 0 24 24"><path d="$fullStarPath" fill="$amber" stroke="$amber" stroke-width="1.2"/></svg>';
        break;
      case AchievementStarStatus.morningOnly:
        final amber = PdfColors.amber.toHex();
        final white = PdfColors.white.toHex();
        svgContent =
            '<svg viewBox="0 0 24 24">'
            '<path d="$fullStarPath" fill="$white" stroke="$amber" stroke-width="1.2"/>'
            '<path d="$leftHalfStarPath" fill="$amber"/>'
            '</svg>';
        break;
      case AchievementStarStatus.eveningOnly:
        final amber = PdfColors.amber.toHex();
        final white = PdfColors.white.toHex();
        svgContent =
            '<svg viewBox="0 0 24 24">'
            '<path d="$fullStarPath" fill="$white" stroke="$amber" stroke-width="1.2"/>'
            '<path d="$rightHalfStarPath" fill="$amber"/>'
            '</svg>';
        break;
      case AchievementStarStatus.none:
        final white = PdfColors.white.toHex();
        final gray = PdfColors.grey600.toHex();
        svgContent =
            '<svg viewBox="0 0 24 24"><path d="$fullStarPath" fill="$white" stroke="$gray" stroke-width="1.2"/></svg>';
        break;
    }

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 2.5),
      child: pw.SvgImage(
        svg: svgContent,
        width: size,
        height: size,
      ),
    );
  }
}

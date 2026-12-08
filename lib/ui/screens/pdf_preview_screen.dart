import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_colors.dart';
import '../widgets/app_banner.dart';

class PdfPreviewScreen extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String fileName;
  final Future<Uint8List> Function(PdfPageFormat format) buildPdf;
  final String? plainTextSummary;

  const PdfPreviewScreen({
    super.key,
    required this.title,
    this.subtitle,
    required this.fileName,
    required this.buildPdf,
    this.plainTextSummary,
  });

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  final TransformationController _transformationController =
      TransformationController();
  static const double _minScale = 1.0;
  static const double _maxScale = 4.0;

  Uint8List? _cachedPdfBytes;
  bool _isActionBusy = false;
  double _currentScale = 1.0;

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  void _setZoomScale(double targetScale) {
    final clamped = targetScale.clamp(_minScale, _maxScale);
    _transformationController.value =
        Matrix4.diagonal3Values(clamped, clamped, 1.0);
    setState(() => _currentScale = clamped);
  }

  void _zoomIn() => _setZoomScale(_currentScale + 0.5);

  void _zoomOut() => _setZoomScale(_currentScale - 0.5);

  void _resetZoom() => _setZoomScale(1.0);

  void _toggleDoubleTapZoom() {
    if (_currentScale > 1.2) {
      _resetZoom();
    } else {
      _setZoomScale(2.0);
    }
  }

  Future<Uint8List> _loadPdf(PdfPageFormat format) async {
    final bytes = await widget.buildPdf(format);
    _cachedPdfBytes = bytes;
    return bytes;
  }

  Future<Uint8List> _ensurePdfBytes() async {
    if (_cachedPdfBytes != null) return _cachedPdfBytes!;
    return _loadPdf(PdfPageFormat.a4);
  }

  Future<void> _sharePdf() async {
    if (_isActionBusy) return;
    setState(() => _isActionBusy = true);
    try {
      final bytes = await _ensurePdfBytes();
      try {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/${widget.fileName}');
        await file.writeAsBytes(bytes, flush: true);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'application/pdf')],
            subject: widget.title,
            text: widget.subtitle != null
                ? '${widget.title} - ${widget.subtitle}'
                : widget.title,
          ),
        );
      } catch (_) {
        await Printing.sharePdf(bytes: bytes, filename: widget.fileName);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF paylaşılırken hata oluştu: $e'),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  Future<void> _printPdf() async {
    if (_isActionBusy) return;
    setState(() => _isActionBusy = true);
    try {
      final bytes = await _ensurePdfBytes();
      await Printing.layoutPdf(
        name: widget.fileName,
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Yazdırma başlatılamadı: $e'),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  Future<void> _sharePlainText() async {
    final summary = widget.plainTextSummary;
    if (summary == null || summary.trim().isEmpty || _isActionBusy) return;
    setState(() => _isActionBusy = true);
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: summary,
          subject: widget.title,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Metin paylaşılırken hata oluştu: $e'),
            backgroundColor: AppColors.redMissed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasTextSummary =
        widget.plainTextSummary != null && widget.plainTextSummary!.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            AppBanner(
              title: widget.title,
              subtitle: widget.subtitle,
              showBackButton: true,
            ),
            Expanded(
              child: Stack(
                children: [
                  GestureDetector(
                    onDoubleTap: _toggleDoubleTapZoom,
                    child: InteractiveViewer(
                      transformationController: _transformationController,
                      minScale: _minScale,
                      maxScale: _maxScale,
                      panEnabled: true,
                      scaleEnabled: true,
                      onInteractionEnd: (_) {
                        final scale = _transformationController.value
                            .getMaxScaleOnAxis()
                            .clamp(_minScale, _maxScale);
                        if ((scale - _currentScale).abs() > 0.01 && mounted) {
                          setState(() => _currentScale = scale);
                        }
                      },
                      child: PdfPreview(
                        build: _loadPdf,
                        initialPageFormat: PdfPageFormat.a4,
                        pdfFileName: widget.fileName,
                        useActions: false,
                        canChangeOrientation: false,
                        canChangePageFormat: false,
                        canDebug: false,
                        scrollViewDecoration: BoxDecoration(
                          color: isDark
                              ? AppColors.backgroundDark
                              : const Color(0xFFE2E8F0),
                        ),
                        loadingWidget: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 12),
                              Text('Önizleme hazırlanıyor...'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Material(
                      color: (isDark ? AppColors.cardDark : Colors.white)
                          .withValues(alpha: 0.94),
                      elevation: 4,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark
                                ? AppColors.borderDark.withValues(alpha: 0.6)
                                : AppColors.borderLight,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed:
                                  _currentScale > _minScale ? _zoomOut : null,
                              icon: const Icon(Icons.zoom_out_rounded, size: 20),
                              tooltip: 'Uzaklaştır',
                              visualDensity: VisualDensity.compact,
                            ),
                            InkWell(
                              onTap: _currentScale > _minScale
                                  ? _resetZoom
                                  : null,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                child: Text(
                                  '%${(_currentScale * 100).round()}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? AppColors.textDark
                                        : AppColors.textLight,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed:
                                  _currentScale < _maxScale ? _zoomIn : null,
                              icon: const Icon(Icons.zoom_in_rounded, size: 20),
                              tooltip: 'Yakınlaştır',
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? AppColors.borderDark.withValues(alpha: 0.5)
                        : AppColors.borderLight,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton.icon(
                          onPressed: _isActionBusy ? null : _sharePdf,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          icon: _isActionBusy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.share_rounded, size: 19),
                          label: const Text(
                            'PDF Paylaş',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: _isActionBusy ? null : _printPdf,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isDark
                                ? AppColors.primaryLight
                                : AppColors.primary,
                            side: BorderSide(
                              color: isDark
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                              width: 1.5,
                            ),
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.print_rounded, size: 19),
                          label: const Text(
                            'Yazdır',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hasTextSummary) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: _isActionBusy ? null : _sharePlainText,
                        style: TextButton.styleFrom(
                          foregroundColor: isDark
                              ? AppColors.secondaryTextDark
                              : AppColors.secondaryTextLight,
                          minimumSize: const Size(0, 38),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.text_snippet_outlined, size: 18),
                        label: const Text(
                          'Saatli Metin Özeti Olarak Paylaş',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

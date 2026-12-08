import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

/// `RepaintBoundary` üzerinden yüksek çözünürlüklü PNG dosyası dışa aktarır.
class ExportAvatarImageUseCase {
  Future<File> call(
    GlobalKey repaintBoundaryKey, {
    double pixelRatio = 3.0,
    String filePrefix = 'custom_avatar',
  }) async {
    final boundary = repaintBoundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) {
      throw StateError('Avatar önizleme alanı bulunamadı.');
    }

    final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw StateError('Avatar görüntüsü PNG formatına dönüştürülemedi.');
    }

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/${filePrefix}_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    return file;
  }
}

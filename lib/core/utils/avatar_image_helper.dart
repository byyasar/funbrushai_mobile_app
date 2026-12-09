import 'dart:io';
import 'package:flutter/material.dart';

/// Uzak URL (http/https) veya yerel dosya yolunu uygun `ImageProvider`'a çevirir.
ImageProvider? resolveAvatarImage(String? pathOrUrl) {
  if (pathOrUrl == null) return null;
  final trimmed = pathOrUrl.trim();
  if (trimmed.isEmpty) return null;

  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return NetworkImage(trimmed);
  }

  final filePath = trimmed.startsWith('file://')
      ? trimmed.substring('file://'.length)
      : trimmed;
  final file = File(filePath);
  if (file.existsSync()) {
    return FileImage(file);
  }
  return null;
}

/// Verilen avatar kaynağının yerel bir dosya yolu olup olmadığını kontrol eder.
bool isLocalAvatarPath(String? pathOrUrl) {
  if (pathOrUrl == null || pathOrUrl.trim().isEmpty) return false;
  final trimmed = pathOrUrl.trim();
  return !trimmed.startsWith('http://') && !trimmed.startsWith('https://');
}

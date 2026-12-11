import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'sync_service.dart';

enum AppPermissionKind {
  internet,
  camera,
  photos,
  calendar,
}

class AppPermissionsSnapshot {
  final bool hasInternet;
  final PermissionStatus camera;
  final PermissionStatus photos;
  final PermissionStatus calendar;

  const AppPermissionsSnapshot({
    this.hasInternet = false,
    this.camera = PermissionStatus.denied,
    this.photos = PermissionStatus.denied,
    this.calendar = PermissionStatus.denied,
  });

  bool isGranted(AppPermissionKind kind) {
    switch (kind) {
      case AppPermissionKind.internet:
        return true; // Manifest/sistem düzeyi izin; çalışma zamanı izni gerektirmez
      case AppPermissionKind.camera:
        return camera.isGranted || camera.isLimited;
      case AppPermissionKind.photos:
        return photos.isGranted || photos.isLimited;
      case AppPermissionKind.calendar:
        return calendar.isGranted || calendar.isLimited;
    }
  }

  bool isPermanentlyDenied(AppPermissionKind kind) {
    switch (kind) {
      case AppPermissionKind.internet:
        return false;
      case AppPermissionKind.camera:
        return camera.isPermanentlyDenied;
      case AppPermissionKind.photos:
        return photos.isPermanentlyDenied;
      case AppPermissionKind.calendar:
        return calendar.isPermanentlyDenied;
    }
  }

  bool get allRuntimeGranted =>
      isGranted(AppPermissionKind.camera) &&
      isGranted(AppPermissionKind.photos) &&
      isGranted(AppPermissionKind.calendar);
}

/// İlk açılış karşılama ekranı için İnternet, Kamera, Fotoğraflar ve Takvim
/// izinlerinin kontrolünü ve talebini tek merkezde yönetir.
class AppPermissionService {
  static Future<PermissionStatus> _checkPhotosStatus() async {
    try {
      final status = await Permission.photos.status;
      if (status.isGranted || status.isLimited) return status;
      if (Platform.isAndroid) {
        final storageStatus = await Permission.storage.status;
        if (storageStatus.isGranted) return storageStatus;
      }
      return status;
    } catch (e) {
      debugPrint('Photos permission status error: $e');
      return PermissionStatus.denied;
    }
  }

  static Future<PermissionStatus> _requestPhotosPermission() async {
    try {
      final status = await Permission.photos.request();
      if (status.isGranted || status.isLimited) return status;
      if (Platform.isAndroid) {
        final storageStatus = await Permission.storage.request();
        if (storageStatus.isGranted) return storageStatus;
      }
      return status;
    } catch (e) {
      debugPrint('Photos permission request error: $e');
      return PermissionStatus.denied;
    }
  }

  static Future<AppPermissionsSnapshot> checkAll() async {
    bool hasNet = false;
    PermissionStatus cam = PermissionStatus.denied;
    PermissionStatus pho = PermissionStatus.denied;
    PermissionStatus cal = PermissionStatus.denied;

    try {
      hasNet = await SyncService().hasInternetConnection();
    } catch (_) {}
    try {
      cam = await Permission.camera.status;
    } catch (_) {}
    pho = await _checkPhotosStatus();
    try {
      cal = await Permission.calendarFullAccess.status;
    } catch (_) {}

    return AppPermissionsSnapshot(
      hasInternet: hasNet,
      camera: cam,
      photos: pho,
      calendar: cal,
    );
  }

  static Future<PermissionStatus> request(AppPermissionKind kind) async {
    switch (kind) {
      case AppPermissionKind.internet:
        return PermissionStatus.granted;
      case AppPermissionKind.camera:
        try {
          return await Permission.camera.request();
        } catch (e) {
          debugPrint('Camera permission request error: $e');
          return PermissionStatus.denied;
        }
      case AppPermissionKind.photos:
        return _requestPhotosPermission();
      case AppPermissionKind.calendar:
        try {
          return await Permission.calendarFullAccess.request();
        } catch (e) {
          debugPrint('Calendar permission request error: $e');
          return PermissionStatus.denied;
        }
    }
  }

  /// Kamera, Fotoğraflar ve Takvim izinlerini sırayla ister ve güncel durumu döndürür.
  static Future<AppPermissionsSnapshot> requestAllRuntimePermissions() async {
    await request(AppPermissionKind.camera);
    await request(AppPermissionKind.photos);
    await request(AppPermissionKind.calendar);
    return checkAll();
  }

  static Future<bool> openSystemSettings() => openAppSettings();
}

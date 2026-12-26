import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/device_qr_config.dart';
import '../../core/services/app_permission_service.dart';
import '../../core/services/device_qr_config_codec.dart';

class DeviceQrScannerScreen extends StatefulWidget {
  const DeviceQrScannerScreen({super.key});

  static Future<DeviceQrConfig?> open(BuildContext context) {
    return Navigator.of(context).push<DeviceQrConfig?>(
      MaterialPageRoute<DeviceQrConfig?>(
        builder: (_) => const DeviceQrScannerScreen(),
      ),
    );
  }

  @override
  State<DeviceQrScannerScreen> createState() => _DeviceQrScannerScreenState();
}

class _DeviceQrScannerScreenState extends State<DeviceQrScannerScreen>
    with WidgetsBindingObserver {
  MobileScannerController? _controller;
  PermissionStatus? _cameraStatus;
  bool _isCheckingPermission = true;
  bool _isRequestingPermission = false;
  bool _isHandlingScan = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkCameraPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkCameraPermission();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  bool _isPermissionGranted(PermissionStatus? status) {
    return status != null && (status.isGranted || status.isLimited);
  }

  Future<void> _checkCameraPermission() async {
    try {
      final status = await Permission.camera.status;
      if (!mounted) return;
      _applyPermissionStatus(status);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cameraStatus = PermissionStatus.denied;
        _isCheckingPermission = false;
      });
    }
  }

  void _applyPermissionStatus(PermissionStatus status) {
    if (_isPermissionGranted(status)) {
      _ensureController();
    } else {
      final existing = _controller;
      _controller = null;
      existing?.dispose();
    }

    setState(() {
      _cameraStatus = status;
      _isCheckingPermission = false;
    });
  }

  void _ensureController() {
    _controller ??= MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  Future<void> _requestCameraPermission() async {
    if (_isRequestingPermission) return;
    setState(() => _isRequestingPermission = true);
    try {
      final status = await Permission.camera.request();
      if (!mounted) return;
      _applyPermissionStatus(status);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cameraStatus = PermissionStatus.denied;
        _isCheckingPermission = false;
      });
    } finally {
      if (mounted) {
        setState(() => _isRequestingPermission = false);
      }
    }
  }

  Future<void> _handleBarcodeCapture(BarcodeCapture capture) async {
    if (_isHandlingScan || !mounted) return;

    String? rawValue;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        rawValue = value;
        break;
      }
    }
    if (rawValue == null) return;

    _isHandlingScan = true;
    final result = DeviceQrConfigCodec.decode(rawValue);

    if (result.isSuccess && result.config != null) {
      try {
        await _controller?.stop();
      } catch (_) {}
      if (mounted) {
        Navigator.of(context).pop(result.config);
      }
      return;
    }

    if (mounted) {
      final errorKey = _mapDecodeErrorKey(result.error);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(errorKey.tr()),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.redMissed,
            duration: const Duration(milliseconds: 1700),
          ),
        );
    }

    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (mounted) {
      _isHandlingScan = false;
    }
  }

  String _mapDecodeErrorKey(DeviceQrDecodeError? error) {
    switch (error) {
      case DeviceQrDecodeError.notBrushAiQr:
        return 'device.qr_err_not_brushai';
      case DeviceQrDecodeError.unsupportedVersion:
        return 'device.qr_err_unsupported_version';
      case DeviceQrDecodeError.forbiddenSecretKey:
        return 'device.qr_err_forbidden_secret';
      case DeviceQrDecodeError.insecureUrl:
        return 'device.qr_err_insecure_url';
      case DeviceQrDecodeError.blockedHost:
        return 'device.qr_err_blocked_host';
      case DeviceQrDecodeError.invalidCredentials:
        return 'device.qr_err_invalid_credentials';
      case DeviceQrDecodeError.payloadTooLarge:
      case DeviceQrDecodeError.invalidFormat:
      case DeviceQrDecodeError.invalidDeviceId:
      case DeviceQrDecodeError.invalidStorageMode:
      case DeviceQrDecodeError.invalidServerUrl:
      case DeviceQrDecodeError.invalidApiKey:
      case null:
        return 'device.qr_err_invalid_data';
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller?.toggleTorch();
    } catch (_) {}
  }

  Future<void> _switchCamera() async {
    try {
      await _controller?.switchCamera();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = _cameraStatus;
    final hasCameraAccess = _isPermissionGranted(status) && _controller != null;

    if (hasCameraAccess) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _controller,
              onDetect: _handleBarcodeCapture,
              errorBuilder: (context, error) => _buildCameraUnavailableView(
                context,
                isDark: isDark,
              ),
            ),
            IgnorePointer(
              child: CustomPaint(
                painter: _ScannerOverlayPainter(
                  borderColor: AppColors.primaryLight,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildScannerTopBar(context),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 48),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'device.qr_scan_hint'.tr(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor:
            isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: isDark ? AppColors.textDark : AppColors.textLight,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'device.qr_scan_title'.tr(),
          style: TextStyle(
            color: isDark ? AppColors.textDark : AppColors.textLight,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: _isCheckingPermission
            ? const Center(child: CircularProgressIndicator())
            : _buildPermissionBody(context, status, isDark: isDark),
      ),
    );
  }

  Widget _buildScannerTopBar(BuildContext context) {
    final controller = _controller!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          _ScannerCircleButton(
            icon: Icons.arrow_back_rounded,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'device.qr_scan_title'.tr(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                shadows: [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: controller,
            builder: (context, state, _) {
              final isTorchOn = state.torchState == TorchState.on;
              return _ScannerCircleButton(
                icon: isTorchOn
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
                active: isTorchOn,
                onPressed: _toggleTorch,
              );
            },
          ),
          const SizedBox(width: 8),
          _ScannerCircleButton(
            icon: Icons.cameraswitch_rounded,
            onPressed: _switchCamera,
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionBody(
    BuildContext context,
    PermissionStatus? status, {
    required bool isDark,
  }) {
    final isPermanentlyDenied =
        status != null && (status.isPermanentlyDenied || status.isRestricted);

    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 34,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'device.qr_camera_permission_title'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isPermanentlyDenied
                    ? 'device.qr_camera_permission_denied_permanently'.tr()
                    : 'device.qr_camera_permission_desc'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              if (isPermanentlyDenied) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => AppPermissionService.openSystemSettings(),
                    icon: const Icon(Icons.settings_rounded),
                    label: Text('device.qr_open_settings'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: secondaryTextColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('common.cancel'.tr()),
                  ),
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        _isRequestingPermission ? null : _requestCameraPermission,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isRequestingPermission
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'device.qr_grant_permission'.tr(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraUnavailableView(
    BuildContext context, {
    required bool isDark,
  }) {
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.videocam_off_rounded,
              size: 48,
              color: secondaryTextColor,
            ),
            const SizedBox(height: 16),
            Text(
              'device.qr_camera_unavailable'.tr(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('common.cancel'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool active;

  const _ScannerCircleButton({
    required this.icon,
    required this.onPressed,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? AppColors.primary.withValues(alpha: 0.85)
          : Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  final Color borderColor;

  const _ScannerOverlayPainter({required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final frameSize = (size.shortestSide * 0.68).clamp(200.0, 300.0);
    final frameRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: frameSize,
      height: frameSize,
    );
    final rrect = RRect.fromRectAndRadius(frameRect, const Radius.circular(20));

    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, borderPaint);

    final cornerPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;
    const radius = 20.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.left, frameRect.top + cornerLen)
        ..lineTo(frameRect.left, frameRect.top + radius)
        ..quadraticBezierTo(
          frameRect.left,
          frameRect.top,
          frameRect.left + radius,
          frameRect.top,
        )
        ..lineTo(frameRect.left + cornerLen, frameRect.top),
      cornerPaint,
    );

    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.right - cornerLen, frameRect.top)
        ..lineTo(frameRect.right - radius, frameRect.top)
        ..quadraticBezierTo(
          frameRect.right,
          frameRect.top,
          frameRect.right,
          frameRect.top + radius,
        )
        ..lineTo(frameRect.right, frameRect.top + cornerLen),
      cornerPaint,
    );

    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.left, frameRect.bottom - cornerLen)
        ..lineTo(frameRect.left, frameRect.bottom - radius)
        ..quadraticBezierTo(
          frameRect.left,
          frameRect.bottom,
          frameRect.left + radius,
          frameRect.bottom,
        )
        ..lineTo(frameRect.left + cornerLen, frameRect.bottom),
      cornerPaint,
    );

    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.right - cornerLen, frameRect.bottom)
        ..lineTo(frameRect.right - radius, frameRect.bottom)
        ..quadraticBezierTo(
          frameRect.right,
          frameRect.bottom,
          frameRect.right,
          frameRect.bottom - radius,
        )
        ..lineTo(frameRect.right, frameRect.bottom - cornerLen),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.borderColor != borderColor;
  }
}

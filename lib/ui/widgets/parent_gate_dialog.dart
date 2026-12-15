import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';

/// Çocukların cihaz/veritabanı yönetim ekranına yetkisiz erişimini önleyen
/// basit ebeveyn doğrulama (Parent Gate) diyaloğu.
class ParentGateDialog extends StatefulWidget {
  const ParentGateDialog({super.key});

  /// Ayarlar ekranı için çocuk kilidi (Ebeveyn Doğrulaması) durumu.
  static const bool isEnabled = false;

  static Future<bool> verify(BuildContext context) async {
    if (!isEnabled) return true;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ParentGateDialog(),
    );
    return result == true;
  }

  @override
  State<ParentGateDialog> createState() => _ParentGateDialogState();
}

class _ParentGateDialogState extends State<ParentGateDialog> {
  final TextEditingController _answerController = TextEditingController();
  late final int _a;
  late final int _b;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _a = 4 + rng.nextInt(6); // 4..9
    _b = 4 + rng.nextInt(6); // 4..9
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_answerController.text.trim());
    if (parsed == _a * _b) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = 'Yanlış cevap, lütfen tekrar deneyin.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Row(
        children: [
          Icon(Icons.shield_rounded, color: AppColors.primary, size: 22),
          SizedBox(width: 8),
          Text('Ebeveyn Doğrulaması', style: TextStyle(fontSize: 17)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Cihaz ve veritabanı ayarlarına erişmek için aşağıdaki işlemi çözün:',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              '$_a × $_b = ?',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _answerController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofocus: true,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: 'Sonuç',
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Doğrula'),
        ),
      ],
    );
  }
}

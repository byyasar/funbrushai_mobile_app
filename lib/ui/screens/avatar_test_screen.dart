import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../data/models/toothbrush.dart';
import '../../data/services/supabase_service.dart';

class AvatarTestScreen extends StatefulWidget {
  const AvatarTestScreen({super.key});

  @override
  State<AvatarTestScreen> createState() => _AvatarTestScreenState();
}

class _AvatarTestScreenState extends State<AvatarTestScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final ImagePicker _picker = ImagePicker();
  
  List<Toothbrush> _toothbrushes = [];
  Toothbrush? _selectedBrush;
  File? _imageFile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadToothbrushes();
  }

  Future<void> _loadToothbrushes() async {
    setState(() => _isLoading = true);
    try {
      final brushes = await _supabaseService.getAllToothbrushes();
      setState(() {
        _toothbrushes = brushes;
        if (brushes.isNotEmpty) {
          _selectedBrush = brushes.first;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('avatar.test_load_error'.tr(args: [e.toString()]))),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _imageFile = File(photo.path);
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('avatar.test_camera_error'.tr(args: [e.message ?? e.code])),
            action: SnackBarAction(
              label: 'common.settings'.tr(),
              onPressed: () => openAppSettings(),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('avatar.test_pick_error'.tr(args: [e.toString()]))),
        );
      }
    }
  }

  Future<void> _uploadAvatar() async {
    if (_selectedBrush == null || _imageFile == null) return;

    setState(() => _isLoading = true);
    try {
      final imageUrl = await _supabaseService.uploadBrushAvatar(
        _imageFile!,
        _selectedBrush!.fircaId,
      );

      if (imageUrl != null) {
        await _supabaseService.updateToothbrushAvatar(
          _selectedBrush!.id,
          imageUrl,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('avatar.test_upload_success'.tr())),
          );
          _loadToothbrushes(); // Reload to show new avatar
          setState(() {
            _imageFile = null;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('avatar.test_generic_error'.tr(args: [e.toString()]))),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('avatar.test_title'.tr())),
      body: _isLoading && _toothbrushes.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButton<Toothbrush>(
                    value: _selectedBrush,
                    isExpanded: true,
                    hint: Text('avatar.test_select_brush'.tr()),
                    items: _toothbrushes.map((brush) {
                      return DropdownMenuItem(
                        value: brush,
                        child: Text('${brush.name} (${brush.fircaId})'),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedBrush = val;
                        _imageFile = null;
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  if (_selectedBrush != null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Text('avatar.test_current_avatar'.tr(), style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            if (_selectedBrush!.avatar != null)
                              Image.network(
                                _selectedBrush!.avatar!,
                                height: 150,
                                errorBuilder: (_, __, ___) => const Icon(Icons.error),
                              )
                            else
                              Text('avatar.test_no_avatar'.tr()),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.camera_alt),
                      label: Text('avatar.test_take_photo'.tr()),
                    ),
                    const SizedBox(height: 20),
                    if (_imageFile != null) ...[
                      Image.file(_imageFile!, height: 200),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _uploadAvatar,
                        child: _isLoading 
                            ? const CircularProgressIndicator() 
                            : Text('avatar.test_upload_save'.tr()),
                      ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

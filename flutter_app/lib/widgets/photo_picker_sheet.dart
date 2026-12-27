import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../core/app_theme.dart';
import '../utils/photo_validator.dart';

class PhotoPickerResult {
  final File? file;
  final bool removed;
  const PhotoPickerResult({this.file, this.removed = false});
}

class PhotoPickerFlow {
  static final ImagePicker _picker = ImagePicker();

  static Future<PhotoPickerResult?> openSourceSheet(
    BuildContext context, {
    required String title,
    bool preferFrontCamera = false,
    bool allowRemove = false,
  }) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              _SheetOptionTile(
                icon: Icons.camera_alt_outlined,
                iconBg: AppColors.lightBlueCard,
                iconColor: AppColors.blueInk,
                title: 'Ambil Foto',
                subtitle: preferFrontCamera
                    ? 'Buka kamera depan perangkat'
                    : 'Buka kamera belakang perangkat',
                onTap: () => Navigator.pop(ctx, 'camera'),
              ),
              const SizedBox(height: 10),
              _SheetOptionTile(
                icon: Icons.photo_library_outlined,
                iconBg: AppColors.greenBg,
                iconColor: AppColors.greenText,
                title: 'Pilih dari Galeri',
                subtitle: 'Pilih foto JPG atau PNG (maks. 5 MB)',
                onTap: () => Navigator.pop(ctx, 'gallery'),
              ),
              if (allowRemove) ...[
                const SizedBox(height: 10),
                _SheetOptionTile(
                  icon: Icons.delete_outline_rounded,
                  iconBg: AppColors.redBg,
                  iconColor: AppColors.redText,
                  title: 'Hapus Foto',
                  subtitle: 'Gunakan inisial default pada profil',
                  titleColor: AppColors.redText,
                  onTap: () => Navigator.pop(ctx, 'remove'),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, 'cancel'),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: const Color(0xFF475569),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Batal',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!context.mounted || action == null || action == 'cancel') return null;
    if (action == 'remove') return const PhotoPickerResult(removed: true);

    return _pickAndPreview(
      context,
      source: action == 'camera' ? ImageSource.camera : ImageSource.gallery,
      preferFrontCamera: preferFrontCamera,
      title: title,
      allowRemove: allowRemove,
    );
  }

  static Future<PhotoPickerResult?> _pickAndPreview(
    BuildContext context, {
    required ImageSource source,
    required bool preferFrontCamera,
    required String title,
    required bool allowRemove,
  }) async {
    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        preferredCameraDevice:
            preferFrontCamera ? CameraDevice.front : CameraDevice.rear,
        imageQuality: 90,
      );
    } on PlatformException catch (e) {
      if (!context.mounted) return null;
      final isDenied = e.code.toLowerCase().contains('denied') ||
          e.code.toLowerCase().contains('permission');
      final fallbackToGallery = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isDenied ? 'Izin Kamera Ditolak' : 'Kamera Tidak Tersedia'),
          content: Text(
            isDenied
                ? 'Akses kamera ditolak oleh sistem. Aktifkan izin kamera di pengaturan HP Anda atau gunakan Pilih dari Galeri.'
                : 'Kamera tidak tersedia pada perangkat ini. Anda tetap dapat memilih foto dari Galeri.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tutup'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Pilih dari Galeri'),
            ),
          ],
        ),
      );
      if (fallbackToGallery == true && context.mounted) {
        return _pickAndPreview(
          context,
          source: ImageSource.gallery,
          preferFrontCamera: preferFrontCamera,
          title: title,
          allowRemove: allowRemove,
        );
      }
      return null;
    }

    if (picked == null || !context.mounted) return null;

    final file = File(picked.path);
    final error = await PhotoValidator.validate(file);
    if (error != null && context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Foto Tidak Valid'),
          content: Text(error),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
      return null;
    }

    final sizeBytes = await file.length();
    final fileName = picked.name;
    final sizeLabel = PhotoValidator.formatSize(sizeBytes);

    if (!context.mounted) return null;

    final decision = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pratinjau Foto',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: Image.file(file, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      sizeLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.blueInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, 'use'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gradientStart,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Gunakan Foto',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx, 'retake'),
                      child: const Text('Ambil Ulang', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx, 'change'),
                      child: const Text('Ganti Foto', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx, 'delete'),
                      style: TextButton.styleFrom(foregroundColor: AppColors.redText),
                      child: const Text('Hapus', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'cancel'),
                child: const Text('Batal', style: TextStyle(color: AppColors.slate)),
              ),
            ],
          ),
        ),
      ),
    );

    if (!context.mounted || decision == null || decision == 'cancel' || decision == 'delete') {
      return null;
    }
    if (decision == 'use') return PhotoPickerResult(file: file);
    if (decision == 'retake') {
      return _pickAndPreview(
        context,
        source: source,
        preferFrontCamera: preferFrontCamera,
        title: title,
        allowRemove: allowRemove,
      );
    }
    if (decision == 'change') {
      return openSourceSheet(
        context,
        title: title,
        preferFrontCamera: preferFrontCamera,
        allowRemove: allowRemove,
      );
    }
    return null;
  }
}

class _SheetOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color? titleColor;
  final VoidCallback onTap;

  const _SheetOptionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.titleColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? AppColors.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: AppColors.slate),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

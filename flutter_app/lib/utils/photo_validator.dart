import 'dart:io';

class PhotoValidator {
  static const int maxBytes = 5 * 1024 * 1024; // 5 MB

  static String formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
    }
    final kb = (bytes / 1024).round();
    return '${kb < 1 ? 1 : kb} KB';
  }

  static Future<String?> validate(File file) async {
    final lower = file.path.toLowerCase();
    final validExt = lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png');
    if (!validExt) {
      return 'Format foto tidak didukung. Gunakan file berformat JPG atau PNG.';
    }
    final length = await file.length();
    if (length <= 0 || length > maxBytes) {
      return 'Ukuran foto (${formatSize(length)}) melebihi batas maksimal 5 MB.';
    }
    return null;
  }
}

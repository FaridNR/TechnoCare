import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show getDatabasesPath;
import '../theme/app_theme.dart';

class PhotoSourceResult {
  final String path;
  final List<String> paths;
  final String sourceName; // 'Kamera' atau 'Galeri'

  const PhotoSourceResult({
    required this.path,
    this.paths = const [],
    required this.sourceName,
  });
}

class PhotoPickerHelper {
  static final ImagePicker _picker = ImagePicker();

  @visibleForTesting
  static Future<PhotoSourceResult?> Function(String sourceName)? testPickedResult;

  /// Menampilkan BottomSheet modern untuk memilih foto dari Kamera atau Galeri.
  /// Menutup bottom sheet terlebih dahulu lalu mengeksekusi pengambilan foto.
  static Future<PhotoSourceResult?> pickImageWithSheet(
    BuildContext context, {
    String title = 'Pilih Sumber Foto',
    String subtitle = 'Lampirkan foto bukti kondisi fasilitas kampus',
  }) async {
    // 1. Tampilkan modal dialog pemilihan sumber foto (Kamera atau Galeri)
    final ImageSource? selectedSource = await showModalBottomSheet<ImageSource?>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.add_photo_alternate_rounded, color: AppTheme.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Pilihan 1: Kamera
                _buildSourceOption(
                  context: sheetContext,
                  icon: Icons.camera_alt_rounded,
                  iconColor: const Color(0xFF15803D),
                  iconBg: const Color(0xFFDCFCE7),
                  title: 'Ambil dari Kamera',
                  desc: 'Potret langsung kondisi fisik fasilitas di lokasi',
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
                const SizedBox(height: 10),

                // Pilihan 2: Galeri
                _buildSourceOption(
                  context: sheetContext,
                  icon: Icons.photo_library_rounded,
                  iconColor: const Color(0xFF2563EB),
                  iconBg: const Color(0xFFDBEAFE),
                  title: 'Pilih dari Galeri',
                  desc: 'Pilih foto dokumentasi yang tersimpan di album ponsel',
                  onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
                ),

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: const BorderSide(color: AppTheme.border),
                    ),
                    onPressed: () => Navigator.pop(sheetContext, null),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    // Jika pengguna membatalkan dialog
    if (selectedSource == null) return null;
    if (!context.mounted) return null;

    // 2. Buka kamera / galeri setelah bottom sheet tertutup sempurna
    final sourceName = selectedSource == ImageSource.camera ? 'Kamera' : 'Galeri';
    return await _pick(context, selectedSource, sourceName);
  }

  /// Alias pemanggilan
  static Future<PhotoSourceResult?> showPicker(
    BuildContext context, {
    String title = 'Pilih Sumber Foto',
    String subtitle = 'Lampirkan foto bukti kondisi fasilitas kampus',
    bool hasCurrentPhoto = false,
  }) {
    return pickImageWithSheet(context, title: title, subtitle: subtitle);
  }

  static Widget _buildSourceOption({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String desc,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<String> _persistPickedFile(String sourcePath) async {
    if (kIsWeb || sourcePath.isEmpty) return sourcePath;
    try {
      final srcFile = File(sourcePath);
      if (!await srcFile.exists()) return sourcePath;
      final baseDir = p.dirname(await getDatabasesPath());
      final photosDir = Directory(p.join(baseDir, 'technocare_photos'));
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }
      final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
      final fileName = 'img_${DateTime.now().microsecondsSinceEpoch}$ext';
      final copied = await srcFile.copy(p.join(photosDir.path, fileName));
      return copied.path;
    } catch (_) {
      return sourcePath;
    }
  }

  static Future<PhotoSourceResult?> _pick(
    BuildContext context,
    ImageSource source,
    String sourceName,
  ) async {
    if (testPickedResult != null) {
      return testPickedResult!(sourceName);
    }
    try {
      if (source == ImageSource.gallery) {
        try {
          final xFiles = await _picker.pickMultiImage(
            imageQuality: 85,
            maxWidth: 1600,
          );
          if (xFiles.isNotEmpty) {
            final paths = <String>[];
            for (final f in xFiles) {
              paths.add(await _persistPickedFile(f.path));
            }
            return PhotoSourceResult(
              path: paths.first,
              paths: paths,
              sourceName: sourceName,
            );
          }
          return null;
        } catch (_) {
          // Fallback ke single image jika multi-image tidak didukung
        }
      }

      final xFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (xFile != null) {
        final savedPath = await _persistPickedFile(xFile.path);
        return PhotoSourceResult(
          path: savedPath,
          paths: [savedPath],
          sourceName: sourceName,
        );
      }
    } catch (e) {
      debugPrint('Error picking image from $sourceName: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat mengakses $sourceName: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    return null;
  }
}

/// Helper untuk menampilkan foto dari path lokal (File), Asset, atau Network
Widget buildAppImage(
  String path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  BorderRadius? borderRadius,
}) {
  Widget imageWidget;
  if (path.isEmpty) {
    imageWidget = Container(
      width: width,
      height: height,
      color: const Color(0xFFF1F5F9),
      child: const Icon(Icons.image_not_supported_outlined, color: AppTheme.textSecondary),
    );
  } else if (path.startsWith('assets/')) {
    imageWidget = Image.asset(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (ctx, err, stack) => Container(
        width: width,
        height: height,
        color: AppTheme.primaryContainer.withValues(alpha: 0.4),
        child: const Icon(Icons.image_outlined, color: AppTheme.primary),
      ),
    );
  } else if (kIsWeb) {
    imageWidget = Image.network(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (ctx, err, stack) => Container(
        width: width,
        height: height,
        color: AppTheme.primaryContainer.withValues(alpha: 0.4),
        child: const Icon(Icons.image_outlined, color: AppTheme.primary),
      ),
    );
  } else {
    imageWidget = Image.file(
      File(path),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (ctx, err, stack) => Container(
        width: width,
        height: height,
        color: AppTheme.primaryContainer.withValues(alpha: 0.4),
        child: const Icon(Icons.image_outlined, color: AppTheme.primary),
      ),
    );
  }

  if (borderRadius != null) {
    return ClipRRect(borderRadius: borderRadius, child: imageWidget);
  }
  return imageWidget;
}

/// Menampilkan Dialog Zoom Foto Layar Penuh
void showImagePreviewDialog(BuildContext context, String imagePath, String title) {
  showDialog(
    context: context,
    builder: (dialogCtx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 520),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              elevation: 0,
              title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(dialogCtx),
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 3.5,
                child: Center(
                  child: buildAppImage(imagePath, fit: BoxFit.contain),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
}

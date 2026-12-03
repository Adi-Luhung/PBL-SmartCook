import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/bookmark_service.dart';
import '../../core/services/cook_doc_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_notification.dart';
import '../../data/models.dart';
import '../auth/auth_page.dart';

void _snack(BuildContext context, String message, {bool error = false}) {
  if (error) {
    AppNotification.showError(context, message);
  } else {
    AppNotification.showSuccess(context, message);
  }
}

void _showBookmarkLoginPrompt(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            color: Color(0xFF084E38),
            size: 22,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Masuk Akun Diperlukan',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
      content: const Text(
        'Silakan masuk atau daftar akun terlebih dahulu untuk menyimpan resep masakan ini.',
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: Color(0xFF475569),
          height: 1.45,
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text(
            'Batal',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(dialogContext);
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AuthPage()),
            );
            if (BookmarkService.instance.hasSignedInUser) {
              await BookmarkService.instance.loadFromServer();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF084E38),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: const Text(
            'Masuk Sekarang',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Simpan / hapus bookmark untuk [SavedRecipe]; tangani login dan error jaringan.
Future<void> toggleSavedRecipeBookmark(
  BuildContext context,
  SavedRecipe recipe,
) async {
  try {
    if (recipe.recipeId == null) {
      BookmarkService.instance.toggleBookmark(recipe);
      return;
    }
    await BookmarkService.instance.toggleRecipe(recipe);
  } on BookmarkAuthRequiredException {
    if (context.mounted) {
      _showBookmarkLoginPrompt(context);
    }
  } catch (_) {
    if (context.mounted) {
      AppNotification.showError(context, 'Gagal menyimpan resep. Coba lagi.');
    }
  }
}

/// Simpan / hapus bookmark resep database; tampilkan pesan kalau gagal.
Future<void> toggleRecipeBookmark(
  BuildContext context,
  RecipeSummary recipe,
) async {
  await toggleSavedRecipeBookmark(
    context,
    SavedRecipe.fromSummary(recipe),
  );
}

/// Pilih foto dari galeri lalu simpan sebagai dokumentasi masak (jurnal dapur).
/// Android 13+ memakai Photo Picker sistem (tanpa izin tambahan);
/// iOS butuh NSPhotoLibraryUsageDescription di Info.plist.
Future<void> pickCookPhotoFromGallery(BuildContext context) async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return; // dibatalkan
    if (!context.mounted) return;

    _snack(context, 'Menyimpan dokumentasi...');
    final saved = await CookDocService.instance.addCookDoc(
      CookDocItem(name: 'Masakanku', time: 'Hari ini', photoPath: file.path),
    );
    if (!context.mounted) return;
    if (saved) {
      _snack(context, 'Foto tersimpan di dokumentasi masak.');
    } else {
      _snack(
        context,
        'Gagal menyimpan dokumentasi. Periksa koneksi lalu coba lagi.',
        error: true,
      );
    }
  } catch (_) {
    if (context.mounted) {
      _snack(context, 'Gagal memilih foto.', error: true);
    }
  }
}

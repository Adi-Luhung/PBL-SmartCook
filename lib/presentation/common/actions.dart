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

Future<void> showLoginRequiredDialog(
  BuildContext context, {
  required String message,
  Future<void> Function()? onAfterAuth,
}) {
  return showDialog(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5EF),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFD1FAE5),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.lock_rounded,
                color: Color(0xFF084E38),
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Masuk Akun',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthPage()),
                  );
                  if (onAfterAuth != null) {
                    await onAfterAuth();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF084E38),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Masuk',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Batal',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<bool?> showDeleteReviewDialog(
  BuildContext context, {
  String message = 'Ulasan dan rating kamu akan dihapus',
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogCtx) => Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF2F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFDC2626),
                size: 26,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Hapus Ulasan?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: Color(0xFF64748B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(dialogCtx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Hapus',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(dialogCtx, false),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Batal',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void _showBookmarkLoginPrompt(BuildContext context) {
  showLoginRequiredDialog(
    context,
    message: 'Masuk untuk menyimpan resep.',
    onAfterAuth: () async {
      if (BookmarkService.instance.hasSignedInUser) {
        await BookmarkService.instance.loadFromServer();
      }
    },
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

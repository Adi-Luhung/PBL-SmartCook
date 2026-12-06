import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/cook_doc_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/app_notification.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_refresh.dart';
import '../../core/widgets/recipe_image_placeholder.dart';
import '../../providers/app_providers.dart';
import '../explore/detail_resep_page.dart';
import '../recipe/recipe_detail_loader.dart';
import '../recipe/recipe_reviews_page.dart';

class CookDocumentationPage extends StatefulWidget {
  const CookDocumentationPage({super.key});

  @override
  State<CookDocumentationPage> createState() => _CookDocumentationPageState();

  static void showDocDetailModal(BuildContext context, CookDocItem doc) {
    final hasLocal = doc.photoPath != null && File(doc.photoPath!).existsSync();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (modalCtx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x180F172A),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: hasLocal
                          ? Image.file(File(doc.photoPath!), fit: BoxFit.cover)
                          : (doc.imageUrl != null && doc.imageUrl!.isNotEmpty
                              ? Image.network(
                                  doc.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const RecipeImagePlaceholder(
                                    showLabel: true,
                                    label: 'Belum ada foto',
                                  ),
                                )
                              : const RecipeImagePlaceholder(
                                  showLabel: true,
                                  label: 'Belum ada foto',
                                )),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.name,
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 13,
                                color: Color(0xFF64748B),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                doc.time,
                                style: const TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (doc.rating > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              doc.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (doc.tags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: doc.tags.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF166534),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (doc.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.format_quote_rounded,
                              size: 16,
                              color: Color(0xFF084E38),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Catatan Masak',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF084E38),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          doc.notes,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            color: Color(0xFF334155),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (doc.rating > 0 ||
                    doc.notes.trim().isNotEmpty ||
                    doc.tags.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _InteractiveDocButton(
                          icon: Icons.rate_review_rounded,
                          label: 'Lihat Ulasan',
                          backgroundColor: const Color(0xFFE3F5EA),
                          pressedBackgroundColor: const Color(0xFF0A5A40),
                          foregroundColor: const Color(0xFF0E6E4E),
                          pressedForegroundColor: Colors.white,
                          borderColor: const Color(0xFFB7E4C7),
                          height: 48,
                          onTap: () {
                            Navigator.pop(modalCtx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RecipeReviewsPage(
                                  recipeTitle: doc.name,
                                  rating: doc.rating,
                                  recipeId: doc.recipeId,
                                  filterDocId: doc.id,
                                  currentUserId: Supabase
                                      .instance.client.auth.currentUser?.id,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _InteractiveDocButton(
                          icon: Icons.restaurant_menu_rounded,
                          label: 'Lihat Resep',
                          backgroundColor: const Color(0xFFE3F5EA),
                          pressedBackgroundColor: const Color(0xFF0A5A40),
                          foregroundColor: const Color(0xFF0E6E4E),
                          pressedForegroundColor: Colors.white,
                          borderColor: const Color(0xFFB7E4C7),
                          height: 48,
                          onTap: () {
                            Navigator.pop(modalCtx);
                            final id = doc.recipeId;
                            if (id != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RecipeDetailLoader(recipeId: id),
                                ),
                              );
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      DetailResepPage(title: doc.name),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  _InteractiveDocButton(
                    icon: Icons.restaurant_menu_rounded,
                    label: 'Lihat Resep',
                    backgroundColor: const Color(0xFFE3F5EA),
                    pressedBackgroundColor: const Color(0xFF0A5A40),
                    foregroundColor: const Color(0xFF0E6E4E),
                    pressedForegroundColor: Colors.white,
                    borderColor: const Color(0xFFB7E4C7),
                    height: 48,
                    onTap: () {
                      Navigator.pop(modalCtx);
                      final id = doc.recipeId;
                      if (id != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RecipeDetailLoader(recipeId: id),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailResepPage(title: doc.name),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                _InteractiveDocButton(
                  icon: Icons.delete_rounded,
                  label: 'Hapus Dokumentasi',
                  backgroundColor: const Color(0xFFFFF1F2),
                  pressedBackgroundColor: const Color(0xFFBE123C),
                  foregroundColor: const Color(0xFFE11D48),
                  pressedForegroundColor: Colors.white,
                  borderColor: const Color(0xFFFECDD3),
                  height: 44,
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (confirmCtx) => Dialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        backgroundColor: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 24,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFEF2F2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.delete_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Hapus Dokumentasi?',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                height: 44,
                                child: ElevatedButton(
                                  onPressed: () =>
                                      Navigator.pop(confirmCtx, true),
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
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                height: 44,
                                child: TextButton(
                                  onPressed: () =>
                                      Navigator.pop(confirmCtx, false),
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF64748B),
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
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );

                    if (confirmed == true) {
                      if (modalCtx.mounted) {
                        Navigator.pop(modalCtx);
                      }
                      if (doc.id != null) {
                        ProviderContainer? container;
                        if (context.mounted) {
                          try {
                            container = ProviderScope.containerOf(
                              context,
                              listen: false,
                            );
                          } catch (_) {}
                        }
                        await CookDocService.instance.removeCookDoc(doc.id!);
                        if (doc.recipeId != null) {
                          container?.invalidate(
                            recipeReviewsProvider(doc.recipeId!),
                          );
                        }
                        if (context.mounted) {
                          AppNotification.showSuccess(
                            context,
                            'Dokumentasi berhasil dihapus',
                          );
                        }
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CookDocumentationPageState extends State<CookDocumentationPage> {
  bool _selectionMode = false;
  final Set<String> _selectedKeys = {};

  String _docKey(CookDocItem doc, int index) =>
      doc.id ?? 'local_${index}_${doc.name}';

  void _toggleSelectionMode() {
    setState(() {
      _selectionMode = !_selectionMode;
      if (!_selectionMode) _selectedKeys.clear();
    });
  }

  void _toggleItem(String key) {
    setState(() {
      if (_selectedKeys.contains(key)) {
        _selectedKeys.remove(key);
      } else {
        _selectedKeys.add(key);
      }
    });
  }

  void _toggleSelectAll(List<CookDocItem> docs) {
    setState(() {
      if (_selectedKeys.length == docs.length) {
        _selectedKeys.clear();
      } else {
        _selectedKeys.clear();
        for (var i = 0; i < docs.length; i++) {
          _selectedKeys.add(_docKey(docs[i], i));
        }
      }
    });
  }

  Future<void> _confirmBatchDelete(List<CookDocItem> docs) async {
    final targets = <CookDocItem>[];
    for (var i = 0; i < docs.length; i++) {
      if (_selectedKeys.contains(_docKey(docs[i], i))) {
        targets.add(docs[i]);
      }
    }
    if (targets.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmCtx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFDC2626),
                  size: 24,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus ${targets.length} Dokumentasi?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Dokumentasi terpilih akan dihapus secara permanen',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(confirmCtx, true),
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
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: () => Navigator.pop(confirmCtx, false),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF64748B),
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
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      for (final doc in targets) {
        if (doc.id != null) {
          await CookDocService.instance.removeCookDoc(doc.id!);
        }
      }
      if (!mounted) return;
      setState(() {
        _selectedKeys.clear();
        _selectionMode = false;
      });
      AppNotification.showSuccess(
        context,
        '${targets.length} dokumentasi berhasil dihapus',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CookDocService.instance,
      builder: (context, _) {
        final docs = CookDocService.instance.items;
        final allSelected =
            docs.isNotEmpty && _selectedKeys.length == docs.length;

        return Scaffold(
          backgroundColor: const Color(0xFFFAFCFA),
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leadingWidth: 56,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Center(
                child: _selectionMode
                    ? InkWell(
                        onTap: _toggleSelectionMode,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1.2,
                            ),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      )
                    : const AppBackButton(size: 40, iconSize: 24),
              ),
            ),
            title: Text(
              _selectionMode
                  ? '${_selectedKeys.length} Dipilih'
                  : 'Dokumentasi Masak',
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            actions: [
              if (_selectionMode && docs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton(
                    onPressed: () => _toggleSelectAll(docs),
                    child: Text(
                      allSelected ? 'Batal Semua' : 'Pilih Semua',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF084E38),
                      ),
                    ),
                  ),
                )
              else ...[
                AppWebRefreshButton(
                  onRefresh: () => CookDocService.instance.loadFromServer(),
                ),
                const SizedBox(width: 8),
              ],
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(0.7),
              child: Container(
                color: const Color(0x0D0F172A),
                height: 0.7,
              ),
            ),
          ),
          bottomNavigationBar: _selectionMode && _selectedKeys.isNotEmpty
              ? Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () => _confirmBatchDelete(docs),
                        icon: const Icon(Icons.delete_outline_rounded, size: 19),
                        label: Text(
                          'Hapus (${_selectedKeys.length})',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
          body: AppPageBackground(
            child: SafeArea(
              bottom: false,
              child: AppRefresh(
                onRefresh: () => CookDocService.instance.loadFromServer(),
                child: docs.isEmpty
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF1F5F9),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 32,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Belum Ada Dokumentasi Masak',
                                  style: TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Selesaikan memasak suatu resep untuk mengabadikan foto dan catatan masakanmu di sini.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.15,
                    ),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final key = _docKey(doc, index);
              final isSelected = _selectedKeys.contains(key);
              final hasLocal =
                  doc.photoPath != null && File(doc.photoPath!).existsSync();
              const placeholder = RecipeImagePlaceholder(compact: true);

              return GestureDetector(
                onLongPress: () {
                  if (!_selectionMode) {
                    setState(() {
                      _selectionMode = true;
                      _selectedKeys.add(key);
                    });
                  }
                },
                onTap: () {
                  if (_selectionMode) {
                    _toggleItem(key);
                    return;
                  }
                  CookDocumentationPage.showDocDetailModal(context, doc);
                },
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF084E38)
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x120F172A),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasLocal)
                          Image.file(File(doc.photoPath!), fit: BoxFit.cover)
                        else if (doc.imageUrl != null &&
                            doc.imageUrl!.isNotEmpty)
                          Image.network(
                            doc.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => placeholder,
                          )
                        else
                          placeholder,
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xE60F172A)],
                              stops: [0.42, 1.0],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: AppTextStyles.fontFamily,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.schedule_rounded,
                                    size: 11,
                                    color: Colors.white70,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      doc.time,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: AppTextStyles.fontFamily,
                                        color: Colors.white70,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (_selectionMode)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isSelected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 22,
                                color: isSelected
                                    ? const Color(0xFF084E38)
                                    : const Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        if (doc.rating > 0)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xCC0F172A),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: Color(0xFFFBBF24),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    doc.rating.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      ),
    );
      },
    );
  }
}

class _InteractiveDocButton extends StatefulWidget {
  const _InteractiveDocButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.pressedBackgroundColor,
    required this.foregroundColor,
    required this.pressedForegroundColor,
    this.borderColor,
    this.height = 48,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color pressedBackgroundColor;
  final Color foregroundColor;
  final Color pressedForegroundColor;
  final Color? borderColor;
  final double height;
  final VoidCallback onTap;

  @override
  State<_InteractiveDocButton> createState() => _InteractiveDocButtonState();
}

class _InteractiveDocButtonState extends State<_InteractiveDocButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = _isPressed
        ? widget.pressedBackgroundColor
        : widget.backgroundColor;
    final fg = _isPressed
        ? widget.pressedForegroundColor
        : widget.foregroundColor;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: widget.borderColor != null
              ? Border.all(
                  color: _isPressed
                      ? widget.pressedBackgroundColor
                      : widget.borderColor!,
                  width: 1.2,
                )
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, size: 18, color: fg),
            const SizedBox(width: 8),
            Text(
              widget.label,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

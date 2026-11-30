import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/cook_doc_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_refresh.dart';
import '../../data/models.dart';
import '../../providers/app_providers.dart';
import '../recommendation/cooking_rating_page.dart';
import 'recipe_review_card.dart';

class RecipeReviewsPage extends ConsumerStatefulWidget {
  const RecipeReviewsPage({
    super.key,
    required this.recipeTitle,
    required this.rating,
    this.reviewCount = 0,
    this.reviews = const [],
    this.currentUserId,
    this.recipeId,
    this.filterDocId,
    this.onDeleteReview,
  });

  final String recipeTitle;
  final double rating;
  final int reviewCount;
  final List<RecipeReview> reviews;
  final String? currentUserId;
  final int? recipeId;
  final String? filterDocId;
  final Future<void> Function(RecipeReview review)? onDeleteReview;

  @override
  ConsumerState<RecipeReviewsPage> createState() => _RecipeReviewsPageState();
}

class _RecipeReviewsPageState extends ConsumerState<RecipeReviewsPage> {
  int? _selectedStar;

  Future<void> _handleRefresh() async {
    final futures = <Future<dynamic>>[];
    if (widget.recipeId != null) {
      ref.invalidate(recipeReviewsProvider(widget.recipeId!));
      futures.add(
        () async {
          try {
            await ref.read(recipeReviewsProvider(widget.recipeId!).future);
          } catch (_) {}
        }(),
      );
    }
    futures.add(CookDocService.instance.loadFromServer());
    await Future.wait(futures);
  }

  String _resolveReviewerName(
    RecipeReview review,
    bool isOwner,
    User? currentUser,
  ) {
    if (isOwner && currentUser != null) {
      if (review.userName != 'Pengguna SmartCook' &&
          review.userName.trim().isNotEmpty) {
        return review.userName;
      }
      final metaName =
          (currentUser.userMetadata?['full_name'] as String?)?.trim() ??
              (currentUser.userMetadata?['username'] as String?)?.trim() ??
              (currentUser.email != null && currentUser.email!.contains('@')
                  ? currentUser.email!.split('@')[0]
                  : null);
      if (metaName != null && metaName.isNotEmpty) {
        return metaName;
      }
    }
    return review.userName;
  }

  void _showReviewOptions({
    required BuildContext context,
    required RecipeReview review,
    required String? currentUserId,
  }) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8FAF0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: Color(0xFF084E38),
                  ),
                ),
                title: const Text(
                  'Edit Ulasan',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
                subtitle: const Text(
                  'Ubah rating atau catatan ulasanmu',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final res = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => CookingRatingPage(
                        title: widget.recipeTitle,
                        recipeId: widget.recipeId,
                        docId: review.docId,
                        initialRating: review.rating,
                        initialNotes: review.comment,
                        initialTags: review.tags,
                      ),
                    ),
                  );
                  if (res == true && widget.recipeId != null) {
                    ref.invalidate(recipeReviewsProvider(widget.recipeId!));
                  }
                },
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: Color(0xFFDC2626),
                  ),
                ),
                title: const Text(
                  'Hapus Ulasan',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFDC2626),
                  ),
                ),
                subtitle: const Text(
                  'Hapus ulasan dan rating ini secara permanen',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogCtx) => AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: Colors.white,
                      title: const Text(
                        'Hapus Ulasan?',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      content: const Text(
                        'Ulasan dan rating kamu akan dihapus dari resep dan dokumentasi masak.',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogCtx, false),
                          child: const Text('Batal'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(dialogCtx, true),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                          ),
                          child: const Text(
                            'Hapus',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (confirmed == true &&
                      review.docId != null &&
                      currentUserId != null) {
                    await ref
                        .read(recipeRepositoryProvider)
                        .deleteReview(review.docId!, currentUserId);
                    await CookDocService.instance.removeCookDoc(review.docId!);
                    if (widget.recipeId != null) {
                      ref.invalidate(recipeReviewsProvider(widget.recipeId!));
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = Supabase.instance.client.auth.currentUser;
    final currentUserId = widget.currentUserId ?? currentUser?.id;

    final reviewsAsync = widget.recipeId != null
        ? ref.watch(recipeReviewsProvider(widget.recipeId!))
        : null;
    final rawReviews = reviewsAsync?.value ?? widget.reviews;
    final allReviews = widget.filterDocId != null
        ? rawReviews.where((r) => r.docId == widget.filterDocId).toList()
        : rawReviews;
    final isOwnOnly = widget.filterDocId != null;
    final isLoadingOwn = isOwnOnly && (reviewsAsync?.isLoading ?? false) && allReviews.isEmpty;

    final totalCount = allReviews.length;
    final effectiveRating = totalCount > 0
        ? (allReviews.map((e) => e.rating).reduce((a, b) => a + b) /
            totalCount)
        : (widget.rating > 0 ? widget.rating : 0.0);

    final count5 = allReviews.where((r) => r.rating.round() == 5).length;
    final count4 = allReviews.where((r) => r.rating.round() == 4).length;
    final count3 = allReviews.where((r) => r.rating.round() == 3).length;
    final count2 = allReviews.where((r) => r.rating.round() == 2).length;
    final count1 = allReviews.where((r) => r.rating.round() == 1).length;

    final filteredReviews = _selectedStar == null
        ? allReviews
        : allReviews.where((r) => r.rating.round() == _selectedStar).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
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
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x060F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pop(),
                  child: const Center(
                    child: Icon(
                      Icons.chevron_left_rounded,
                      size: 24,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Text(
          isOwnOnly ? 'Ulasan Saya' : 'Penilaian Resep Masakan',
          style: const TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          AppWebRefreshButton(onRefresh: _handleRefresh),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFFE2E8F0),
            height: 1,
          ),
        ),
      ),
      body: AppRefresh(
        onRefresh: _handleRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF1F5F9)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.recipeTitle,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: (totalCount == 0 ? 0.0 : effectiveRating)
                                .toStringAsFixed(1),
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const TextSpan(
                            text: ' / 5.0',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: List.generate(
                              5,
                              (index) => Icon(
                                index <
                                        (totalCount == 0
                                            ? 0
                                            : effectiveRating.round())
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 18,
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Berdasarkan $totalCount ulasan pengguna',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!isOwnOnly) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ulasan (${filteredReviews.length})',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              PopupMenuButton<int?>(
                tooltip: 'Pilih Rating',
                position: PopupMenuPosition.under,
                offset: const Offset(0, 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                color: Colors.white,
                elevation: 4,
                onSelected: (int? newValue) {
                  setState(() {
                    _selectedStar = newValue;
                  });
                },
                itemBuilder: (context) => [
                  PopupMenuItem<int?>(
                    value: null,
                    height: 42,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.filter_list_rounded,
                          size: 16,
                          color: Color(0xFF084E38),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Semua Bintang',
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '($totalCount)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...List.generate(5, (index) {
                    final star = 5 - index;
                    final count = [
                      count5,
                      count4,
                      count3,
                      count2,
                      count1,
                    ][index];
                    return PopupMenuItem<int?>(
                      value: star,
                      height: 42,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$star Bintang',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight: _selectedStar == star
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: _selectedStar == star
                                  ? const Color(0xFF084E38)
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '($count)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFCBD5E1),
                      width: 1.2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x06000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedStar == null) ...[
                        const Icon(
                          Icons.filter_list_rounded,
                          size: 15,
                          color: Color(0xFF084E38),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Semua Bintang',
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF084E38),
                          ),
                        ),
                      ] else ...[
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$_selectedStar Bintang',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF084E38),
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF084E38),
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ],
          const SizedBox(height: 14),
          if (isLoadingOwn)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF084E38)),
              ),
            )
          else if (filteredReviews.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: 32,
                horizontal: 24,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x060F172A),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    isOwnOnly
                        ? 'Ulasan Tidak Ditemukan'
                        : (_selectedStar == null
                            ? 'Belum Ada Ulasan'
                            : 'Tidak Ada Ulasan $_selectedStar Bintang'),
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isOwnOnly
                        ? 'Ulasan kamu untuk resep ini sudah dihapus.'
                        : (_selectedStar == null
                            ? 'Jadilah yang pertama memasak resep ini dan bagikan pengalaman serta tips kreasimu!'
                            : 'Belum ada pengguna yang memberikan rating $_selectedStar bintang untuk resep ini.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            )
          else
            ...filteredReviews.map((r) {
              final isOwner = r.userId != null &&
                  currentUserId != null &&
                  r.userId == currentUserId &&
                  r.docId != null;
              final rawName =
                  _resolveReviewerName(r, isOwner, currentUser);
              final displayName =
                  isOwner ? rawName : RecipeReviewCard.maskUsername(rawName);

              return RecipeReviewCard(
                review: r,
                displayName: displayName,
                isOwner: isOwner,
                onOptionsTap: isOwner
                    ? () => _showReviewOptions(
                          context: context,
                          review: r,
                          currentUserId: currentUserId,
                        )
                    : null,
              );
            }),
        ],
      ),
    ),
    );
  }
}

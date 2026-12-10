import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/bookmark_service.dart';
import '../../core/services/ingredient_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/nutrition.dart';
import '../../core/utils/text_utils.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_refresh.dart';
import '../../core/widgets/app_brand_top_bar.dart';
import '../../data/models.dart';
import '../../providers/app_providers.dart';
import '../common/actions.dart';
import '../profile/profile_page.dart';
import '../recipe/panduan_masak_loader.dart';
import 'widgets/recommendation_card.dart';

enum _RecommendationSort { mostMatched, lowestCalories, highestCalories }

class RecommendationPage extends ConsumerStatefulWidget {
  const RecommendationPage({
    super.key,
    this.onAddIngredients,
    this.onProfileTap,
    this.onHomeTap,
  });

  final VoidCallback? onAddIngredients;
  final VoidCallback? onProfileTap;
  final VoidCallback? onHomeTap;

  @override
  ConsumerState<RecommendationPage> createState() => _RecommendationPageState();
}

class _RecommendationPageState extends ConsumerState<RecommendationPage> {
  final Set<String> _toggledRedIngredients = {};
  _RecommendationSort _sortMode = _RecommendationSort.mostMatched;

  Future<void> _handleRefresh() async {
    ref.invalidate(recommendationsProvider);
    ref.invalidate(profileProvider);
    await Future.wait([
      () async {
        try {
          await ref.read(recommendationsProvider.future);
        } catch (_) {}
      }(),
      () async {
        try {
          await ref.read(profileProvider.future);
        } catch (_) {}
      }(),
      BookmarkService.instance.loadFromServer(),
    ]);
  }

  void _toggleIngredientColor(String name) {
    setState(() {
      if (_toggledRedIngredients.contains(name)) {
        _toggledRedIngredients.remove(name);
      } else {
        _toggledRedIngredients.add(name);
      }
    });
  }

  void _removeIngredient(int index) {
    final query = ref.read(searchQueryProvider);
    if (index < 0 || index >= query.names.length) return;

    final removedName = query.names[index];
    _toggledRedIngredients.remove(removedName);
    IngredientService.instance.removeIngredient(removedName);

    final newNames = List<String>.from(query.names)..removeAt(index);
    final newIds = index < query.ids.length
        ? (List<int>.from(query.ids)..removeAt(index))
        : query.ids;
    final newCanonical = index < query.canonical.length
        ? (List<String>.from(query.canonical)..removeAt(index))
        : query.canonical;

    ref.read(searchQueryProvider.notifier).set(
      SearchQuery(
        names: newNames,
        ids: newIds,
        canonical: newCanonical,
      ),
    );
  }

  void _openProfile() {
    if (widget.onProfileTap != null) {
      widget.onProfileTap!();
    } else {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ProfilePage()));
    }
  }

  void _openGuide(int recipeId) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PanduanMasakLoader(recipeId: recipeId)),
    );
  }

  void _showCookingModal(RecipeMatch recipe) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5EF),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFD1FAE5),
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.outdoor_grill_rounded,
                    color: Color(0xFF084E38),
                    size: 22,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Siap Memasak',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF059669),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  recipe.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ikuti panduan langkah demi langkah untuk resep ini',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openGuide(recipe.id);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF084E38),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Mulai Panduan Masak',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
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
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMuted,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF084E38),
                  foregroundColor: Colors.white,
                  elevation: 1,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyIngredientsState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFE8FAF0),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFC7F3DB), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C084E38),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                size: 36,
                color: Color(0xFF084E38),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum Ada Bahan yang Dipilih',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih bahan makanan yang kamu miliki di dapur\nuntuk mendapatkan rekomendasi resep terbaik.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                height: 1.45,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: widget.onAddIngredients,
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                size: 18,
                color: Colors.white,
              ),
              label: const Text(
                'Pilih Bahan',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF084E38),
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: const Color(0x33084E38),
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildResults(
    SearchQuery query,
    AsyncValue<List<RecipeMatch>> recipes,
    int? personalBudget,
  ) {
    if (query.ids.isEmpty) {
      return [
        _buildEmptyIngredientsState(),
      ];
    }
    return recipes.when(
      loading: () => const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (e, _) => [
        _emptyState(
          icon: Icons.cloud_off_outlined,
          message: 'Gagal memuat resep. Periksa koneksi lalu coba lagi.',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(recommendationsProvider),
        ),
      ],
      data: (list) {
        if (list.isEmpty) {
          return [
            _emptyState(
              icon: Icons.search_off,
              message: 'Belum ada resep yang cocok dengan bahan ini.',
              actionLabel: 'Ubah Bahan',
              onAction: widget.onAddIngredients,
            ),
          ];
        }
        final firstIng = query.names.isNotEmpty
            ? query.names.first.trim().toLowerCase()
            : null;
        final List<RecipeMatch> filtered;
        if (personalBudget != null) {
          filtered = list.where((r) {
            final cal = caloriesPerPortion(r.kalori, r.beratG);
            return cal > 0 && cal <= personalBudget;
          }).toList();
        } else {
          filtered = List<RecipeMatch>.from(list);
        }

        final preferredCat = query.detectedCategory?.trim().toLowerCase();
        filtered.sort((a, b) {
          final calA = caloriesPerPortion(a.kalori, a.beratG);
          final calB = caloriesPerPortion(b.kalori, b.beratG);

          if (preferredCat != null && preferredCat.isNotEmpty) {
            final matchCatA = (a.category ?? '').trim().toLowerCase() == preferredCat;
            final matchCatB = (b.category ?? '').trim().toLowerCase() == preferredCat;
            if (matchCatA != matchCatB) return matchCatB ? 1 : -1;
          }

          if (_sortMode == _RecommendationSort.lowestCalories) {
            final calCmp = calA.compareTo(calB);
            if (calCmp != 0) return calCmp;
          } else if (_sortMode == _RecommendationSort.highestCalories) {
            final calCmp = calB.compareTo(calA);
            if (calCmp != 0) return calCmp;
          }

          final matchedCmp = b.matched.compareTo(a.matched);
          if (matchedCmp != 0) return matchedCmp;

          if (firstIng != null) {
            final hasFirstA = a.matchedNames.any(
              (n) => n.trim().toLowerCase() == firstIng,
            );
            final hasFirstB = b.matchedNames.any(
              (n) => n.trim().toLowerCase() == firstIng,
            );
            if (hasFirstA != hasFirstB) return hasFirstB ? 1 : -1;
          }

          final scoreCmp = b.combinedScore.compareTo(a.combinedScore);
          if (scoreCmp != 0) return scoreCmp;

          return calA.compareTo(calB);
        });

        if (filtered.isEmpty && personalBudget != null) {
          return [
            _emptyState(
              icon: Icons.local_fire_department_outlined,
              message:
                  'Belum ada resep dengan kalori ≤ $personalBudget kkal/porsi untuk bahan ini.',
              actionLabel: 'Ubah Bahan',
              onAction: widget.onAddIngredients,
            ),
          ];
        }

        return [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${filtered.length} Resep Ditemukan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PopupMenuButton<_RecommendationSort>(
                  tooltip: 'Urutkan Resep',
                  position: PopupMenuPosition.under,
                  offset: const Offset(0, 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  color: Colors.white,
                  elevation: 4,
                  onSelected: (value) => setState(() => _sortMode = value),
                  itemBuilder: (context) => [
                    PopupMenuItem<_RecommendationSort>(
                      value: _RecommendationSort.mostMatched,
                      height: 42,
                      child: Row(
                        children: [
                          Icon(
                            Icons.checklist_rounded,
                            size: 17,
                            color: _sortMode == _RecommendationSort.mostMatched
                                ? const Color(0xFF0E6E4E)
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Bahan Terbanyak',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight:
                                  _sortMode == _RecommendationSort.mostMatched
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                              color:
                                  _sortMode == _RecommendationSort.mostMatched
                                      ? const Color(0xFF0E6E4E)
                                      : const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<_RecommendationSort>(
                      value: _RecommendationSort.lowestCalories,
                      height: 42,
                      child: Row(
                        children: [
                          Icon(
                            Icons.arrow_downward_rounded,
                            size: 17,
                            color:
                                _sortMode == _RecommendationSort.lowestCalories
                                    ? const Color(0xFF0E6E4E)
                                    : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Kalori Terkecil',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight: _sortMode ==
                                      _RecommendationSort.lowestCalories
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _sortMode ==
                                      _RecommendationSort.lowestCalories
                                  ? const Color(0xFF0E6E4E)
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<_RecommendationSort>(
                      value: _RecommendationSort.highestCalories,
                      height: 42,
                      child: Row(
                        children: [
                          Icon(
                            Icons.arrow_upward_rounded,
                            size: 17,
                            color: _sortMode ==
                                    _RecommendationSort.highestCalories
                                ? const Color(0xFF0E6E4E)
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Kalori Terbesar',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight: _sortMode ==
                                      _RecommendationSort.highestCalories
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _sortMode ==
                                      _RecommendationSort.highestCalories
                                  ? const Color(0xFF0E6E4E)
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          size: 14,
                          color: Color(0xFF0E6E4E),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _sortLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0E6E4E),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: Color(0xFF64748B),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final r in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: GestureDetector(
                onTap: () => _openGuide(r.id),
                child: RecommendationCard(
                  title: r.title,
                  matchedWith: r.matchedNames.map(titleCase).join(', '),
                  imageUrl: r.imageUrl,
                  calories: caloriesPerPortion(r.kalori, r.beratG),
                  isDiet: personalBudget != null
                      ? isDietPortion(
                          caloriesPerPortion(r.kalori, r.beratG),
                          personalBudget,
                        )
                      : null,
                  matchPercent: r.percent,
                  stepsCount: r.totalSteps,
                  bookmarked: BookmarkService.instance.isRecipeBookmarked(r.id),
                  onBookmarkTap: () =>
                      toggleRecipeBookmark(context, r.toSummary()),
                  onCookTap: () => _showCookingModal(r),
                ),
              ),
            ),
        ];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final recipes = ref.watch(recommendationsProvider);
    final dietCategory = ref.watch(userDietCategoryProvider);
    final profile = ref.watch(profileProvider).value;
    final personalBudget = profile?.mealCalorieBudget;
    final ingredients = query.names;

    return ListenableBuilder(
      listenable: BookmarkService.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xFFFAFCFA),
        body: AppPageBackground(
          child: Column(
            children: [
              _buildTopBar(),
              Container(
                decoration: const BoxDecoration(
                  color: Colors.transparent,
                border: Border(
                  bottom: BorderSide(
                    color: Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeadlineRow(ingredients.length),
                  if (ingredients.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _buildIngredientsChips(ingredients),
                  ],
                ],
              ),
            ),
            Expanded(
              child: AppRefresh(
                onRefresh: _handleRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  children: [
                    if (personalBudget != null && ingredients.isNotEmpty) ...[
                      _buildDietProfileBanner(
                        dietCategory,
                        personalBudget,
                        profile,
                      ),
                      const SizedBox(height: 14),
                    ],
                    ..._buildResults(query, recipes, personalBudget),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  String get _sortLabel {
    switch (_sortMode) {
      case _RecommendationSort.mostMatched:
        return 'Bahan Terbanyak';
      case _RecommendationSort.lowestCalories:
        return 'Kalori Terkecil';
      case _RecommendationSort.highestCalories:
        return 'Kalori Terbesar';
    }
  }

  Widget _buildDietProfileBanner(
    String? dietCategory,
    int budget,
    UserProfile? profile,
  ) {
    if (profile == null || profile.bmi == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: Color(0xFF084E38),
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Filter Diet',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Text(
                  dietCategory ?? 'Maintenance',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF084E38),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 1,
            color: const Color(0xFFD1FAE5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Batas Kalori',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF059669),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '≤ $budget kkal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF064E3B),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BMI',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF059669),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.bmi!.toStringAsFixed(1),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF064E3B),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TDEE',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF059669),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profile.tdee?.round() ?? '-'} kkal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF064E3B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return AppBrandTopBar(
      onRefresh: _handleRefresh,
      onProfileTap: _openProfile,
      onLogoTap: widget.onHomeTap ??
          () => Navigator.of(context).popUntil((route) => route.isFirst),
    );
  }

  Widget _buildHeadlineRow(int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Rekomendasi untukmu',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Berdasarkan bahan pilihanmu',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFE8FAF0),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFA7F3D0),
                  width: 1.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C084E38),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF084E38),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$count Bahan',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF084E38),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIngredientsChips(List<String> ingredients) {
    return SizedBox(
      height: 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            key: const ValueKey('add_ingredient_chip_button'),
            onTap: widget.onAddIngredients,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 16, color: Color(0xFF084E38)),
                  SizedBox(width: 4),
                  Text(
                    'Tambah',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF084E38),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 1.5,
            height: 22,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          Expanded(
            child: ClipRect(
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.transparent,
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [0.0, 0.04, 0.94, 1.0],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  clipBehavior: Clip.hardEdge,
                  padding: const EdgeInsets.only(left: 10, right: 14),
                  itemCount: ingredients.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final name = ingredients[index];
                    final isRed = _toggledRedIngredients.contains(name);
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4, right: 6),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onTap: () => _toggleIngredientColor(name),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isRed
                                      ? const Color(0xFFFEE2E2)
                                      : const Color(0xFFE2EBF8),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isRed
                                        ? const Color(0xFFEF4444)
                                        : Colors.transparent,
                                    width: 1.2,
                                  ),
                                ),
                                child: Text(
                                  name,
                                  style: TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isRed
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                            ),
                      Positioned(
                        top: -5,
                        right: -5,
                        child: GestureDetector(
                          onTap: () => _removeIngredient(index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: isRed
                                  ? const Color(0xFFEF4444)
                                  : const Color(0xFF94A3B8),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.6,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x28000000),
                                  blurRadius: 3,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.close_rounded,
                                size: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ],
      ),
    );
  }
}

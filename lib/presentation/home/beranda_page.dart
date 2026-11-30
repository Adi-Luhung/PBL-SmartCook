import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/bookmark_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/nutrition.dart';
import '../../core/utils/text_utils.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_refresh.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/models.dart';
import '../../providers/app_providers.dart';
import '../common/actions.dart';
import '../recipe/recipe_detail_loader.dart';
import 'widgets/home_recipe_list_item.dart';

class _HomeItem {
  const _HomeItem({
    required this.summary,
    required this.subtitle,
    required this.calories,
  });

  final RecipeSummary summary;
  final String subtitle;
  final int calories;
}

class BerandaPage extends ConsumerWidget {
  const BerandaPage({
    super.key,
    required this.onNavigate,
    required this.onSearchRecipes,
  });

  final ValueChanged<int> onNavigate;
  final ValueChanged<String> onSearchRecipes;

  Future<void> _handleRefresh(WidgetRef ref) async {
    ref.invalidate(featuredRecipesProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(recommendationsProvider);
    try {
      await Future.wait([
        ref.read(featuredRecipesProvider.future),
        ref.read(profileProvider.future),
        BookmarkService.instance.loadFromServer(),
      ]);
    } catch (_) {
      rethrow;
    }
  }

  void _openRecipeDetail(BuildContext context, int recipeId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailLoader(recipeId: recipeId)),
    );
  }

  Widget _buildTopBar(WidgetRef ref) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                  children: [
                    TextSpan(
                      text: 'Smart',
                      style: TextStyle(color: Color(0xFF0F172A)),
                    ),
                    TextSpan(
                      text: 'Cook',
                      style: TextStyle(color: Color(0xFF084E38)),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppWebRefreshButton(onRefresh: () => _handleRefresh(ref)),
                  InkWell(
                    onTap: () => onNavigate(3),
                    borderRadius: BorderRadius.circular(20),
                    child: const Tooltip(
                      message: 'Profil',
                      child: ProfileAvatar(radius: 18, iconSize: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<RecipeMatch> matches =
        ref.watch(recommendationsProvider).value ?? const <RecipeMatch>[];
    final query = ref.watch(searchQueryProvider);
    final featured = ref.watch(featuredRecipesProvider);
    final profile = ref.watch(profileProvider).value;
    final personalBudget = profile?.mealCalorieBudget;
    final firstIng = query.names.isNotEmpty
        ? query.names.first.trim().toLowerCase()
        : null;

    final List<_HomeItem> rawItems;
    if (matches.isNotEmpty) {
      final sortedMatches = List<RecipeMatch>.from(matches)
        ..sort((a, b) {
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
          return caloriesPerPortion(a.kalori, a.beratG).compareTo(
            caloriesPerPortion(b.kalori, b.beratG),
          );
        });
      rawItems = sortedMatches
          .map(
            (r) => _HomeItem(
              summary: r.toSummary(),
              subtitle:
                  'Cocok untuk ${r.matchedNames.take(3).map(titleCase).join(', ')}',
              calories: caloriesPerPortion(r.kalori, r.beratG),
            ),
          )
          .toList();
    } else {
      rawItems = (featured.value ?? const <RecipeSummary>[])
          .map(
            (r) => _HomeItem(
              summary: r,
              subtitle: r.category == null
                  ? '${r.totalIngredients} bahan'
                  : 'Kategori ${titleCase(r.category!)}',
              calories: caloriesPerPortion(r.kalori, r.beratG),
            ),
          )
          .toList();
    }

    final List<_HomeItem> items;
    if (personalBudget != null) {
      final calorieMatched = rawItems
          .where((item) => item.calories > 0 && item.calories <= personalBudget)
          .toList();
      if (matches.isEmpty) {
        calorieMatched.sort((a, b) => a.calories.compareTo(b.calories));
      }
      items = (calorieMatched.isNotEmpty ? calorieMatched : rawItems)
          .take(5)
          .toList();
    } else {
      items = rawItems.take(5).toList();
    }

    return ListenableBuilder(
      listenable: BookmarkService.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FC),
          body: Column(
            children: [
              _buildTopBar(ref),
              Expanded(
                child: AppRefresh(
                  onRefresh: () => _handleRefresh(ref),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                    const Text(
                      'Halo, Mau Masak Apa?',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Temukan inspirasi lezat dari stok bahan yang ada.',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13.5,
                        color: Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Cari Resep Makanan',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SearchCard(onSearch: onSearchRecipes),
                    const SizedBox(height: 20),
                    _HighlightCard(onTap: () => onNavigate(2)),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Rekomendasi Masakan',
                                style: AppTextStyles.h2,
                              ),
                              if (personalBudget != null) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: const Color(0xFFBFDBFE),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.local_fire_department_rounded,
                                        size: 13,
                                        color: Color(0xFF2563EB),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Sesuai kebutuhan ≤ $personalBudget kkal/porsi',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: AppTextStyles.fontFamily,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF1E40AF),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => onNavigate(1),
                          child: Row(
                            children: [
                              Text(
                                'Lihat Semua',
                                style: AppTextStyles.label.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (items.isEmpty && featured.isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Belum ada resep yang bisa ditampilkan. Periksa koneksi internetmu.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMuted,
                        ),
                      )
                    else
                      ...items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: HomeRecipeListItem(
                            title: item.summary.title,
                            subtitle: item.subtitle,
                            calories: item.calories,
                            imageUrl: item.summary.imageUrl,
                            bookmarked: BookmarkService.instance
                                .isRecipeBookmarked(item.summary.id),
                            onBookmarkTap: () =>
                                toggleRecipeBookmark(context, item.summary),
                            onTap: () =>
                                _openRecipeDetail(context, item.summary.id),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    AppButton(
                      label: 'Jelajahi Semua Resep Masakan',
                      onPressed: () => onNavigate(1),
                    ),
                  ],
                ),
              ),
            ),
            ],
          ),
        );
      },
    );
  }
}

class _SearchCard extends StatefulWidget {
  const _SearchCard({required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  State<_SearchCard> createState() => _SearchCardState();
}

class _SearchCardState extends State<_SearchCard> {
  final TextEditingController _searchController = TextEditingController();

  void _submitSearch() {
    final searchKeyword = _searchController.text.trim();
    if (searchKeyword.isEmpty) return;
    widget.onSearch(searchKeyword);
    _searchController.clear();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.2,
        ),
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _searchController,
        builder: (context, value, _) {
          final query = value.text;
          return TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submitSearch(),
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              color: Color(0xFF1E293B),
            ),
            decoration: InputDecoration(
              hintText: 'Cari soto ayam, rendang, telur',
              hintStyle: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13.5,
                color: Color(0xFF94A3B8),
              ),
              prefixIcon: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Icon(
                  Icons.search,
                  size: 22,
                  color: Color(0xFF0D684A),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 48,
                minHeight: 48,
              ),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: Color(0xFF94A3B8),
                      ),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8FAF0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFC7F3DB),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Masak dari Bahan yang Ada',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Punya telur, tahu, atau bahan lainnya?',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF084E38),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 11,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Pilih Bahan',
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
}

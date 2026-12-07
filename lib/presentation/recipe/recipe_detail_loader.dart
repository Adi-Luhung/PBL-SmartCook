import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/utils/nutrition.dart';
import '../../core/utils/text_utils.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_page_background.dart';
import '../../data/models.dart';
import '../../providers/app_providers.dart';
import '../explore/detail_resep_page.dart';

class RecipeDetailLoader extends ConsumerWidget {
  const RecipeDetailLoader({super.key, required this.recipeId});

  final int recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(recipeDetailProvider(recipeId));
    final budget = ref.watch(mealBudgetProvider);

    return detail.when(
      loading: () => Scaffold(
        backgroundColor: const Color(0xFFFAFCFA),
        extendBodyBehindAppBar: true,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: const AppPageBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: const Color(0xFFFAFCFA),
        extendBodyBehindAppBar: true,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: AppPageBackground(
          child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Gagal memuat resep.', style: AppTextStyles.bodyMuted),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Coba Lagi',
                  fullWidth: false,
                  onPressed: () =>
                      ref.invalidate(recipeDetailProvider(recipeId)),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
      data: (r) {
        final calories = caloriesPerPortion(r.kalori, r.beratG);
        final reviews =
            ref.watch(recipeReviewsProvider(recipeId)).value ?? const [];
        final rating = reviews.isNotEmpty
            ? (reviews.map((e) => e.rating).reduce((a, b) => a + b) /
                  reviews.length)
            : 0.0;
        return DetailResepPage(
          title: r.title,
          imageUrl: r.imageUrl,
          calories: calories,
          portions: estimatePortions(r.beratG),
          isDiet: isDietPortion(calories, budget) ?? false,
          showReviews: true,
          reviews: reviews,
          rating: rating,
          reviewCount: reviews.length,
          recipeId: recipeId,
          ingredientList: r.ingredients.map(titleCase).toList(),
          ingredientQuantities: {
            for (final e in r.quantities.entries) titleCase(e.key): e.value,
          },
          stepList: [
            for (final step in r.steps) {'title': '', 'description': step},
          ],
          extraContent: _DbExtras(detail: r),
        );
      },
    );
  }
}

class _DbExtras extends StatelessWidget {
  const _DbExtras({required this.detail});

  final RecipeDetail detail;

  @override
  Widget build(BuildContext context) {
    if (detail.kalori == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Perkiraan Gizi',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Estimasi kandungan nutrisi berdasarkan bahan resep',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 10),
        _NutritionCard(detail: detail),
      ],
    );
  }
}

class _NutritionCard extends StatefulWidget {
  const _NutritionCard({required this.detail});

  final RecipeDetail detail;

  @override
  State<_NutritionCard> createState() => _NutritionCardState();
}

class _NutritionCardState extends State<_NutritionCard> {
  bool _showPerPortion = true;

  static String _n(double v) => v.round().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => '.',
      );

  Widget _buildNutrientTile({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String value,
    required String unit,
    required String label,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(height: 6),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kalori = widget.detail.kalori!;
    final berat = widget.detail.beratG;
    final portions = estimatePortions(berat);
    final kkalPer100g = (berat != null && berat > 0)
        ? ((kalori * 100) / berat).round()
        : null;

    final String protVal;
    final String karboVal;
    final String lemakVal;

    if (portions <= 1 || _showPerPortion) {
      protVal = widget.detail.proteinG != null
          ? (widget.detail.proteinG! / portions)
              .toStringAsFixed(1)
              .replaceAll('.0', '')
          : '-';
      karboVal = widget.detail.karboG != null
          ? (widget.detail.karboG! / portions)
              .toStringAsFixed(1)
              .replaceAll('.0', '')
          : '-';
      lemakVal = widget.detail.lemakG != null
          ? (widget.detail.lemakG! / portions)
              .toStringAsFixed(1)
              .replaceAll('.0', '')
          : '-';
    } else {
      protVal =
          widget.detail.proteinG != null ? _n(widget.detail.proteinG!) : '-';
      karboVal = widget.detail.karboG != null ? _n(widget.detail.karboG!) : '-';
      lemakVal = widget.detail.lemakG != null ? _n(widget.detail.lemakG!) : '-';
    }

    return Container(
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.pie_chart_outline_rounded,
                    size: 18,
                    color: Color(0xFF084E38),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Informasi Nutrisi',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              if (portions > 1)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _showPerPortion = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _showPerPortion
                                ? const Color(0xFF084E38)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Per Porsi',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _showPerPortion
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _showPerPortion = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: !_showPerPortion
                                ? const Color(0xFF084E38)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Total Resep',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: !_showPerPortion
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '1 Porsi',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF084E38),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildNutrientTile(
                icon: Icons.bolt_rounded,
                iconColor: const Color(0xFFEA580C),
                bgColor: const Color(0xFFFFF7ED),
                borderColor: const Color(0xFFFFEDD5),
                value: kkalPer100g != null ? '$kkalPer100g' : '-',
                unit: 'kkal',
                label: 'Kkal/100g',
              ),
              const SizedBox(width: 8),
              _buildNutrientTile(
                icon: Icons.fitness_center_rounded,
                iconColor: const Color(0xFF16A34A),
                bgColor: const Color(0xFFF0FDF4),
                borderColor: const Color(0xFFDCFCE7),
                value: protVal,
                unit: 'g',
                label: 'Protein',
              ),
              const SizedBox(width: 8),
              _buildNutrientTile(
                icon: Icons.grain_rounded,
                iconColor: const Color(0xFFCA8A04),
                bgColor: const Color(0xFFFEFCE8),
                borderColor: const Color(0xFFFEF08A),
                value: karboVal,
                unit: 'g',
                label: 'Karbo',
              ),
              const SizedBox(width: 8),
              _buildNutrientTile(
                icon: Icons.water_drop_rounded,
                iconColor: const Color(0xFF0284C7),
                bgColor: const Color(0xFFF0F9FF),
                borderColor: const Color(0xFFE0F2FE),
                value: lemakVal,
                unit: 'g',
                label: 'Lemak',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.scale_rounded,
                  size: 16,
                  color: Color(0xFF084E38),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    (portions <= 1 || _showPerPortion)
                        ? 'Sajian 1 porsi (${berat != null ? 'berat bahan ≈ ${_n(berat / portions)} g' : '-'}) • ${caloriesPerPortion(kalori, berat)} kkal/porsi'
                        : 'Estimasi total resep untuk $portions porsi (${_n(kalori)} kkal • total berat ≈ ${berat != null ? '${_n(berat)} g' : '-'})',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/ingredient_service.dart';
import '../../core/services/ml_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ingredient_classifier.dart';
import '../../core/utils/text_utils.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/app_notification.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_refresh.dart';
import '../../core/widgets/app_brand_top_bar.dart';
import '../../data/models.dart';
import '../../providers/app_providers.dart';
import 'widgets/confirm_search_dialog.dart';
import 'widgets/ingredient_autocomplete_input.dart';

class _IngredientItem {
  const _IngredientItem({
    required this.name,
    required this.assetPath,
    required this.icon,
    this.imageUrl,
  });

  final String name;
  final String assetPath;
  final IconData icon;
  final String? imageUrl;
}

const List<String> _categoryNames = [
  'Protein dan Lauk',
  'Sayuran Segar',
  'Bumbu Dapur',
  'Karbohidrat',
];

const Map<String, IconData> _categoryIcons = {
  'Protein dan Lauk': Icons.set_meal_outlined,
  'Sayuran Segar': Icons.eco_outlined,
  'Bumbu Dapur': Icons.spa_outlined,
  'Karbohidrat': Icons.rice_bowl_outlined,
};

const Map<String, String> _knownAssets = {
  'telur': 'telur_ayam.jpg',
  'tahu': 'tahu_putih.jpg',
  'tempe': 'tempe.jpg',
  'ayam': 'daging_ayam.jpg',
  'kangkung': 'kangkung.jpg',
  'bayam': 'bayam.jpg',
  'bawang merah': 'bawang_merah.jpg',
  'bawang putih': 'bawang_putih.jpg',
  'cabai rawit': 'cabai_rawit.jpg',
  'wortel': 'wortel.jpg',
  'tomat': 'tomat.jpg',
};

const Map<String, List<_IngredientItem>> _fallbackIngredientsByCategory = {
  'Protein dan Lauk': [
    _IngredientItem(
      name: 'Telur Ayam',
      assetPath: 'assets/images/ingredients/telur_ayam.jpg',
      icon: Icons.egg_outlined,
    ),
    _IngredientItem(
      name: 'Tahu Putih',
      assetPath: 'assets/images/ingredients/tahu_putih.jpg',
      icon: Icons.lunch_dining_outlined,
    ),
    _IngredientItem(
      name: 'Tempe',
      assetPath: 'assets/images/ingredients/tempe.jpg',
      icon: Icons.breakfast_dining_outlined,
    ),
    _IngredientItem(
      name: 'Daging Ayam',
      assetPath: 'assets/images/ingredients/daging_ayam.jpg',
      icon: Icons.set_meal_outlined,
    ),
    _IngredientItem(
      name: 'Daging Sapi',
      assetPath: 'assets/images/ingredients/daging_sapi.jpg',
      icon: Icons.kebab_dining_outlined,
    ),
    _IngredientItem(
      name: 'Ikan',
      assetPath: 'assets/images/ingredients/ikan.jpg',
      icon: Icons.set_meal_outlined,
    ),
    _IngredientItem(
      name: 'Udang',
      assetPath: 'assets/images/ingredients/udang.jpg',
      icon: Icons.set_meal_outlined,
    ),
  ],
  'Sayuran Segar': [
    _IngredientItem(
      name: 'Kangkung',
      assetPath: 'assets/images/ingredients/kangkung.jpg',
      icon: Icons.eco_outlined,
    ),
    _IngredientItem(
      name: 'Bayam Hijau',
      assetPath: 'assets/images/ingredients/bayam.jpg',
      icon: Icons.eco_outlined,
    ),
    _IngredientItem(
      name: 'Wortel',
      assetPath: 'assets/images/ingredients/wortel.jpg',
      icon: Icons.spa_outlined,
    ),
    _IngredientItem(
      name: 'Tomat',
      assetPath: 'assets/images/ingredients/tomat.jpg',
      icon: Icons.circle_outlined,
    ),
    _IngredientItem(
      name: 'Brokoli',
      assetPath: 'assets/images/ingredients/brokoli.jpg',
      icon: Icons.eco_outlined,
    ),
    _IngredientItem(
      name: 'Kubis',
      assetPath: 'assets/images/ingredients/kubis.jpg',
      icon: Icons.eco_outlined,
    ),
  ],
  'Bumbu Dapur': [
    _IngredientItem(
      name: 'Bawang Merah',
      assetPath: 'assets/images/ingredients/bawang_merah.jpg',
      icon: Icons.circle_outlined,
    ),
    _IngredientItem(
      name: 'Cabai Rawit',
      assetPath: 'assets/images/ingredients/cabai_rawit.jpg',
      icon: Icons.local_fire_department_outlined,
    ),
    _IngredientItem(
      name: 'Bawang Putih',
      assetPath: 'assets/images/ingredients/bawang_putih.jpg',
      icon: Icons.circle_outlined,
    ),
    _IngredientItem(
      name: 'Garam & Merica',
      assetPath: 'assets/images/ingredients/garam_merica.jpg',
      icon: Icons.grain_outlined,
    ),
    _IngredientItem(
      name: 'Kunyit',
      assetPath: 'assets/images/ingredients/kunyit.jpg',
      icon: Icons.spa_outlined,
    ),
    _IngredientItem(
      name: 'Jahe',
      assetPath: 'assets/images/ingredients/jahe.jpg',
      icon: Icons.spa_outlined,
    ),
  ],
  'Karbohidrat': [
    _IngredientItem(
      name: 'Beras / Nasi',
      assetPath: 'assets/images/ingredients/beras.jpg',
      icon: Icons.rice_bowl_outlined,
    ),
    _IngredientItem(
      name: 'Kentang',
      assetPath: 'assets/images/ingredients/kentang.jpg',
      icon: Icons.circle_outlined,
    ),
    _IngredientItem(
      name: 'Jagung',
      assetPath: 'assets/images/ingredients/jagung.jpg',
      icon: Icons.grain_outlined,
    ),
    _IngredientItem(
      name: 'Mie',
      assetPath: 'assets/images/ingredients/mie.jpg',
      icon: Icons.ramen_dining_outlined,
    ),
    _IngredientItem(
      name: 'Ubi',
      assetPath: 'assets/images/ingredients/ubi.jpg',
      icon: Icons.spa_outlined,
    ),
    _IngredientItem(
      name: 'Roti',
      assetPath: 'assets/images/ingredients/roti.jpg',
      icon: Icons.bakery_dining_outlined,
    ),
  ],
};

String _normalizeCategory(String category) {
  final lower = category.toLowerCase();
  if (lower.contains('protein') ||
      lower.contains('lauk') ||
      lower.contains('daging') ||
      lower.contains('ikan') ||
      lower.contains('ayam') ||
      lower.contains('telur')) {
    return 'Protein dan Lauk';
  }
  if (lower.contains('sayur') || lower.contains('buah')) {
    return 'Sayuran Segar';
  }
  if (lower.contains('bumbu') ||
      lower.contains('rempah') ||
      lower.contains('saus') ||
      lower.contains('penyedap') ||
      lower.contains('minyak') ||
      lower.contains('dasar')) {
    return 'Bumbu Dapur';
  }
  if (lower.contains('karbo') ||
      lower.contains('tepung') ||
      lower.contains('beras') ||
      lower.contains('nasi') ||
      lower.contains('mie') ||
      lower.contains('kentang') ||
      lower.contains('ubi')) {
    return 'Karbohidrat';
  }
  return 'Bumbu Dapur';
}

Map<String, List<_IngredientItem>> _mapCatalogToCategories(
  List<CatalogIngredient> catalog,
) {
  final Map<String, List<_IngredientItem>> result = {
    'Protein dan Lauk': [],
    'Sayuran Segar': [],
    'Bumbu Dapur': [],
    'Karbohidrat': [],
  };

  for (final item in catalog) {
    final targetCategory = _normalizeCategory(item.category);
    final asset = _knownAssets[item.name];
    result[targetCategory]?.add(
      _IngredientItem(
        name: titleCase(item.name),
        assetPath:
            'assets/images/ingredients/${asset ?? '${item.name.replaceAll(' ', '_')}.jpg'}',
        icon: _categoryIcons[targetCategory] ?? Icons.restaurant_outlined,
        imageUrl: item.imageUrl,
      ),
    );
  }

  for (final category in _categoryNames) {
    if (result[category] == null || result[category]!.isEmpty) {
      result[category] = _fallbackIngredientsByCategory[category] ?? [];
    }
  }

  return result;
}

class InputBahanPage extends ConsumerStatefulWidget {
  const InputBahanPage({
    super.key,
    this.onSearchRecipes,
    this.onSearchRecipesWithIngredients,
    this.onBottomNavTap,
    this.onProfileTap,
    this.onHomeTap,
    this.showBottomNav = false,
  });

  final VoidCallback? onSearchRecipes;
  final ValueChanged<List<String>>? onSearchRecipesWithIngredients;
  final ValueChanged<int>? onBottomNavTap;
  final VoidCallback? onProfileTap;
  final VoidCallback? onHomeTap;
  final bool showBottomNav;

  @override
  ConsumerState<InputBahanPage> createState() => _InputBahanPageState();
}

class _InputBahanPageState extends ConsumerState<InputBahanPage> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selected = {};
  bool _searching = false;
  String _activeCategory = 'Protein dan Lauk';
  String _searchQuery = '';
  bool _isSelectedIngredientsExpanded = true;
  MlCategoryResult? _predictedCategory;
  bool _predictingCategory = false;
  Timer? _categoryDebounce;
  int _categorySeq = 0;

  @override
  void initState() {
    super.initState();
    _selected.clear();
    _selected.addAll(IngredientService.instance.selectedIngredients);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
    if (_selected.isNotEmpty) {
      _scheduleCategoryPrediction();
    }
  }

  @override
  void dispose() {
    _categoryDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _scheduleCategoryPrediction() {
    _categoryDebounce?.cancel();
    final seq = ++_categorySeq;
    if (_selected.isEmpty) {
      if (mounted) {
        setState(() {
          _predictedCategory = null;
          _predictingCategory = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _predictingCategory = true);
    }

    final ingredientsText = _selected.join(', ');
    _categoryDebounce = Timer(const Duration(milliseconds: 450), () async {
      final result = await ref.read(mlServiceProvider).predictCategory(
            title: '',
            ingredients: ingredientsText,
          );
      if (!mounted || seq != _categorySeq) return;
      setState(() {
        _predictedCategory = result;
        _predictingCategory = false;
      });
    });
  }

  Future<void> _handleRefresh() async {
    ref.invalidate(ingredientCatalogProvider);
    try {
      await ref.read(ingredientCatalogProvider.future);
    } catch (_) {}
  }

  void _toggleIngredient(String name) {
    setState(() {
      if (_selected.contains(name)) {
        _selected.remove(name);
      } else {
        _selected.add(name);
      }
      IngredientService.instance.setSelectedIngredients(_selected.toList());
    });
    _scheduleCategoryPrediction();
  }

  void _removeIngredient(String name) {
    setState(() {
      _selected.remove(name);
      IngredientService.instance.setSelectedIngredients(_selected.toList());
    });
    _scheduleCategoryPrediction();
  }

  void _clearAllSelected() {
    setState(() {
      _selected.clear();
      IngredientService.instance.setSelectedIngredients(_selected.toList());
    });
    _scheduleCategoryPrediction();
  }

  void _showNotification(String message, {bool isError = false}) {
    if (isError) {
      AppNotification.showError(context, message);
    } else {
      AppNotification.showInfo(context, message);
    }
  }

  Future<void> _addTyped([String? manualName]) async {
    final text = (manualName ?? _searchController.text).trim();
    if (text.isEmpty) return;
    try {
      final hit = await ref.read(recipeRepositoryProvider).findIngredient(text);
      if (!mounted) return;
      final name = hit != null ? titleCase(hit.name) : titleCase(text);
      if (_selected.contains(name)) {
        _showNotification('$name sudah ada di daftar bahan terpilih.');
        return;
      }
      setState(() {
        _selected.add(name);
        IngredientService.instance.setSelectedIngredients(_selected.toList());
      });
      _scheduleCategoryPrediction();
      _searchController.clear();
      _showNotification('Ditambahkan: $name');
    } catch (_) {
      final name = titleCase(text);
      if (_selected.contains(name)) {
        _showNotification('$name sudah ada di daftar bahan terpilih.');
        return;
      }
      setState(() {
        _selected.add(name);
        IngredientService.instance.setSelectedIngredients(_selected.toList());
      });
      _scheduleCategoryPrediction();
      _searchController.clear();
      _showNotification('Ditambahkan: $name');
    }
  }

  Future<void> _search() async {
    if (_selected.isEmpty) {
      _showNotification('Pilih minimal satu bahan dulu.', isError: true);
      return;
    }
    setState(() => _searching = true);
    try {
      final names = _selected.toList();
      final hits = await ref
          .read(recipeRepositoryProvider)
          .resolveIngredients(names);
      if (!mounted) return;
      if (hits.isEmpty) {
        _showNotification('Bahan yang dipilih belum dikenali.', isError: true);
        return;
      }
      final detected = (_predictedCategory != null &&
              _predictedCategory!.confidence >= 60.0)
          ? _predictedCategory!.predictedCategory
          : null;
      ref.read(searchQueryProvider.notifier).set(
        SearchQuery(
          names: names,
          ids: hits.map((h) => h.id).toList(),
          canonical: hits.map((h) => h.name).toList(),
          detectedCategory: detected,
        ),
      );
      if (widget.onSearchRecipesWithIngredients != null) {
        widget.onSearchRecipesWithIngredients!(names);
      } else {
        widget.onSearchRecipes?.call();
      }
    } catch (_) {
      if (mounted) {
        _showNotification('Gagal mencari resep. Periksa koneksi.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _showSearchConfirmation() {
    if (_selected.isEmpty) {
      _showNotification('Pilih minimal satu bahan dulu.', isError: true);
      return;
    }
    if (!hasMainIngredient(_selected)) {
      _showNotification(
        'Tambahkan minimal satu bahan utama, tidak hanya bumbu.',
        isError: true,
      );
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => ConfirmSearchDialog(
        selectedCount: _selected.length,
        onConfirmSearch: _search,
        onAddMore: () {},
      ),
    );
  }

  void _openProfile() {
    if (widget.onProfileTap != null) {
      widget.onProfileTap!();
    }
  }

  Widget _buildTopBar() {
    return AppBrandTopBar(
      onRefresh: _handleRefresh,
      onProfileTap: _openProfile,
      onLogoTap: widget.onHomeTap ?? () => widget.onBottomNavTap?.call(0),
    );
  }

  Widget _buildHeader({bool compact = false}) {
    if (compact) {
      return const Text(
        'Bahan dan Masakan',
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF111827),
          letterSpacing: -0.2,
        ),
      );
    }
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bahan dan Masakan',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
            letterSpacing: -0.3,
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Pilih bahan makanan yang tersedia, kami temukan resep lezat untukmu.',
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12.5,
            color: Color(0xFF6B7280),
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(
    List<IngredientSuggestion> suggestions, {
    bool isLoading = false,
  }) {
    return IngredientAutocompleteInput(
      controller: _searchController,
      allIngredients: suggestions,
      selectedIngredients: _selected,
      isLoading: isLoading,
      onIngredientSelected: (name) {
        final wasSelected = _selected.contains(name);
        _toggleIngredient(name);
        _showNotification(
          wasSelected ? 'Dihapus: $name' : 'Ditambahkan: $name',
        );
      },
      onManualAdd: (typed) => _addTyped(typed),
    );
  }

  Widget _buildSelectedIngredientsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(
              () => _isSelectedIngredientsExpanded =
                  !_isSelectedIngredientsExpanded,
            ),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Flexible(
                          child: Text(
                            'BAHAN TERPILIH',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: Color(0xFF1E293B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_selected.length}',
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _isSelectedIngredientsExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    key: const ValueKey('selected_ingredients_dropdown_icon'),
                    color: const Color(0xFF6B7280),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_isSelectedIngredientsExpanded) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 75),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _selected.map((item) {
                      return Container(
                        padding: const EdgeInsets.only(
                          left: 10,
                          right: 6,
                          top: 4,
                          bottom: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFF00B074),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item,
                              style: const TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0E6E4E),
                              ),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              key: ValueKey('remove_selected_$item'),
                              onTap: () => _removeIngredient(item),
                              child: const Icon(
                                Icons.close,
                                size: 15,
                                color: Color(0xFF0E6E4E),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (_predictingCategory || _predictedCategory != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFA7F3D0),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      if (_predictingCategory)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF084E38),
                          ),
                        )
                      else
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: Color(0xFF084E38),
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _predictingCategory
                              ? 'Mendeteksi kategori masakan...'
                              : 'Kategori terdeteksi: Olahan ${titleCase(_predictedCategory!.predictedCategory)} (${_predictedCategory!.confidence.round()}%)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF065F46),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${_selected.length} bahan aktif dipilih',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11.5,
                        color: Color(0xFF9CA3AF),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: _clearAllSelected,
                    borderRadius: BorderRadius.circular(4),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 15,
                          color: Color(0xFF6B7280),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Hapus Semua',
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categoryNames.map((category) {
          final isSelected = _activeCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                setState(() {
                  _activeCategory = category;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF111827) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected
                      ? null
                      : Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : const Color(0xFF374151),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 48,
              color: Color(0xFF9CA3AF),
            ),
            const SizedBox(height: 12),
            const Text(
              'Bahan tidak ditemukan',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Coba kata kunci lain atau tekan Enter untuk menambah.'
                  : 'Tidak ada bahan dalam kategori ini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientsGrid(List<_IngredientItem> items) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      final item1 = items[i];
      final item2 = (i + 1 < items.length) ? items[i + 1] : null;

      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(child: _buildIngredientCard(item1)),
              const SizedBox(width: 10),
              Expanded(
                child: item2 != null
                    ? _buildIngredientCard(item2)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    return Column(children: rows);
  }

  Widget _buildIngredientCard(_IngredientItem item) {
    final isSelected = _selected.contains(item.name);

    return InkWell(
      onTap: () => _toggleIngredient(item.name),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF00B074)
                : const Color(0xFFE5E7EB),
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 105,
                    width: double.infinity,
                    child: (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                        ? Image.network(
                            item.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Image.asset(
                                  item.assetPath,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        color: const Color(0xFFF3F4F6),
                                        child: Center(
                                          child: Icon(
                                            item.icon,
                                            size: 40,
                                            color: const Color(0xFF9CA3AF),
                                          ),
                                        ),
                                      ),
                                ),
                          )
                        : Image.asset(
                            item.assetPath,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: const Color(0xFFF3F4F6),
                                child: Center(
                                  child: Icon(
                                    item.icon,
                                    size: 40,
                                    color: const Color(0xFF9CA3AF),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: isSelected
                        ? Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Color(0xFF00B074),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              size: 15,
                              color: Colors.white,
                            ),
                          )
                        : Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                                width: 1.5,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeasoningWarningBanner() {
    return Container(
      key: const ValueKey('seasoning_warning_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFDE68A),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: Color(0xFFD97706),
                ),
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tambahkan minimal satu bahan utama (misalnya ayam, telur, tahu, atau sayur), tidak hanya bumbu.',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF92400E),
                    height: 1.3,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _buildQuickAddChip('Ayam'),
              _buildQuickAddChip('Telur'),
              _buildQuickAddChip('Tahu'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAddChip(String name) {
    return InkWell(
      key: ValueKey('quick_add_${name.toLowerCase()}'),
      onTap: () => _toggleIngredient(name),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFFCD34D),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.add,
              size: 13,
              color: Color(0xFFB45309),
            ),
            const SizedBox(width: 3),
            Text(
              name,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomCta({required bool isSeasoningOnly}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isSeasoningOnly) ...[
            _buildSeasoningWarningBanner(),
            const SizedBox(height: 6),
          ],
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: (_searching || isSeasoningOnly)
                  ? null
                  : _showSearchConfirmation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF08543D),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE2E8F0),
                disabledForegroundColor: const Color(0xFF94A3B8),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _searching
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Cari Resep',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(ingredientCatalogProvider);
    final Map<String, List<_IngredientItem>> categoryMap = catalog.when(
      data: _mapCatalogToCategories,
      loading: () => _fallbackIngredientsByCategory,
      error: (_, _) => _fallbackIngredientsByCategory,
    );

    final allSuggestions = <IngredientSuggestion>[];
    if (catalog.hasValue && catalog.value != null) {
      for (final item in catalog.value!) {
        allSuggestions.add(
          IngredientSuggestion(
            name: titleCase(item.name),
            category: item.category,
            imageUrl: item.imageUrl,
          ),
        );
      }
    } else {
      for (final entry in _fallbackIngredientsByCategory.entries) {
        for (final item in entry.value) {
          allSuggestions.add(
            IngredientSuggestion(
              name: item.name,
              category: entry.key,
            ),
          );
        }
      }
    }

    final categoryByName = <String, String>{};
    for (final s in allSuggestions) {
      if (s.category != null) {
        categoryByName[normalizeIngredientName(s.name)] = s.category!;
      }
    }

    final isSeasoningOnly =
        _selected.isNotEmpty && !hasMainIngredient(_selected, categoryByName);

    final currentItems = categoryMap[_activeCategory] ?? [];
    final displayedItems = currentItems.where((item) {
      if (_searchQuery.isNotEmpty &&
          !item.name.toLowerCase().contains(_searchQuery)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFAFCFA),
      body: AppPageBackground(
        child: Column(
          children: [
            _buildTopBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                KeyedSubtree(
                  key: const ValueKey('header_section'),
                  child: _buildHeader(compact: _selected.isNotEmpty),
                ),
                if (_selected.isNotEmpty) ...[
                  const SizedBox(key: ValueKey('space_after_header_selected'), height: 6),
                  KeyedSubtree(
                    key: const ValueKey('selected_ingredients_section'),
                    child: _buildSelectedIngredientsCard(),
                  ),
                ],
                SizedBox(
                  key: const ValueKey('space_after_header'),
                  height: _selected.isNotEmpty ? 6 : 10,
                ),
                KeyedSubtree(
                  key: const ValueKey('search_bar_section'),
                  child: _buildSearchBar(
                    allSuggestions,
                    isLoading: catalog.isLoading,
                  ),
                ),
                const SizedBox(key: ValueKey('space_after_selected'), height: 6),
                KeyedSubtree(
                  key: const ValueKey('category_filter_section'),
                  child: _buildCategoryFilterRow(),
                ),
                const SizedBox(key: ValueKey('space_after_categories'), height: 6),
              ],
            ),
          ),
          Expanded(
            child: AppRefresh(
              onRefresh: _handleRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: [
                  if (catalog.isLoading)
                    const Padding(
                      key: ValueKey('catalog_loading'),
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (displayedItems.isEmpty)
                    KeyedSubtree(
                      key: const ValueKey('empty_state'),
                      child: _buildEmptyState(),
                    )
                  else
                    KeyedSubtree(
                      key: const ValueKey('ingredients_grid'),
                      child: _buildIngredientsGrid(displayedItems),
                    ),
                  const SizedBox(key: ValueKey('space_bottom'), height: 16),
                ],
              ),
            ),
          ),
          _buildBottomCta(isSeasoningOnly: isSeasoningOnly),
        ],
      ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? AppBottomNav(
              currentIndex: 2,
              onTap: (index) {
                if (widget.onBottomNavTap != null) {
                  widget.onBottomNavTap!(index);
                }
              },
            )
          : null,
    );
  }
}

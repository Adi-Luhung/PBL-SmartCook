import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/bookmark_service.dart';
import '../../core/services/cook_doc_service.dart';
import '../../core/services/ingredient_service.dart';
import '../../core/services/keep_screen_on_service.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_refresh.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/models.dart';
import '../../providers/app_providers.dart';
import '../auth/auth_page.dart';
import '../common/actions.dart';
import '../profile/profile_page.dart';
import '../recipe/recipe_review_card.dart';
import '../recipe/recipe_reviews_page.dart';
import 'cooking_rating_page.dart';

class DetailPanduanMasakPage extends ConsumerStatefulWidget {
  const DetailPanduanMasakPage({
    super.key,
    required this.title,
    this.imageUrl,
    this.imageAsset,
    this.calories = 0,
    this.portions = 1,
    this.isDiet = false,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.reviews = const [],
    this.ingredientList = const [],
    this.stepList = const [],
    this.userIngredients,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    this.weightPerPortionGrams,
    this.caloriesPer100g,
    this.ingredientQuantities,
    this.recipeId,
    this.showReviews = true,
  });

  final String title;
  final String? imageUrl;
  final String? imageAsset;
  final int calories;
  final int portions;
  final bool isDiet;
  final double rating;
  final int reviewCount;
  final List<RecipeReview> reviews;
  final List<String> ingredientList;
  final List<Map<String, String>> stepList;
  final List<String>? userIngredients;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int? weightPerPortionGrams;
  final int? caloriesPer100g;
  final Map<String, String>? ingredientQuantities;
  final int? recipeId;
  final bool showReviews;

  @override
  ConsumerState<DetailPanduanMasakPage> createState() =>
      _DetailPanduanMasakPageState();
}

class _DetailPanduanMasakPageState
    extends ConsumerState<DetailPanduanMasakPage>
    with WidgetsBindingObserver {
  final Set<String> _toggledAvailable = {};
  final Set<String> _toggledUnavailable = {};
  bool _showPerPortionNutrition = true;

  Future<void> _handleRefresh() async {
    final futures = <Future<dynamic>>[];
    if (widget.recipeId != null) {
      ref.invalidate(recipeReviewsProvider(widget.recipeId!));
      ref.invalidate(recipeDetailProvider(widget.recipeId!));
      futures.add(
        () async {
          try {
            await ref.read(recipeReviewsProvider(widget.recipeId!).future);
          } catch (_) {}
        }(),
      );
      futures.add(
        () async {
          try {
            await ref.read(recipeDetailProvider(widget.recipeId!).future);
          } catch (_) {}
        }(),
      );
    }
    futures.add(BookmarkService.instance.loadFromServer());
    await Future.wait(futures);
  }

  static String _n(double v) => v.round().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (m) => '.',
      );

  void _toggleIngredientAvailability(String ingredient) {
    final lower = ingredient.toLowerCase().trim();
    setState(() {
      if (_isAvailable(ingredient)) {
        _toggledAvailable.remove(lower);
        _toggledUnavailable.add(lower);
      } else {
        _toggledUnavailable.remove(lower);
        _toggledAvailable.add(lower);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    debugPrint('[KEEP_SCREEN_ON] Halaman dibuka');
    WidgetsBinding.instance.addObserver(this);
    // Aktifkan Keep Screen On setelah frame pertama selesai dirender
    // agar Activity Window Android sudah siap menerima FLAG_KEEP_SCREEN_ON.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        KeepScreenOnService.instance.enable(source: 'Halaman dibuka');
      }
    });
    IngredientService.instance.addListener(_onIngredientsChanged);
  }

  @override
  void dispose() {
    debugPrint('[KEEP_SCREEN_ON] Halaman ditutup');
    WidgetsBinding.instance.removeObserver(this);
    // Nonaktifkan Keep Screen On otomatis saat pengguna keluar dari halaman
    KeepScreenOnService.instance.disable(source: 'Halaman ditutup');
    IngredientService.instance.removeListener(_onIngredientsChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[KEEP_SCREEN_ON] Lifecycle berubah: $state');
    if (state == AppLifecycleState.resumed) {
      // Ketika aplikasi kembali ke foreground, pastikan wakelock aktif jika halaman ini sedang tampil
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
          if (isCurrent) {
            KeepScreenOnService.instance.enable(source: 'Aplikasi resumed');
          }
        }
      });
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      // Hanya nonaktifkan wakelock saat aplikasi benar-benar masuk ke background atau ditutup.
      // JANGAN nonaktifkan saat AppLifecycleState.inactive karena pada Android, inactive
      // dipicu saat transisi jendela / notifikasi tanpa meninggalkan aplikasi.
      KeepScreenOnService.instance.disable(source: 'Aplikasi $state');
    }
  }

  void _onIngredientsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  List<String> get _currentUserIngredients {
    if (widget.userIngredients != null && widget.userIngredients!.isNotEmpty) {
      return widget.userIngredients!;
    }
    return IngredientService.instance.selectedIngredients;
  }

  List<String> get _resolvedIngredients {
    if (widget.ingredientList.isNotEmpty) {
      return widget.ingredientList;
    }
    return const [
      '250g Dada Ayam Fillet',
      '3 siung Bawang Putih',
      '2 batang Daun Bawang',
      '1 buah Tomat Segar',
      '2 sdm Kecap Manis Kental',
      '1 sdm Kecap Asin Rendah Natrium',
      '1 sdt Minyak Wijen Murni',
      '1/2 sdt Merica & Garam Halus',
    ];
  }

  List<Map<String, String>> get _resolvedSteps {
    if (widget.stepList.isNotEmpty) {
      return widget.stepList;
    }
    return const [
      {
        'title': 'Persiapan & Marinasi',
        'description': 'Potong dadu dada ayam, lumuri dengan 1 sdm kecap asin, merica, dan sesendok teh minyak wijen. Diamkan 5 menit agar serat daging empuk dan bumbu meresap sempurna.',
      },
      {
        'title': 'Tumis Bumbu Aromatik',
        'description': 'Panaskan 1 sdm minyak di wajan anti lengket. Masukkan bawang putih cincang, tumis dengan api sedang hingga harum kekuningan dan tidak gosong.',
      },
      {
        'title': 'Pematangan Daging Ayam',
        'description': 'Masukkan potongan ayam yang telah dimarinasi ke wajan. Aduk cepat hingga seluruh permukaan ayam berubah warna pucat keemasan dan matang gurih merata.',
      },
      {
        'title': 'Karamelisasi Kecap & Daun Bawang',
        'description': 'Tuangkan kecap manis, irisan daun bawang, dan potongan tomat. Aduk merata di atas api sedang hingga saus mengental mengkilap melapisi setiap potongan ayam.',
      },
      {
        'title': 'Penyajian Hangat',
        'tag': 'Sajikan Langsung',
        'description': 'Angkat dari wajan dan sajikan selagi hangat mengepul bersama nasi putih pulen hangat atau quinoa sehat favorit keluarga. Selamat menikmati santapan buatan sendiri!',
      },
    ];
  }

  List<RecipeReview> get _resolvedReviews {
    if (widget.recipeId != null) {
      return ref.watch(recipeReviewsProvider(widget.recipeId!)).value ??
          widget.reviews;
    }
    return widget.reviews;
  }

  bool _isKnownMatch(String recipe, String user) {
    if (user.contains('ayam')) {
      if (recipe.contains('ayam')) return true;
    }
    if (user.contains('telur')) {
      if (recipe.contains('telur')) return true;
    }
    if (user.contains('tahu')) {
      if (recipe.contains('tahu')) return true;
    }
    if (user.contains('tempe')) {
      if (recipe.contains('tempe')) return true;
    }
    if (user.contains('bawang putih')) {
      if (recipe.contains('bawang putih')) return true;
    }
    if (user.contains('bawang merah')) {
      if (recipe.contains('bawang merah')) return true;
    }
    if (user.contains('daun bawang')) {
      if (recipe.contains('daun bawang') || recipe.contains('bawang daun')) {
        return true;
      }
    }
    if (user == 'bawang') {
      if (recipe.contains('bawang')) return true;
    }
    if (user.contains('cabai') || user.contains('cabe')) {
      if (recipe.contains('cabai') || recipe.contains('cabe')) return true;
    }
    if (user.contains('tomat')) {
      if (recipe.contains('tomat')) return true;
    }
    if (user.contains('wortel')) {
      if (recipe.contains('wortel')) return true;
    }
    if (user.contains('kangkung')) {
      if (recipe.contains('kangkung')) return true;
    }
    if (user.contains('bayam')) {
      if (recipe.contains('bayam')) return true;
    }
    if (user.contains('kecap manis')) {
      if (recipe.contains('kecap manis')) return true;
    }
    if (user.contains('kecap asin')) {
      if (recipe.contains('kecap asin')) return true;
    }
    if (user.contains('minyak wijen')) {
      if (recipe.contains('minyak wijen')) return true;
    }
    if (user.contains('minyak')) {
      if (recipe.contains('minyak') && !recipe.contains('minyak wijen')) {
        return true;
      }
    }
    if (user.contains('garam') ||
        user.contains('merica') ||
        user.contains('lada')) {
      if (recipe.contains('garam') ||
          recipe.contains('merica') ||
          recipe.contains('lada')) {
        return true;
      }
    }
    if (user.contains('saus tiram')) {
      if (recipe.contains('saus tiram')) return true;
    }
    if (user.contains('jahe')) {
      if (recipe.contains('jahe')) return true;
    }
    return false;
  }

  bool _isAvailable(String ingredientName) {
    final recipeLower = ingredientName.toLowerCase().trim();
    if (_toggledUnavailable.contains(recipeLower)) return false;
    if (_toggledAvailable.contains(recipeLower)) return true;

    final users = <String>{
      ..._currentUserIngredients.map((s) => s.toLowerCase().trim()),
      ...IngredientService.instance.selectedIngredients.map((s) => s.toLowerCase().trim()),
    };

    for (final userLower in users) {
      if (userLower.isEmpty) continue;
      if (recipeLower == userLower) return true;
      if (recipeLower.contains(userLower) || userLower.contains(recipeLower)) return true;

      final userWords = userLower.split(RegExp(r'\s+')).where((w) => w.length > 2);
      for (final word in userWords) {
        if (recipeLower.contains(word)) return true;
      }

      final recipeWords = recipeLower.split(RegExp(r'\s+')).where((w) => w.length > 2);
      for (final word in recipeWords) {
        if (userLower.contains(word)) return true;
      }

      if (_isKnownMatch(recipeLower, userLower)) return true;
    }
    return false;
  }

  bool _isSeasoning(String name) {
    final lower = name.toLowerCase();
    return lower.contains('kecap') ||
        lower.contains('saus') ||
        lower.contains('minyak') ||
        lower.contains('garam') ||
        lower.contains('merica') ||
        lower.contains('lada') ||
        lower.contains('gula') ||
        lower.contains('kaldu') ||
        lower.contains('wijen') ||
        lower.contains('rempah') ||
        lower.contains('cuka');
  }

  Future<void> _toggleBookmark() async {
    await toggleSavedRecipeBookmark(
      context,
      SavedRecipe(
        recipeId: widget.recipeId,
        name: widget.title,
        time: widget.recipeId != null
            ? '${_resolvedSteps.length} Langkah'
            : '${_resolvedSteps.length * 5} Menit',
        ingredients: '${_resolvedIngredients.length} Bahan',
        imageUrl: widget.imageUrl,
        imageAsset: widget.imageAsset,
        calories: widget.calories,
        isDiet: widget.isDiet,
        portions: widget.portions,
        ingredientList: _resolvedIngredients,
        stepList: _resolvedSteps,
      ),
    );
    if (mounted) setState(() {});
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.2),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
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
              const SizedBox(width: 12),
              const Text(
                'Detail Resep',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppWebRefreshButton(onRefresh: _handleRefresh),
              InkWell(
                onTap: () async {
                  KeepScreenOnService.instance.disable(source: 'Navigasi ke Profile');
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfilePage()),
                  );
                  if (mounted) {
                    KeepScreenOnService.instance.enable(source: 'Kembali dari Profile');
                  }
                },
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
    );
  }

  Widget _buildHeroCard() {
    return Container(
      height: 250,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.imageUrl != null)
            Image.network(
              widget.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  widget.imageAsset != null
                  ? Image.asset(widget.imageAsset!, fit: BoxFit.cover)
                  : Container(color: const Color(0xFF1E293B)),
            )
          else if (widget.imageAsset != null)
            Image.asset(widget.imageAsset!, fit: BoxFit.cover)
          else
            Container(color: const Color(0xFF1E293B)),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.85),
                ],
                stops: const [0.0, 0.40, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: widget.isDiet
                            ? const Color(0xFF059669).withValues(alpha: 0.90)
                            : const Color(0xFFD97706).withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.20),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.isDiet
                                ? Icons.eco_rounded
                                : Icons.restaurant_menu_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.isDiet ? 'Diet Sehat' : 'Non-Diet',
                            style: const TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.25,
                        shadows: [
                          Shadow(
                            color: Color(0x66000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.showReviews) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.20),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: Color(0xFFFBBF24),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${widget.rating}',
                              style: const TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              ' (${widget.reviewCount} ulasan)',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortionsAndCaloriesCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.restaurant_rounded,
                      size: 20,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${widget.portions}',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Porsi',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 36, color: const Color(0xFFF1F5F9)),
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 20,
                      color: Color(0xFFF97316),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.calories}',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'kkal / porsi',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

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

  Widget _buildNutritionCard() {
    final portions = widget.portions > 0 ? widget.portions : 1;
    final weight = widget.weightPerPortionGrams ?? 150;
    final proteinAkg = (widget.proteinGrams / 60.0).clamp(0.0, 1.0);
    final proteinPercent = (proteinAkg * 100).round();
    final kkalPer100g = widget.caloriesPer100g ??
        ((widget.calories > 0 && weight > 0)
            ? ((widget.calories * 100) / weight).round()
            : null);

    final String protVal;
    final String karboVal;
    final String lemakVal;

    if (portions <= 1 || _showPerPortionNutrition) {
      protVal = '${widget.proteinGrams}';
      karboVal = '${widget.carbsGrams}';
      lemakVal = '${widget.fatGrams}';
    } else {
      protVal = _n((widget.proteinGrams * portions).toDouble());
      karboVal = _n((widget.carbsGrams * portions).toDouble());
      lemakVal = _n((widget.fatGrams * portions).toDouble());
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
                        onTap: () => setState(() => _showPerPortionNutrition = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _showPerPortionNutrition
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
                              color: _showPerPortionNutrition
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _showPerPortionNutrition = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: !_showPerPortionNutrition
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
                              color: !_showPerPortionNutrition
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF084E38),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          proteinPercent >= 25
                              ? 'Tinggi Protein'
                              : 'Kebutuhan Protein',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$proteinPercent% AKG Harian',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF084E38),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: proteinAkg,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFE2E8F0),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF084E38),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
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
                    (portions <= 1 || _showPerPortionNutrition)
                        ? 'Berat sajian: ${weight}g per porsi (${widget.calories} kkal/porsi)'
                        : 'Estimasi total resep: $portions porsi (${_n((widget.calories * portions).toDouble())} kkal • berat total ≈ ${_n((weight * portions).toDouble())}g)',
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

  Widget _buildAvailabilitySummaryBanner(
    int availableCount,
    int unavailableCount,
    int totalCount,
    int percent,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFD1FAE5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF34D399).withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.kitchen_rounded,
              color: Color(0xFF065F46),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$availableCount dari $totalCount Bahan Tersedia',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF064E38),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  unavailableCount == 0
                      ? 'Semua bahan lengkap siap dimasak!'
                      : 'Sebagian bahan siap, $unavailableCount bumbu perlu disiapkan.',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF047857),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF064E38),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$percent% Siap',
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIngredientsSection() {
    final ingredients = _resolvedIngredients;
    final freshIngredients = ingredients
        .where((i) => !_isSeasoning(i))
        .toList();
    final seasonings = ingredients.where((i) => _isSeasoning(i)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Bahan Utama',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8FAF0),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0xFFA7F3D0),
                  width: 1.2,
                ),
              ),
              child: Text(
                '${ingredients.length} Bahan',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF084E38),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (freshIngredients.isNotEmpty) ...[
          const Text(
            'BAHAN SEGAR',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF059669),
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          ...freshIngredients.map((ing) => _buildIngredientItemRow(ing)),
          const SizedBox(height: 16),
        ],
        if (seasonings.isNotEmpty) ...[
          const Text(
            'BUMBU',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB45309),
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          ...seasonings.map((ing) => _buildIngredientItemRow(ing)),
        ],
      ],
    );
  }

  Widget _buildIngredientItemRow(String ingredient) {
    final available = _isAvailable(ingredient);
    final quantity = widget.ingredientQuantities?[ingredient];
    final note = quantity ?? '';

    return InkWell(
      onTap: () => _toggleIngredientAvailability(ingredient),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: available
                ? const Color(0xFFC7F3DB)
                : const Color(0xFFF1F5F9),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: available
                    ? const Color(0xFF10B981)
                    : const Color(0xFFEF4444),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ingredient,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      note,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        fontWeight: quantity != null
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: quantity != null
                            ? const Color(0xFF084E38)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: available
                    ? const Color(0xFFD1FAE5)
                    : const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                available ? 'Tersedia ✓' : 'Belum Tersedia ⏱',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: available
                      ? const Color(0xFF065F46)
                      : const Color(0xFF991B1B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepsSection() {
    final steps = _resolvedSteps;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Langkah Memasak',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${steps.length} Tahap',
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4338CA),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(steps.length, (index) {
          final step = steps[index];
          final tag = step['tag'];
          final hasTitle = (step['title'] ?? '').trim().isNotEmpty;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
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
                  crossAxisAlignment: hasTitle
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: Color(0xFF084E38),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        hasTitle ? step['title']! : (step['description'] ?? ''),
                        style: hasTitle
                            ? const TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              )
                            : const TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF334155),
                                height: 1.5,
                              ),
                      ),
                    ),
                    if (tag != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                  ],
                ),
                if (hasTitle) ...[
                  const SizedBox(height: 10),
                  Text(
                    step['description'] ?? '',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF475569),
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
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

  String _maskUsername(String name) {
    return RecipeReviewCard.maskUsername(name);
  }

  void _showReviewOptions({
    required BuildContext context,
    required WidgetRef ref,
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
                        title: widget.title,
                        isDiet: widget.isDiet,
                        calories: widget.calories,
                        portions: widget.portions,
                        imageAsset: widget.imageAsset,
                        imageUrl: widget.imageUrl,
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
                        'Ulasan dan rating kamu akan dihapus dari resep ini.',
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
                      widget.recipeId != null &&
                      review.docId != null &&
                      currentUserId != null) {
                    await ref
                        .read(recipeRepositoryProvider)
                        .deleteReview(review.docId!, currentUserId);
                    await CookDocService.instance.removeCookDoc(review.docId!);
                    ref.invalidate(recipeReviewsProvider(widget.recipeId!));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewsSection() {
    final currentUser = Supabase.instance.client.auth.currentUser;
    final currentUserId = currentUser?.id;

    final reviews = _resolvedReviews;
    final displayedReviews = reviews.take(3).toList();
    final effectiveCount = reviews.length;
    final effectiveRating = reviews.isNotEmpty
        ? (reviews.map((e) => e.rating).reduce((a, b) => a + b) /
            reviews.length)
        : (widget.rating > 0 ? widget.rating : 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Penilaian Resep Masakan',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Pendapat pengguna yang telah memasak resep ini',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                    size: 15,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${effectiveRating.toStringAsFixed(1)} ($effectiveCount)',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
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
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: effectiveRating.toStringAsFixed(1),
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
                          index < effectiveRating.round()
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 18,
                          color: const Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Berdasarkan $effectiveCount ulasan pengguna',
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
        ),
        const SizedBox(height: 12),
        if (reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: 30,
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
            child: const Column(
              children: [
                Text(
                  'Belum Ada Ulasan',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Jadilah yang pertama memasak resep ini dan bagikan pengalaman serta tips kreasimu!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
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
        else ...[
          ...displayedReviews.map((review) {
            final isOwner = review.userId != null &&
                currentUserId != null &&
                review.userId == currentUserId &&
                review.docId != null;
            final rawName =
                _resolveReviewerName(review, isOwner, currentUser);
            final displayName =
                isOwner ? rawName : _maskUsername(rawName);

            return RecipeReviewCard(
              review: review,
              displayName: displayName,
              isOwner: isOwner,
              onOptionsTap: isOwner
                  ? () => _showReviewOptions(
                        context: context,
                        ref: ref,
                        review: review,
                        currentUserId: currentUserId,
                      )
                  : null,
            );
          }),
          if (reviews.length > 3) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RecipeReviewsPage(
                        recipeTitle: widget.title,
                        rating: effectiveRating,
                        reviewCount: effectiveCount,
                        reviews: reviews,
                        currentUserId: currentUserId,
                        recipeId: widget.recipeId,
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Lihat Semua ${reviews.length} Ulasan',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF084E38),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: Color(0xFF084E38),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 16),
        const Divider(color: Color(0xFFF1F5F9), height: 1),
        const SizedBox(height: 14),
        if (currentUserId == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8FAF0),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.rate_review_outlined,
                    color: Color(0xFF084E38),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ingin Menulis Ulasan?',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Masuk akun untuk membagikan penilaian masakanmu',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AuthPage(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF084E38),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Masuk',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () async {
                final res = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => CookingRatingPage(
                      title: widget.title,
                      isDiet: widget.isDiet,
                      calories: widget.calories,
                      portions: widget.portions,
                      imageAsset: widget.imageAsset,
                      imageUrl: widget.imageUrl,
                      recipeId: widget.recipeId,
                    ),
                  ),
                );
                if (res == true && widget.recipeId != null) {
                  ref.invalidate(recipeReviewsProvider(widget.recipeId!));
                }
              },
              icon: const Icon(
                Icons.rate_review_outlined,
                size: 16,
                color: Color(0xFF084E38),
              ),
              label: const Text(
                'Tambah Ulasan',
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF084E38),
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(
                  color: Color(0xFF084E38),
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1.2)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            ListenableBuilder(
              listenable: BookmarkService.instance,
              builder: (context, _) {
                final isBookmarked = BookmarkService.instance.isSaved(
                  recipeId: widget.recipeId,
                  title: widget.title,
                );
                return InkWell(
                  onTap: _toggleBookmark,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isBookmarked
                          ? const Color(0xFFE8F7F0)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isBookmarked
                            ? const Color(0xFF084E38)
                            : const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      color: isBookmarked
                          ? const Color(0xFF084E38)
                          : const Color(0xFF64748B),
                      size: 22,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    KeepScreenOnService.instance.disable(source: 'Navigasi ke Rating');
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CookingRatingPage(
                          title: widget.title,
                          isDiet: widget.isDiet,
                          calories: widget.calories,
                          portions: widget.portions,
                          imageAsset: widget.imageAsset,
                          imageUrl: widget.imageUrl,
                          recipeId: widget.recipeId,
                        ),
                      ),
                    );
                    if (mounted) {
                      KeepScreenOnService.instance.enable(source: 'Kembali dari Rating');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF084E38),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Selesai Memasak',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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
  }

  @override
  Widget build(BuildContext context) {
    final ingredients = _resolvedIngredients;
    final totalCount = ingredients.length;
    final availableCount = ingredients.where((i) => _isAvailable(i)).length;
    final unavailableCount = totalCount - availableCount;
    final percent = totalCount > 0
        ? ((availableCount / totalCount) * 100).round()
        : 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: AppRefresh(
                onRefresh: _handleRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _buildHeroCard(),
                    const SizedBox(height: 16),
                    _buildPortionsAndCaloriesCard(),
                    const SizedBox(height: 20),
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
                    _buildNutritionCard(),
                    const SizedBox(height: 16),
                    _buildAvailabilitySummaryBanner(
                      availableCount,
                      unavailableCount,
                      totalCount,
                      percent,
                    ),
                    const SizedBox(height: 24),
                    _buildIngredientsSection(),
                    const SizedBox(height: 24),
                    _buildStepsSection(),
                    if (widget.showReviews) ...[
                      const SizedBox(height: 24),
                      _buildReviewsSection(),
                    ],
                  ],
                ),
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }
}

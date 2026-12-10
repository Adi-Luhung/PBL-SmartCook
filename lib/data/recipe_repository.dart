import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/services/cook_doc_service.dart';
import '../core/services/ml_service.dart';
import 'models.dart';

class RecipeRepository {
  RecipeRepository(this._db);

  final SupabaseClient _db;

  Future<IngredientHit?> findIngredient(
    String text, {
    double minSim = 0.35,
  }) async {
    final q = text.trim().toLowerCase();
    if (q.isEmpty) return null;
    final res = await _db.rpc('find_ingredient', params: {'q': q}) as List;
    if (res.isEmpty) return null;
    final top = res.first as Map<String, dynamic>;
    final sim = (top['sim'] as num).toDouble();
    if (sim < minSim) return null;
    return IngredientHit(
      id: (top['id'] as num).toInt(),
      name: top['name'] as String,
      sim: sim,
    );
  }

  Future<List<IngredientHit>> resolveIngredients(Iterable<String> names) async {
    final hits = <int, IngredientHit>{};
    for (final raw in names) {
      for (final part in raw.split('&')) {
        final hit = await findIngredient(part);
        if (hit != null) hits[hit.id] = hit;
      }
    }
    return hits.values.toList();
  }

  Future<List<CatalogIngredient>> catalog() async {
    final res =
        await _db
                .from('ingredient_catalog')
                .select('id,name,category,is_staple,recipe_count,image_url')
                .order('recipe_count', ascending: false)
            as List;
    return res
        .map((e) => CatalogIngredient.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<RecipeMatch>> matchRecipes(
    List<int> ingredientIds, {
    int limit = 20,
  }) async {
    if (ingredientIds.isEmpty) return [];
    final res = await _db.rpc(
      'match_recipes',
      params: {'ingredient_ids': ingredientIds, 'lim': limit},
    ) as List;
    var list = res
        .map((e) => RecipeMatch.fromJson(e as Map<String, dynamic>))
        .toList();

    if (list.isNotEmpty) {
      try {
        final extra =
            await _db
                    .from('recipes')
                    .select('id,kalori,berat_g,total_ingredients,image_url')
                    .inFilter('id', list.map((r) => r.id).toList())
                as List;
        final byId = {
          for (final e in extra)
            (e['id'] as num).toInt(): e as Map<String, dynamic>,
        };
        list = [
          for (final r in list)
            r.withNutrition(
              kalori: (byId[r.id]?['kalori'] as num?)?.toDouble() ?? r.kalori,
              beratG: (byId[r.id]?['berat_g'] as num?)?.toDouble() ?? r.beratG,
              totalIngredients:
                  (byId[r.id]?['total_ingredients'] as num?)?.toInt() ??
                  r.totalIngredients,
              imageUrl: (byId[r.id]?['image_url'] as String?) ?? r.imageUrl,
            ),
        ];
      } catch (_) {

      }
    }
    return list;
  }

  /// Memetakan hasil rekomendasi dari server ML Render (berdasarkan judul & kategori)
  /// ke baris resep nyata di Supabase agar ID, foto, kalori, dan daftar bahan akurat.
  Future<List<RecipeMatch>> hydrateMlRecommendations(
    List<MlRecommendedRecipe> mlRecs, {
    required List<String> userIngredients,
  }) async {
    if (mlRecs.isEmpty) return const [];

    final titles = mlRecs.map((e) => e.title).toSet().toList();
    final rows = await _db
        .from('recipes')
        .select(
          'id,title,category,total_steps,total_ingredients,kalori,berat_g,image_url,recipe_ingredients(ingredients(name))',
        )
        .inFilter('title', titles) as List;

    if (rows.isEmpty) return const [];

    final byTitleAndCat = <String, Map<String, dynamic>>{};
    final byTitle = <String, Map<String, dynamic>>{};
    for (final raw in rows) {
      final m = raw as Map<String, dynamic>;
      final t = (m['title'] as String? ?? '').trim().toLowerCase();
      final c = (m['category'] as String? ?? '').trim().toLowerCase();
      if (t.isEmpty) continue;
      byTitleAndCat.putIfAbsent('$t|$c', () => m);
      byTitle.putIfAbsent(t, () => m);
    }

    final normalizedUser = userIngredients
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();

    final seenIds = <int>{};
    final result = <RecipeMatch>[];

    for (final rec in mlRecs) {
      final t = rec.title.trim().toLowerCase();
      final c = (rec.category ?? '').trim().toLowerCase();
      final row = byTitleAndCat['$t|$c'] ?? byTitle[t];
      if (row == null) continue;

      final id = (row['id'] as num).toInt();
      if (!seenIds.add(id)) continue;

      final recipeIngs = <String>[];
      for (final ri in (row['recipe_ingredients'] as List?) ?? const []) {
        final name = ((ri as Map)['ingredients'] as Map?)?['name'] as String?;
        if (name != null && name.isNotEmpty) recipeIngs.add(name);
      }

      final matchedNames = <String>[];
      for (final ing in recipeIngs) {
        final low = ing.toLowerCase();
        final isHit = normalizedUser.any(
          (u) => low == u || low.contains(u) || u.contains(low),
        );
        if (isHit) matchedNames.add(ing);
      }

      final totalIngs = (row['total_ingredients'] as num?)?.toInt() ??
          recipeIngs.length;

      result.add(
        RecipeMatch(
          id: id,
          title: row['title'] as String,
          category: row['category'] as String?,
          totalSteps: (row['total_steps'] as num?)?.toInt() ?? 0,
          matched: matchedNames.length,
          total: totalIngs > 0 ? totalIngs : 1,
          score: rec.similarityScore,
          matchedNames: matchedNames,
          kalori: (row['kalori'] as num?)?.toDouble(),
          beratG: (row['berat_g'] as num?)?.toDouble(),
          totalIngredients: totalIngs,
          imageUrl: row['image_url'] as String?,
        ),
      );
    }

    return result;
  }

  Future<List<RecipeSummary>> featured({int limit = 5}) async {
    final res =
        await _db
                .from('recipes')
                .select(
                  'id,title,category,total_steps,total_ingredients,kalori,berat_g,image_url',
                )
                .order('id')
                .limit(limit)
            as List;
    return res
        .map((e) => RecipeSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<RecipeSummary>> exploreRecipes({
    String? category,
    double? maxKkal,
    double? minKkal,
    int limit = 15,
    int offset = 0,
  }) async {
    var query = _db
        .from('recipes')
        .select(
          'id,title,category,total_steps,total_ingredients,kalori,berat_g,image_url',
        );
    if (category != null) query = query.eq('category', category);
    if (maxKkal != null) query = query.lte('kkal_porsi', maxKkal);
    if (minKkal != null) query = query.gt('kkal_porsi', minKkal);
    final res =
        await query.order('id').range(offset, offset + limit - 1) as List;
    return res
        .map((e) => RecipeSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<RecipeSummary>> searchRecipes(
    String query, {
    String? category,
    double? maxKkal,
    double? minKkal,
    int limit = 30,
  }) async {
    final res = await _db.rpc(
      'search_recipes',
      params: {
        'q': query,
        'cat': category,
        'lim': limit,
        'max_kkal': maxKkal,
        'min_kkal': minKkal,
      },
    ) as List;
    return res
        .map((e) => RecipeSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RecipeDetail> detail(int id) async {
    const base =
        'id,title,steps,category,kalori,protein_g,lemak_g,karbo_g,berat_g,image_url';
    Map<String, dynamic> r;
    try {
      r = await _db
          .from('recipes')
          .select('$base,recipe_ingredients(takaran,ingredients(name))')
          .eq('id', id)
          .single();
    } catch (_) {

      r = await _db
          .from('recipes')
          .select('$base,recipe_ingredients(ingredients(name))')
          .eq('id', id)
          .single();
    }

    final quantities = <String, String>{};
    final ingredients = <String>[];
    for (final e in (r['recipe_ingredients'] as List?) ?? const []) {
      final name = ((e as Map)['ingredients'] as Map)['name'] as String;
      ingredients.add(name);
      final q = (e['takaran'] as String?)?.trim();
      if (q != null && q.isNotEmpty) quantities[name] = q;
    }
    ingredients.sort();

    final steps = ((r['steps'] as String?) ?? '')
        .split('\n')
        .map((s) => _cleanStep(s.replaceFirst(RegExp(r'^\s*\d+\)\s*'), '')))
        .where((s) => s.isNotEmpty)
        .toList();

    return RecipeDetail(
      id: (r['id'] as num).toInt(),
      title: r['title'] as String,
      category: r['category'] as String?,
      steps: steps,
      ingredients: ingredients,
      quantities: quantities,
      kalori: (r['kalori'] as num?)?.toDouble(),
      proteinG: (r['protein_g'] as num?)?.toDouble(),
      lemakG: (r['lemak_g'] as num?)?.toDouble(),
      karboG: (r['karbo_g'] as num?)?.toDouble(),
      beratG: (r['berat_g'] as num?)?.toDouble(),
      imageUrl: r['image_url'] as String?,
    );
  }

  static String _cleanStep(String raw) {
    var s = raw.trim();
    s = s.replaceAll(RegExp(r'\s+n\s+'), ' dan ');
    s = s.replaceAllMapped(RegExp(r'(?<=[A-Za-z]),(?=[A-Za-z])'), (m) => ', ');
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ');
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  Future<void> addBookmark(int recipeId, String userId) async {
    try {
      await _db
          .from('bookmarks')
          .upsert(
            {
              'user_id': userId,
              'recipe_id': recipeId,
            },
            onConflict: 'user_id,recipe_id',
            ignoreDuplicates: true,
          );
    } on PostgrestException catch (e) {
      // Kode 23505 = baris sudah ada di server (dianggap sukses / idempotent).
      if (e.code == '23505') return;
      // Kode 42P10 = indeks/constraint ON CONFLICT berbeda; fallback ke insert biasa.
      if (e.code == '42P10') {
        try {
          await _db.from('bookmarks').insert({
            'user_id': userId,
            'recipe_id': recipeId,
          });
          return;
        } on PostgrestException catch (inner) {
          if (inner.code == '23505') return;
          rethrow;
        }
      }
      rethrow;
    }
  }

  Future<void> removeBookmark(int recipeId, String userId) async {
    await _db
        .from('bookmarks')
        .delete()
        .eq('user_id', userId)
        .eq('recipe_id', recipeId);
  }

  Future<List<RecipeSummary>> bookmarkedRecipes() async {
    final uid = _db.auth.currentUser?.id;
    var query = _db
        .from('bookmarks')
        .select(
          'created_at, recipes(id,title,category,total_steps,total_ingredients,kalori,berat_g,image_url)',
        );
    if (uid != null) {
      query = query.eq('user_id', uid);
    }
    final res = await query.order('created_at', ascending: false) as List;
    return res
        .map((e) => (e as Map)['recipes'])
        .whereType<Map<String, dynamic>>()
        .map(RecipeSummary.fromJson)
        .toList();
  }

  static const _reviewMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String _formatReviewDate(DateTime t) {
    final now = DateTime.now();
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(t.year, t.month, t.day)).inDays;
    if (days <= 0) return 'Hari ini';
    if (days == 1) return 'Kemarin';
    if (days < 7) return '$days hari lalu';
    return '${t.day} ${_reviewMonths[t.month - 1]} ${t.year}';
  }

    Future<List<RecipeReview>> fetchReviews(int recipeId) async {
    List rows;
    try {
      rows = await _db
          .from('cook_docs')
          .select('id,user_id,rating,note,tags,created_at')
          .eq('recipe_id', recipeId)
          .not('rating', 'is', null)
          .gt('rating', 0)
          .order('created_at', ascending: false)
          .limit(50) as List;
    } catch (_) {
      try {
        rows = await _db
            .from('recipe_ratings')
            .select('id,user_id,rating,created_at')
            .eq('recipe_id', recipeId)
            .order('created_at', ascending: false)
            .limit(50) as List;
      } catch (_) {
        return [];
      }
    }

    final userIds = rows
        .map((e) => (e as Map<String, dynamic>)['user_id'] as String?)
        .whereType<String>()
        .toSet()
        .toList();

    final names = <String, String>{};
    if (userIds.isNotEmpty) {
      try {
        final profs = await _db
            .from('profiles')
            .select('user_id,full_name')
            .inFilter('user_id', userIds) as List;
        for (final p in profs) {
          final m = p as Map<String, dynamic>;
          final uid = m['user_id'] as String;
          final name = m['full_name'] as String?;
          if (name != null && name.trim().isNotEmpty) {
            names[uid] = name.trim();
          }
        }
      } catch (_) {
        try {
          final profs = await _db
              .from('public_profiles')
              .select('user_id,full_name')
              .inFilter('user_id', userIds) as List;
          for (final p in profs) {
            final m = p as Map<String, dynamic>;
            final uid = m['user_id'] as String;
            final name = m['full_name'] as String?;
            if (name != null && name.trim().isNotEmpty) {
              names[uid] = name.trim();
            }
          }
        } catch (_) {}
      }
    }

    final currentUser = _db.auth.currentUser;
    if (currentUser != null) {
      final meta = currentUser.userMetadata;
      final currentName = (meta?['full_name'] as String?)?.trim() ??
          (meta?['username'] as String?)?.trim() ??
          (currentUser.email != null && currentUser.email!.contains('@')
              ? currentUser.email!.split('@').first
              : null);
      if (currentName != null && currentName.isNotEmpty) {
        if (!names.containsKey(currentUser.id) || names[currentUser.id]!.isEmpty) {
          names[currentUser.id] = currentName;
        }
      }
    }

    return rows.map((e) {
      final m = e as Map<String, dynamic>;
      final uid = m['user_id'] as String?;
      final date = m['created_at'] != null
          ? DateTime.tryParse(m['created_at'].toString())?.toLocal()
          : null;
      final note = (m['note'] as String?)?.trim();
      final rawTags = m['tags'];
      final tags = rawTags is List
          ? rawTags.map((t) => t.toString()).where((t) => t.isNotEmpty).toList()
          : <String>[];

      return RecipeReview(
        userName: (uid != null ? names[uid] : null) ?? 'Pengguna SmartCook',
        rating: (m['rating'] as num?)?.toDouble() ?? 5.0,
        comment: note ?? '',
        date: date != null ? _formatReviewDate(date) : 'Hari ini',
        tags: tags,
        photoUrl: null,
        userId: uid,
        docId: m['id']?.toString(),
      );
    }).toList();
  }

  Future<void> updateReview({
    required String docId,
    required String userId,
    required double rating,
    String? comment,
    List<String> tags = const [],
  }) async {
    await _db
        .from('cook_docs')
        .update({
          'rating': rating,
          'note': (comment == null || comment.isEmpty) ? null : comment,
          'tags': tags,
        })
        .eq('id', docId)
        .eq('user_id', userId);
  }

  Future<void> deleteReview(String docId, String userId) async {
    await _db.from('cook_docs').delete().eq('id', docId).eq('user_id', userId);
    await CookDocService.instance.removeCookDoc(docId);
  }
}
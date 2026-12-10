import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

import '../config/env.dart';

class MlCategoryResult {
  const MlCategoryResult({
    required this.predictedCategory,
    required this.confidence,
    required this.mlModel,
  });

  final String predictedCategory;
  final double confidence;
  final String mlModel;
}

class MlRecommendedRecipe {
  const MlRecommendedRecipe({
    required this.title,
    this.category,
    required this.similarityScore,
    required this.matchPercent,
  });

  final String title;
  final String? category;
  final double similarityScore;
  final int matchPercent;
}

/// Service untuk menghubungkan aplikasi Flutter ke REST API Microservice Machine Learning (Python FastAPI).
/// Melayani Modul 1 (/recommend - TF-IDF + Cosine Similarity) dan Modul 2 (/predict-category - Logistic Regression).
/// Personalisasi diet (BMI x TDEE) ditangani secara deterministik (if-else WHO + Mifflin-St Jeor) di nutrition.dart.
class MlService {
  MlService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Daftar URL target untuk mencoba koneksi ke server Python ML:
  /// 1. Prioritas utama: Nilai dari --dart-define=ML_API_URL (default: https://pbl-smartcook.onrender.com)
  /// 2. Fallback lokal jika env kosong
  static List<String> get candidateUrls {
    if (Env.mlApiUrl.isNotEmpty) {
      final u = Env.mlApiUrl.endsWith('/')
          ? Env.mlApiUrl.substring(0, Env.mlApiUrl.length - 1)
          : Env.mlApiUrl;
      return [u];
    }
    return const [
      'https://pbl-smartcook.onrender.com',
      'http://127.0.0.1:8000',
      'http://10.0.2.2:8000',
    ];
  }

  /// Memeriksa apakah Backend ML Python sedang aktif / online.
  Future<bool> isAvailable() async {
    for (final base in candidateUrls) {
      try {
        final res = await _client
            .get(Uri.parse('$base/health'))
            .timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) return true;
      } catch (e) {
        if (kDebugMode) {
          print('[MlService] isAvailable error pada $base: $e');
        }
        continue;
      }
    }
    return false;
  }

  /// Modul 1: Rekomendasi resep berbasis TF-IDF + Cosine Similarity dari server ML.
  Future<List<MlRecommendedRecipe>> recommendFromMl({
    required List<String> ingredients,
    int limit = 25,
  }) async {
    if (ingredients.isEmpty) return const [];
    for (final base in candidateUrls) {
      try {
        final res = await _client
            .post(
              Uri.parse('$base/recommend'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'ingredients': ingredients,
                'limit': limit,
              }),
            )
            .timeout(const Duration(seconds: 15));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final list = (data['recipes'] as List?) ?? const [];
          return list
              .whereType<Map>()
              .map((e) => MlRecommendedRecipe(
                    title: (e['Title'] ?? e['title'] ?? '').toString(),
                    category: (e['Category'] ?? e['category'])?.toString(),
                    similarityScore:
                        (e['similarity_score'] as num?)?.toDouble() ?? 0.0,
                    matchPercent: (e['match_percent'] as num?)?.toInt() ?? 0,
                  ))
              .where((r) => r.title.isNotEmpty)
              .toList();
        }
      } catch (e) {
        if (kDebugMode) {
          print('[MlService] Gagal recommendFromMl pada $base: $e');
        }
        continue;
      }
    }
    return const [];
  }

  /// Modul 2: Auto-tagging kategori protein resep baru menggunakan Logistic Regression.
  Future<MlCategoryResult?> predictCategory({
    required String title,
    required String ingredients,
  }) async {
    for (final base in candidateUrls) {
      try {
        final res = await _client
            .post(
              Uri.parse('$base/predict-category'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'title': title, 'ingredients': ingredients}),
            )
            .timeout(const Duration(seconds: 15));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          return MlCategoryResult(
            predictedCategory: data['predicted_category'] as String,
            confidence: (data['confidence'] as num).toDouble(),
            mlModel: data['ml_model'] as String? ?? 'Logistic Regression',
          );
        }
      } catch (e) {
        if (kDebugMode) {
          print('[MlService] Gagal predictCategory pada $base: $e');
        }
        continue;
      }
    }
    return null;
  }
}

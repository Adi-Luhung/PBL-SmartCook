import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/services/ingredient_service.dart';
import 'package:smart_cook/data/models.dart';
import 'package:smart_cook/presentation/recommendation/recommendation_page.dart';
import 'package:smart_cook/presentation/recommendation/widgets/recommendation_card.dart';
import 'package:smart_cook/providers/app_providers.dart';

class _MockSearchQueryNotifier extends SearchQueryNotifier {
  _MockSearchQueryNotifier(this._initial);
  final SearchQuery _initial;
  @override
  SearchQuery build() => _initial;
}

void main() {
  final mockRecipes = List.generate(
    10,
    (index) => RecipeMatch(
      id: index + 1,
      title: 'Resep Lezat ${index + 1}',
      category: 'Makanan Utama',
      totalSteps: 5,
      matched: 3,
      total: 5,
      score: 0.8,
      matchedNames: const ['Bawang Bombai', 'Tomat', 'Wortel'],
      kalori: 450,
      beratG: 300,
    ),
  );

  setUp(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  tearDown(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  group('Widget Test: Sticky Bahan Pilihan di RecommendationPage', () {
    testWidgets(
      'Header "Berdasarkan bahan pilihanmu" dan chip bahan TETAP terlihat saat daftar resep di-scroll',
      (tester) async {
        const testQuery = SearchQuery(
          names: ['Bawang Bombai', 'Tomat', 'Wortel'],
          ids: [1, 2, 3],
          canonical: ['bawang bombai', 'tomat', 'wortel'],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              searchQueryProvider.overrideWith(() => _MockSearchQueryNotifier(testQuery)),
              recommendationsProvider.overrideWith((ref) => mockRecipes),
              profileProvider.overrideWith((ref) => null),
            ],
            child: const MaterialApp(
              home: RecommendationPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verifikasi elemen header bahan terlihat di awal
        final headlineFinder = find.text('Rekomendasi untukmu');
        final subHeadlineFinder = find.text('Berdasarkan bahan pilihanmu');
        final countBadgeFinder = find.text('3 Bahan');
        final bombaiChipFinder = find.text('Bawang Bombai');
        final tomatChipFinder = find.text('Tomat');
        final wortelChipFinder = find.text('Wortel');

        expect(headlineFinder, findsOneWidget);
        expect(subHeadlineFinder, findsOneWidget);
        expect(countBadgeFinder, findsOneWidget);
        expect(bombaiChipFinder, findsOneWidget);
        expect(tomatChipFinder, findsOneWidget);
        expect(wortelChipFinder, findsOneWidget);

        // Ambil posisi Y awal dari "Berdasarkan bahan pilihanmu" dan chip bahan
        final initialHeadlineY = tester.getTopLeft(subHeadlineFinder).dy;
        final initialChipY = tester.getTopLeft(bombaiChipFinder).dy;

        // Pastikan resep pertama terlihat
        expect(find.text('Resep Lezat 1'), findsOneWidget);

        // 2. Scroll daftar resep (vertical ListView) ke bawah sejauh 600 pixel
        final listFinder = find.byWidgetPredicate(
          (w) => w is ListView && w.scrollDirection == Axis.vertical,
        );
        expect(listFinder, findsOneWidget);

        await tester.drag(listFinder, const Offset(0, -600));
        await tester.pumpAndSettle();

        // 3. Verifikasi: Resep pertama sudah tergulung ke atas dan resep selanjutnya muncul
        expect(find.text('Resep Lezat 1'), findsNothing);
        expect(find.text('Resep Lezat 3'), findsOneWidget);

        // 4. Verifikasi UTAMA: Bagian "Berdasarkan bahan pilihanmu" dan bahannya TIDAK hilang!
        expect(subHeadlineFinder, findsOneWidget);
        expect(countBadgeFinder, findsOneWidget);
        expect(bombaiChipFinder, findsOneWidget);
        expect(tomatChipFinder, findsOneWidget);
        expect(wortelChipFinder, findsOneWidget);

        // Posisi Y tetap identik (pinned / sticky di atas, tidak ikut tergulung keluar layar)
        final scrolledHeadlineY = tester.getTopLeft(subHeadlineFinder).dy;
        final scrolledChipY = tester.getTopLeft(bombaiChipFinder).dy;

        expect(scrolledHeadlineY, equals(initialHeadlineY));
        expect(scrolledChipY, equals(initialChipY));
      },
    );

    testWidgets(
      'Tombol "Masak Sekarang" menempel di sisi kanan kartu RecommendationCard',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: RecommendationCard(
                  title: 'Tahu bejek ala Tiara',
                  matchedWith: 'Tahu, Telur',
                  calories: 262,
                  isDiet: true,
                  matchPercent: 79,
                  stepsCount: 6,
                  bookmarked: false,
                  onBookmarkTap: () {},
                  onCookTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardRect = tester.getRect(find.byType(RecommendationCard));
        final cookButtonRect = tester.getRect(
          find.widgetWithText(ElevatedButton, 'Masak Sekarang'),
        );

        // Padding horizontal kartu adalah 16px, sehingga tepi kanan tombol harus tepat 16px dari tepi kanan kartu
        expect(cardRect.right - cookButtonRect.right, closeTo(16.0, 2.0));
      },
    );
  });
}

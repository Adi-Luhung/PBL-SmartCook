import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/services/ingredient_service.dart';
import 'package:smart_cook/data/models.dart';
import 'package:smart_cook/presentation/input_bahan/input_bahan_page.dart';
import 'package:smart_cook/providers/app_providers.dart';

void main() {
  final testCatalog = [
    const CatalogIngredient(
      id: 1,
      name: 'bawang merah',
      category: 'Bumbu Dapur',
      isStaple: false,
      recipeCount: 5,
    ),
    const CatalogIngredient(
      id: 2,
      name: 'bawang putih',
      category: 'Bumbu Dapur',
      isStaple: false,
      recipeCount: 5,
    ),
    const CatalogIngredient(
      id: 3,
      name: 'cabai rawit',
      category: 'Bumbu Dapur',
      isStaple: false,
      recipeCount: 4,
    ),
    const CatalogIngredient(
      id: 4,
      name: 'daging ayam',
      category: 'Protein dan Lauk',
      isStaple: false,
      recipeCount: 10,
    ),
    const CatalogIngredient(
      id: 5,
      name: 'telur ayam',
      category: 'Protein dan Lauk',
      isStaple: false,
      recipeCount: 8,
    ),
    const CatalogIngredient(
      id: 6,
      name: 'tahu putih',
      category: 'Protein dan Lauk',
      isStaple: false,
      recipeCount: 6,
    ),
    const CatalogIngredient(
      id: 7,
      name: 'tempe kedelai',
      category: 'Protein dan Lauk',
      isStaple: false,
      recipeCount: 6,
    ),
    const CatalogIngredient(
      id: 8,
      name: 'wortel',
      category: 'Sayuran Segar',
      isStaple: false,
      recipeCount: 7,
    ),
    const CatalogIngredient(
      id: 9,
      name: 'bayam',
      category: 'Sayuran Segar',
      isStaple: false,
      recipeCount: 5,
    ),
  ];

  setUp(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  tearDown(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  group('Widget Test: Sticky Search Bar & Bahan Terpilih di InputBahanPage', () {
    testWidgets(
      'Search bar, Bahan Terpilih, dan Filter Kategori tetap terlihat saat katalog di-scroll ke bawah',
      (tester) async {
        IngredientService.instance.setSelectedIngredients(['Daging Ayam']);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ingredientCatalogProvider.overrideWith((ref) => testCatalog),
            ],
            child: const MaterialApp(
              home: InputBahanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verifikasi posisi awal sebelum scroll
        final searchBarFinder = find.byKey(const ValueKey('search_bar_section'));
        final selectedFinder = find.byKey(const ValueKey('selected_ingredients_section'));
        final categoryFinder = find.byKey(const ValueKey('category_filter_section'));

        expect(searchBarFinder, findsOneWidget);
        expect(selectedFinder, findsOneWidget);
        expect(categoryFinder, findsOneWidget);
        expect(find.text('Daging Ayam'), findsWidgets);

        // Ambil posisi Y awal dari search bar
        final initialSearchBarY = tester.getTopLeft(searchBarFinder).dy;
        final initialSelectedY = tester.getTopLeft(selectedFinder).dy;

        // 2. Scroll grid/ListView ke bawah sejauh 500 pixel
        final scrollableFinder = find.byType(ListView);
        expect(scrollableFinder, findsOneWidget);

        await tester.drag(scrollableFinder, const Offset(0, -500));
        await tester.pumpAndSettle();

        // 3. Verifikasi: Search Bar dan Bahan Terpilih TETAP terlihat di viewport!
        expect(searchBarFinder, findsOneWidget);
        expect(selectedFinder, findsOneWidget);
        expect(categoryFinder, findsOneWidget);

        // Posisi Y search bar dan Bahan Terpilih tetap sama (pinned/sticky, tidak tergulung ke atas)
        final scrolledSearchBarY = tester.getTopLeft(searchBarFinder).dy;
        final scrolledSelectedY = tester.getTopLeft(selectedFinder).dy;

        expect(scrolledSearchBarY, equals(initialSearchBarY));
        expect(scrolledSelectedY, equals(initialSelectedY));

        // Bahan terpilih "Daging Ayam" tetap terlihat saat scroll
        expect(find.text('Daging Ayam'), findsWidgets);

        // 4. Pengguna tetap bisa menghapus bahan dari chip yang sticky saat dalam posisi scroll
        final removeFinder = find.byKey(const ValueKey('remove_selected_Daging Ayam'));
        expect(removeFinder, findsOneWidget);
        await tester.tap(removeFinder);
        await tester.pumpAndSettle();

        // Bahan terpilih sekarang kosong sehingga kartu bahan terpilih tersembunyi
        expect(find.byKey(const ValueKey('selected_ingredients_section')), findsNothing);

        // Search bar dan filter kategori tetap ada dan sticky
        expect(searchBarFinder, findsOneWidget);
        expect(categoryFinder, findsOneWidget);
      },
    );

    testWidgets(
      'Ikon dropdown pada kartu Bahan Terpilih berada di pojok kanan atas kotak',
      (tester) async {
        IngredientService.instance.setSelectedIngredients(['Bawang Putih', 'Kol']);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ingredientCatalogProvider.overrideWith((ref) => testCatalog),
            ],
            child: const MaterialApp(
              home: InputBahanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardFinder = find.byKey(const ValueKey('selected_ingredients_section'));
        final iconFinder = find.byKey(const ValueKey('selected_ingredients_dropdown_icon'));
        final clearAllFinder = find.text('Hapus Semua');

        expect(cardFinder, findsOneWidget);
        expect(iconFinder, findsOneWidget);
        expect(clearAllFinder, findsOneWidget);

        final cardRect = tester.getRect(cardFinder);
        final iconRect = tester.getRect(iconFinder);
        final clearAllRect = tester.getRect(clearAllFinder);

        // Ikon dropdown menempel di pojok kanan atas (sejajar tepi kanan dengan Hapus Semua)
        expect((iconRect.right - clearAllRect.right).abs(), lessThanOrEqualTo(2.0));
        expect((cardRect.right - iconRect.right), closeTo(14.0, 2.0));
        expect((iconRect.top - cardRect.top), lessThanOrEqualTo(20.0));
      },
    );
  });
}

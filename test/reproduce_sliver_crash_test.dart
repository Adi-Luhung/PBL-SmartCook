import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
      name: 'bawang bombay',
      category: 'Bumbu Dapur',
      isStaple: false,
      recipeCount: 3,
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
  ];

  testWidgets(
      'Ketik cepat berulang kali ("b", "ba", "baw", backspace) tanpa exception',
      (tester) async {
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

    final inputFinder = find.byType(TextField);
    expect(inputFinder, findsOneWidget);

    // 1. Ketik cepat "b"
    await tester.enterText(inputFinder, 'b');
    await tester.pump();

    // 2. Ketik cepat "ba"
    await tester.enterText(inputFinder, 'ba');
    await tester.pump();

    // 3. Ketik cepat "baw"
    await tester.enterText(inputFinder, 'baw');
    await tester.pump();

    // 4. Ketik cepat "bawang"
    await tester.enterText(inputFinder, 'bawang');
    await tester.pump();

    // 5. Backspace berturut-turut
    await tester.enterText(inputFinder, 'bawan');
    await tester.pump();

    await tester.enterText(inputFinder, 'baw');
    await tester.pump();

    await tester.enterText(inputFinder, 'ba');
    await tester.pump();

    await tester.enterText(inputFinder, 'b');
    await tester.pump();

    await tester.enterText(inputFinder, '');
    await tester.pump();

    // 6. Ketik "ba" lagi dan pilih saran
    await tester.enterText(inputFinder, 'ba');
    await tester.pumpAndSettle();

    final suggestionFinder = find.text('Bawang Merah');
    if (suggestionFinder.evaluate().isNotEmpty) {
      await tester.tap(suggestionFinder.first);
      await tester.pumpAndSettle();
    }

    // 7. Hapus chip bahan yang terpilih
    final removeIconFinder = find.byIcon(Icons.close);
    if (removeIconFinder.evaluate().isNotEmpty) {
      await tester.tap(removeIconFinder.first);
      await tester.pumpAndSettle();
    }

    // 8. Pastikan tidak ada exception apa pun
    expect(tester.takeException(), isNull);
  });
}

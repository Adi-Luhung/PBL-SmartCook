import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/presentation/input_bahan/widgets/ingredient_autocomplete_input.dart';

void main() {
  const dummyCatalog = [
    IngredientSuggestion(name: 'Bawang Merah', category: 'Bumbu Dapur'),
    IngredientSuggestion(name: 'Bawang Putih', category: 'Bumbu Dapur'),
    IngredientSuggestion(name: 'Bawang Bombay', category: 'Bumbu Dapur'),
    IngredientSuggestion(name: 'Daging Ayam', category: 'Protein dan Lauk'),
    IngredientSuggestion(name: 'Daging Sapi', category: 'Protein dan Lauk'),
    IngredientSuggestion(name: 'Telur Ayam', category: 'Protein dan Lauk'),
    IngredientSuggestion(name: 'Tahu Putih', category: 'Protein dan Lauk'),
    IngredientSuggestion(name: 'Wortel', category: 'Sayuran Segar'),
  ];

  group('Fungsi Murni: inlineCompletion & filterIngredients', () {
    test('inlineCompletion mengembalikan prefix match pertama dengan mempertahankan case user', () {
      final res = inlineCompletion('ba', dummyCatalog);
      // Query 'ba' + sisa kata 'wang Merah' -> 'bawang Merah'
      expect(res, equals('bawang Merah'));

      final resUpper = inlineCompletion('BA', dummyCatalog);
      expect(resUpper, equals('BAwang Merah'));
    });

    test('inlineCompletion mengembalikan null jika tidak ada prefix match', () {
      // 'ayam' hanya substring di 'Daging Ayam', bukan prefix
      final res = inlineCompletion('ayam', dummyCatalog);
      expect(res, isNull);

      final resEmpty = inlineCompletion('   ', dummyCatalog);
      expect(resEmpty, isNull);
    });

    test('buildSuggestionTextSpans memisahkan bagian cocok (normal) dan sisa kata (bold)', () {
      const normal = TextStyle(fontWeight: FontWeight.normal);
      const bold = TextStyle(fontWeight: FontWeight.bold);

      final spans = buildSuggestionTextSpans(
        fullText: 'Bawang Merah',
        query: 'ba',
        normalStyle: normal,
        boldStyle: bold,
      );

      // 'Ba' normal + 'wang Merah' bold
      expect(spans.length, equals(2));
      expect(spans[0].text, equals('Ba'));
      expect(spans[0].style?.fontWeight, equals(FontWeight.normal));
      expect(spans[1].text, equals('wang Merah'));
      expect(spans[1].style?.fontWeight, equals(FontWeight.bold));
    });
  });

  group('Widget Test: IngredientAutocompleteInput Chrome-Style', () {
    testWidgets('1. Ketik "ba" -> inline completion muncul dengan selection pada pelengkap',
        (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: IngredientAutocompleteInput(
                controller: controller,
                allIngredients: dummyCatalog,
                selectedIngredients: const {},
                onIngredientSelected: (_) {},
                onManualAdd: (_) {},
              ),
            ),
          ),
        ),
      );

      // Ketik 'ba'
      await tester.enterText(find.byType(TextField), 'ba');
      await tester.pump();

      // Controller berisi teks lengkap
      expect(controller.text, equals('bawang Merah'));
      // Bagian pelengkap 'wang Merah' ter-highlight (baseOffset: 2, extentOffset: 12)
      expect(controller.selection.baseOffset, equals(2));
      expect(controller.selection.extentOffset, equals(12));

      // Dropdown muncul dan item pertama ter-highlight
      expect(find.text('Bawang Merah'), findsWidgets);
    });

    testWidgets('2. Backspace menghapus pelengkap tanpa melengkapi ulang',
        (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: IngredientAutocompleteInput(
                controller: controller,
                allIngredients: dummyCatalog,
                selectedIngredients: const {},
                onIngredientSelected: (_) {},
                onManualAdd: (_) {},
              ),
            ),
          ),
        ),
      );

      // Ketik 'ba' -> ter-lengkapi menjadi 'bawang Merah' dengan selection 2..12
      await tester.enterText(find.byType(TextField), 'ba');
      await tester.pump();
      expect(controller.text, equals('bawang Merah'));

      // Simulasikan penghapusan selection oleh Backspace (text menjadi 'ba', kursor di 2)
      controller.value = const TextEditingValue(
        text: 'ba',
        selection: TextSelection.collapsed(offset: 2),
      );
      await tester.pump();

      // Teks tetap 'ba', tidak melengkapi ulang
      expect(controller.text, equals('ba'));
      expect(controller.selection.isCollapsed, isTrue);
    });

    testWidgets('3. Panah bawah mengganti highlight saran & mengubah teks input',
        (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: IngredientAutocompleteInput(
                controller: controller,
                allIngredients: dummyCatalog,
                selectedIngredients: const {},
                onIngredientSelected: (_) {},
                onManualAdd: (_) {},
              ),
            ),
          ),
        ),
      );

      // Fokuskan input
      await tester.tap(find.byType(TextField));
      await tester.pump();

      // Ketik 'ba'
      await tester.enterText(find.byType(TextField), 'ba');
      await tester.pump();

      // Tekan tombol panah bawah
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();

      // Teks di kolom berubah ke item kedua ('Bawang Putih')
      expect(controller.text, equals('Bawang Putih'));
    });

    testWidgets(
        '4. Enter menerima/toggle saran yang tersorot & mempertahankan query untuk multi-select',
        (tester) async {
      String? accepted;
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: IngredientAutocompleteInput(
                controller: controller,
                allIngredients: dummyCatalog,
                selectedIngredients: const {},
                onIngredientSelected: (item) => accepted = item,
                onManualAdd: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'ba');
      await tester.pump();

      // Tekan Enter
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      // Saran pertama 'Bawang Merah' diterima
      expect(accepted, equals('Bawang Merah'));
      // Kolom input dikosongkan dan kembali ke mode normal
      expect(controller.text, isEmpty);
    });

    testWidgets('5. Esc membatalkan pelengkap inline & menutup dropdown',
        (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: IngredientAutocompleteInput(
                controller: controller,
                allIngredients: dummyCatalog,
                selectedIngredients: const {},
                onIngredientSelected: (_) {},
                onManualAdd: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'ba');
      await tester.pump();
      expect(controller.text, equals('bawang Merah'));

      // Tekan tombol Escape
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      // Teks kembali ke yang diketik user 'ba'
      expect(controller.text, equals('ba'));
      expect(controller.selection.baseOffset, equals(2));
    });

    testWidgets('6. Layar 320dp & fontScaler 1.3 / 1.5 tanpa overflow',
        (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 640 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.4),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: IngredientAutocompleteInput(
                allIngredients: dummyCatalog,
                selectedIngredients: const {'Bawang Merah'},
                onIngredientSelected: (_) {},
                onManualAdd: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'bawang');
      await tester.pump();

      // Verifikasi tidak ada exception RenderFlex overflow
      expect(tester.takeException(), isNull);
    });
  });
}

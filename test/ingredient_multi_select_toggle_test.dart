import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/presentation/input_bahan/widgets/ingredient_autocomplete_input.dart';

void main() {
  const dummyCatalog = [
    IngredientSuggestion(name: 'Bawang Merah', category: 'Bumbu Dapur'),
    IngredientSuggestion(name: 'Bawang Putih', category: 'Bumbu Dapur'),
    IngredientSuggestion(name: 'Bawang Bombai', category: 'Bumbu Dapur'),
    IngredientSuggestion(name: 'Daging Ayam', category: 'Protein dan Lauk'),
    IngredientSuggestion(name: 'Daging Sapi', category: 'Protein dan Lauk'),
    IngredientSuggestion(name: 'Telur Ayam', category: 'Protein dan Lauk'),
  ];

  testWidgets(
      'Alur Pemilihan: ketik "bawang" -> klik "Bawang Bombai" -> terpilih & dropdown tutup & text kosong -> ketik lagi -> klik lagi -> terhapus',
      (tester) async {
    final selectedSet = <String>{};
    final controller = TextEditingController();

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    IngredientAutocompleteInput(
                      controller: controller,
                      allIngredients: dummyCatalog,
                      selectedIngredients: selectedSet,
                      onIngredientSelected: (name) {
                        setState(() {
                          if (selectedSet.contains(name)) {
                            selectedSet.remove(name);
                          } else {
                            selectedSet.add(name);
                          }
                        });
                      },
                      onManualAdd: (_) {},
                    ),
                    const SizedBox(height: 20),
                    // Tampilkan daftar chip terpilih
                    Wrap(
                      children: selectedSet
                          .map((e) => Chip(label: Text(e)))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    final inputFinder = find.byType(TextField);

    // 1. Ketik "bawang"
    await tester.tap(inputFinder);
    await tester.pump();

    await tester.enterText(inputFinder, 'bawang');
    await tester.pumpAndSettle();

    // Pastikan dropdown muncul
    expect(find.byKey(const ValueKey('bawang bombai')), findsOneWidget);

    // 2. Klik "Bawang Bombai"
    await tester.tap(find.byKey(const ValueKey('bawang bombai')));
    await tester.pumpAndSettle();

    // Verifikasi: bahan masuk ke daftar terpilih
    expect(selectedSet.contains('Bawang Bombai'), isTrue);
    // Dropdown tertutup (tidak ada di layar)
    expect(find.byKey(const ValueKey('bawang bombai')), findsNothing);
    // Kolom input dikosongkan
    expect(controller.text, isEmpty);
    // Keyboard HP ditutup (unfocus)
    final FocusNode inputFocus = tester.widget<TextField>(inputFinder).focusNode!;
    expect(inputFocus.hasFocus, isFalse);

    // 3. Ketik "bawang" lagi
    await tester.tap(inputFinder);
    await tester.pump();

    await tester.enterText(inputFinder, 'bawang');
    await tester.pumpAndSettle();

    // Dropdown muncul kembali
    expect(find.byKey(const ValueKey('bawang bombai')), findsOneWidget);

    // 4. Klik bahan yang SUDAH dipilih ("Bawang Bombai") untuk toggle batal pilih
    await tester.tap(find.byKey(const ValueKey('bawang bombai')));
    await tester.pumpAndSettle();

    // Verifikasi: "Bawang Bombai" terhapus dari daftar terpilih
    expect(selectedSet.contains('Bawang Bombai'), isFalse);
    // Dropdown tertutup kembali dan kolom input kosong kembali
    expect(find.byKey(const ValueKey('bawang bombai')), findsNothing);
    expect(controller.text, isEmpty);
    expect(inputFocus.hasFocus, isFalse);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Layar 320dp & fontScaler 1.4 pemilihan bahan bebas overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 640 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final selectedSet = <String>{};

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return MaterialApp(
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
                  selectedIngredients: selectedSet,
                  onIngredientSelected: (name) {
                    setState(() {
                      if (selectedSet.contains(name)) {
                        selectedSet.remove(name);
                      } else {
                        selectedSet.add(name);
                      }
                    });
                  },
                  onManualAdd: (_) {},
                ),
              ),
            ),
          );
        },
      ),
    );

    final inputFinder = find.byType(TextField);
    await tester.tap(inputFinder);
    await tester.pump();

    await tester.enterText(inputFinder, 'bawang');
    await tester.pumpAndSettle();

    // Klik item di layar 320dp
    await tester.tap(find.byKey(const ValueKey('bawang bombai')));
    await tester.pumpAndSettle();

    expect(selectedSet.contains('Bawang Bombai'), isTrue);
    expect(tester.takeException(), isNull);
  });
}

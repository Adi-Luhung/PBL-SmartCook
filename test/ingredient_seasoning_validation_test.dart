import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/services/ingredient_service.dart';
import 'package:smart_cook/presentation/input_bahan/input_bahan_page.dart';
import 'package:smart_cook/presentation/input_bahan/widgets/ingredient_autocomplete_input.dart';

void main() {
  setUp(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  tearDown(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  group('Widget Test: Validasi Bahan Hanya Bumbu di InputBahanPage', () {
    testWidgets(
      'Kondisi Kosong -> Banner tidak muncul',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: InputBahanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Kondisi awal: kosong
        expect(find.byKey(const ValueKey('seasoning_warning_banner')), findsNothing);
        expect(
          find.textContaining('Tambahkan minimal satu bahan utama'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Hanya Garam -> Banner muncul & tombol cari disabled; Tambah Ayam -> Banner hilang & tombol aktif; Hapus Ayam -> Banner muncul lagi',
      (tester) async {
        // Mulai dengan 1 bumbu (Garam & Merica)
        IngredientService.instance.setSelectedIngredients(['Garam & Merica']);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: InputBahanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bannerFinder = find.byKey(const ValueKey('seasoning_warning_banner'));
        final searchButtonFinder = find.widgetWithText(ElevatedButton, 'Cari Resep');

        // 1. Banner muncul karena hanya bumbu
        expect(bannerFinder, findsOneWidget);
        expect(
          find.text('Tambahkan minimal satu bahan utama (misalnya ayam, telur, tahu, atau sayur), tidak hanya bumbu.'),
          findsOneWidget,
        );

        // 2. Tombol Cari Resep dinonaktifkan (onPressed == null)
        ElevatedButton button = tester.widget(searchButtonFinder);
        expect(button.onPressed, isNull);

        // 3. Tambahkan bahan utama "Ayam" via quick-add chip di dalam banner
        final ayamChipFinder = find.byKey(const ValueKey('quick_add_ayam'));
        expect(ayamChipFinder, findsOneWidget);
        await tester.tap(ayamChipFinder);
        await tester.pumpAndSettle();

        // 4. Banner harus hilang karena sudah ada bahan utama (Ayam)
        expect(find.byKey(const ValueKey('seasoning_warning_banner')), findsNothing);

        // 5. Tombol Cari Resep sekarang aktif
        button = tester.widget(searchButtonFinder);
        expect(button.onPressed, isNotNull);

        // 6. Hapus bahan utama "Ayam" dari daftar bahan terpilih
        final removeAyamFinder = find.byKey(const ValueKey('remove_selected_Ayam'));
        expect(removeAyamFinder, findsOneWidget);
        await tester.tap(removeAyamFinder);
        await tester.pumpAndSettle();

        // 7. Banner muncul kembali karena kembali tinggal bumbu saja!
        expect(find.byKey(const ValueKey('seasoning_warning_banner')), findsOneWidget);
        button = tester.widget(searchButtonFinder);
        expect(button.onPressed, isNull);
      },
    );

    testWidgets(
      'Hanya Bawang Goreng -> Banner muncul & tombol cari disabled',
      (tester) async {
        IngredientService.instance.setSelectedIngredients(['Bawang Goreng']);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: InputBahanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bannerFinder = find.byKey(const ValueKey('seasoning_warning_banner'));
        final searchButton = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Cari Resep'));

        expect(bannerFinder, findsOneWidget);
        expect(searchButton.onPressed, isNull);
      },
    );

    testWidgets(
      'Uji Bebas Overflow pada layar sempit 320dp dengan font scale besar (1.3)',
      (tester) async {
        // Set ukuran layar 320x640 (ponsel kecil)
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Set bumbu agar banner muncul
        IngredientService.instance.setSelectedIngredients(['Bawang Merah', 'Cabai Rawit']);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.3),
                ),
                child: child!,
              ),
              home: const InputBahanPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Banner harus tampil tanpa error RenderFlex overflow
        expect(find.byKey(const ValueKey('seasoning_warning_banner')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Dropdown Autocomplete menampilkan label "Bumbu" pada saran bumbu',
      (tester) async {
        const dummySuggestions = [
          IngredientSuggestion(name: 'Bawang Merah', category: 'Bumbu Dapur'),
          IngredientSuggestion(name: 'Daging Ayam', category: 'Protein dan Lauk'),
        ];

        final controller = TextEditingController();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16.0),
                child: IngredientAutocompleteInput(
                  controller: controller,
                  allIngredients: dummySuggestions,
                  selectedIngredients: const {},
                  onIngredientSelected: (_) {},
                  onManualAdd: (_) {},
                ),
              ),
            ),
          ),
        );

        final inputFinder = find.byType(TextField);
        await tester.tap(inputFinder);
        await tester.pump();

        // Ketik "ba" untuk memunculkan saran "Bawang Merah"
        await tester.enterText(inputFinder, 'ba');
        await tester.pumpAndSettle();

        // Verifikasi badge "Bumbu" muncul pada item Bawang Merah
        expect(find.text('Bumbu'), findsOneWidget);
      },
    );
  });
}

import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/services/ingredient_service.dart';
import 'package:smart_cook/core/widgets/app_refresh.dart';
import 'package:smart_cook/data/models.dart';
import 'package:smart_cook/presentation/input_bahan/input_bahan_page.dart';
import 'package:smart_cook/presentation/profile/edit_profile_page.dart';
import 'package:smart_cook/providers/app_providers.dart';

void main() {
  setUp(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  tearDown(() {
    IngredientService.instance.setSelectedIngredients([]);
  });

  group('AppScrollBehavior Tests', () {
    test('Mendukung mouse, touch, stylus, dan trackpad untuk desktop & web', () {
      const behavior = AppScrollBehavior();
      final devices = behavior.dragDevices;
      expect(devices.contains(PointerDeviceKind.touch), isTrue);
      expect(devices.contains(PointerDeviceKind.mouse), isTrue);
      expect(devices.contains(PointerDeviceKind.trackpad), isTrue);
      expect(devices.contains(PointerDeviceKind.stylus), isTrue);
    });
  });

  group('AppRefresh Widget Tests', () {
    testWidgets('Tarik ke bawah memicu onRefresh dan indikator hilang setelah selesai', (tester) async {
      var refreshCount = 0;
      final completer = Completer<void>();

      await tester.pumpWidget(
        MaterialApp(
          scrollBehavior: const AppScrollBehavior(),
          home: Scaffold(
            body: AppRefresh(
              onRefresh: () async {
                refreshCount++;
                await completer.future;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 100, child: Text('Item 1')),
                  SizedBox(height: 100, child: Text('Item 2')),
                ],
              ),
            ),
          ),
        ),
      );

      expect(refreshCount, 0);

      // Tarik ke bawah untuk memicu RefreshIndicator
      await tester.fling(find.text('Item 1'), const Offset(0, 300), 1000);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(refreshCount, 1);

      // Selesaikan async operation
      completer.complete();
      await tester.pumpAndSettle();

      expect(refreshCount, 1);
    });

    testWidgets('Error jaringan ditangani dengan ramah dan memunculkan notifikasi/snackbar tanpa crash', (tester) async {
      var refreshCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          scrollBehavior: const AppScrollBehavior(),
          home: Scaffold(
            body: AppRefresh(
              errorMessage: 'Gagal memuat resep terbaru. Periksa koneksi.',
              onRefresh: () async {
                refreshCount++;
                throw Exception('Koneksi timeout');
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 100, child: Text('Konten Resep')),
                ],
              ),
            ),
          ),
        ),
      );

      // Tarik ke bawah
      await tester.drag(find.text('Konten Resep'), const Offset(0, 300));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(refreshCount, 1);
      // Notifikasi error muncul di layar
      expect(find.text('Gagal memuat resep terbaru. Periksa koneksi.'), findsOneWidget);
    });

    testWidgets('Proteksi refresh ganda mengabaikan tarikan concurrent saat refresh sedang berjalan', (tester) async {
      var refreshCount = 0;
      final completer = Completer<void>();
      final key = GlobalKey<AppRefreshState>();

      await tester.pumpWidget(
        MaterialApp(
          scrollBehavior: const AppScrollBehavior(),
          home: Scaffold(
            body: AppRefresh(
              key: key,
              onRefresh: () async {
                refreshCount++;
                await completer.future;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 100, child: Text('Baris A')),
                ],
              ),
            ),
          ),
        ),
      );

      // Pemicu pertama via triggerRefresh programatis
      key.currentState?.triggerRefresh();
      await tester.pump();
      expect(refreshCount, 1);

      // Pemicu kedua sebelum pemanggilan pertama selesai
      key.currentState?.triggerRefresh();
      await tester.pump();
      expect(refreshCount, 1); // Tetap 1, tidak dipanggil 2 kali!

      completer.complete();
      await tester.pumpAndSettle();
      expect(refreshCount, 1);
    });
  });

  group('Halaman Nyata: InputBahanPage Pull to Refresh State Preservation', () {
    testWidgets('Refresh pada InputBahanPage tidak menghapus bahan yang sudah dipilih user', (tester) async {
      // User sudah memilih beberapa bahan
      IngredientService.instance.setSelectedIngredients(['Dada Ayam Fillet', 'Bawang Putih']);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            scrollBehavior: AppScrollBehavior(),
            home: InputBahanPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pastikan bahan terpilih terlihat
      expect(find.text('Dada Ayam Fillet'), findsWidgets);
      expect(find.text('Bawang Putih'), findsWidgets);

      // Tarik ke bawah untuk refresh pada area scrollable
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pump();
      await tester.pumpAndSettle();

      // Bahan terpilih HARUS tetap ada (tidak boleh ter-reset)
      expect(find.text('Dada Ayam Fillet'), findsWidgets);
      expect(find.text('Bawang Putih'), findsWidgets);
      expect(IngredientService.instance.selectedIngredients, containsAll(['Dada Ayam Fillet', 'Bawang Putih']));
    });
  });

  group('Halaman Nyata: EditProfilePage (Lengkapi Profil Kamu)', () {
    testWidgets('Tarik ke bawah pada EditProfilePage memuat ulang data profil dan memperbarui form', (tester) async {
      const mockProfile = UserProfile(
        fullName: 'Budi Santoso',
        gender: 'Laki-laki',
        age: 28,
        heightCm: 175,
        weightKg: 70,
        activityLevel: 2,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileProvider.overrideWith((ref) => Future.value(mockProfile)),
          ],
          child: const MaterialApp(
            scrollBehavior: AppScrollBehavior(),
            home: EditProfilePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Judul halaman di bagian atas
      expect(find.text('Lengkapi Profil Kamu'), findsOneWidget);

      // Tarik ke bawah untuk refresh
      await tester.fling(find.text('Lengkapi Profil Kamu'), const Offset(0, 300), 1000);
      await tester.pump();
      await tester.pumpAndSettle();

      // Nama profil dari server berhasil dimuat ulang ke controller
      expect(find.text('Budi Santoso'), findsOneWidget);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/services/bookmark_service.dart';
import 'package:smart_cook/presentation/explore/detail_resep_page.dart';
import 'package:smart_cook/presentation/profile/saved_recipes_page.dart';
import 'package:smart_cook/providers/app_providers.dart';

void main() {
  setUp(() {
    BookmarkService.instance.clearServerBacked();
    BookmarkService.instance.testUserIdProvider = null;
    BookmarkService.instance.testAddBookmark = null;
    BookmarkService.instance.testRemoveBookmark = null;
    BookmarkService.instance.testFetchBookmarkedRecipes = null;
  });

  tearDown(() {
    BookmarkService.instance.clearServerBacked();
    BookmarkService.instance.testUserIdProvider = null;
    BookmarkService.instance.testAddBookmark = null;
    BookmarkService.instance.testRemoveBookmark = null;
    BookmarkService.instance.testFetchBookmarkedRecipes = null;
  });

  group('BookmarkService Unit Tests', () {
    test('Melempar BookmarkAuthRequiredException saat user belum login', () async {
      BookmarkService.instance.testUserIdProvider = () => null;

      await expectLater(
        () => BookmarkService.instance.toggleRecipe(
          const SavedRecipe(
            recipeId: 101,
            name: 'Ayam Bakar',
            time: '5 Langkah',
            ingredients: '6 Bahan',
          ),
        ),
        throwsA(isA<BookmarkAuthRequiredException>()),
      );
      expect(BookmarkService.instance.isRecipeBookmarked(101), isFalse);
    });

    test('Menyimpan dan menghapus resep DB secara sinkron saat sudah login', () async {
      BookmarkService.instance.testUserIdProvider = () => 'user-123';
      final addedIds = <int>[];
      final removedIds = <int>[];
      BookmarkService.instance.testAddBookmark = (id, uid) async {
        addedIds.add(id);
      };
      BookmarkService.instance.testRemoveBookmark = (id, uid) async {
        removedIds.add(id);
      };

      const recipe = SavedRecipe(
        recipeId: 202,
        name: 'Soto Ayam',
        time: '6 Langkah',
        ingredients: '8 Bahan',
      );

      await BookmarkService.instance.toggleRecipe(recipe);
      expect(addedIds, equals([202]));
      expect(BookmarkService.instance.isRecipeBookmarked(202), isTrue);

      await BookmarkService.instance.toggleRecipe(recipe);
      expect(removedIds, equals([202]));
      expect(BookmarkService.instance.isRecipeBookmarked(202), isFalse);
    });

    test('Melakukan rollback status lokal jika server gagal menyimpan', () async {
      BookmarkService.instance.testUserIdProvider = () => 'user-123';
      BookmarkService.instance.testAddBookmark = (id, uid) async {
        throw Exception('Network error');
      };

      const recipe = SavedRecipe(
        recipeId: 303,
        name: 'Rendang Daging',
        time: '10 Langkah',
        ingredients: '12 Bahan',
      );

      await expectLater(
        () => BookmarkService.instance.toggleRecipe(recipe),
        throwsException,
      );
      expect(BookmarkService.instance.isRecipeBookmarked(303), isFalse);
    });
  });

  group('DetailResepPage Bookmark Widget Tests', () {
    testWidgets(
      'DetailResepPage menampilkan tombol bookmark dan dapat menyimpan/menghapus resep saat login',
      (tester) async {
        BookmarkService.instance.testUserIdProvider = () => 'user-123';
        BookmarkService.instance.testAddBookmark = (id, uid) async {};
        BookmarkService.instance.testRemoveBookmark = (id, uid) async {};

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              profileProvider.overrideWith((ref) => Future.value(null)),
              recipeReviewsProvider(404).overrideWith((ref) async => const []),
            ],
            child: const MaterialApp(
              home: DetailResepPage(
                title: 'Nasi Goreng Kampung',
                recipeId: 404,
                calories: 350,
                portions: 2,
                showReviews: false,
                ingredientList: ['Nasi', 'Telur'],
                stepList: [
                  {'title': '', 'description': 'Goreng telur dan nasi.'},
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bookmarkBtn = find.byKey(const ValueKey('detail_resep_bookmark_button'));
        expect(bookmarkBtn, findsOneWidget);
        expect(find.byIcon(Icons.bookmark_outline_rounded), findsOneWidget);

        await tester.tap(bookmarkBtn);
        await tester.pumpAndSettle();

        expect(BookmarkService.instance.isRecipeBookmarked(404), isTrue);
        expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

        await tester.tap(bookmarkBtn);
        await tester.pumpAndSettle();

        expect(BookmarkService.instance.isRecipeBookmarked(404), isFalse);
        expect(find.byIcon(Icons.bookmark_outline_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'DetailResepPage menampilkan prompt login jika user belum login saat menekan tombol simpan',
      (tester) async {
        BookmarkService.instance.testUserIdProvider = () => null;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              profileProvider.overrideWith((ref) => Future.value(null)),
              recipeReviewsProvider(505).overrideWith((ref) async => const []),
            ],
            child: const MaterialApp(
              home: DetailResepPage(
                title: 'Sup Jagung',
                recipeId: 505,
                calories: 200,
                showReviews: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('detail_resep_bookmark_button')));
        await tester.pumpAndSettle();

        expect(find.text('Masuk Akun Diperlukan'), findsOneWidget);
        expect(find.text('Masuk Sekarang'), findsOneWidget);
      },
    );
  });

  group('SavedRecipesPage Delete Button Widget Tests', () {
    testWidgets(
      'SavedRecipesPage mengganti titik tiga dengan ikon hapus dan menghapus resep setelah konfirmasi',
      (tester) async {
        BookmarkService.instance.testUserIdProvider = () => 'user-123';
        BookmarkService.instance.testAddBookmark = (id, uid) async {};
        final removedIds = <int>[];
        BookmarkService.instance.testRemoveBookmark = (id, uid) async {
          removedIds.add(id);
        };

        await BookmarkService.instance.toggleRecipe(
          const SavedRecipe(
            recipeId: 606,
            name: 'Bubur Udang',
            time: '4 Langkah',
            ingredients: '13 Bahan',
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: SavedRecipesPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bubur Udang'), findsOneWidget);
        // Titik tiga & panah kanan sudah dihilangkan, diganti tombol hapus saja
        expect(find.byIcon(Icons.more_vert_rounded), findsNothing);
        expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
        final deleteBtn = find.byKey(const ValueKey('delete_saved_recipe_606'));
        expect(deleteBtn, findsOneWidget);

        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();

        expect(find.text('Hapus dari Resep Disimpan?'), findsOneWidget);
        await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(removedIds, equals([606]));
        expect(BookmarkService.instance.isRecipeBookmarked(606), isFalse);
        expect(find.text('Bubur Udang'), findsNothing);
      },
    );
  });
}

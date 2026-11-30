import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/utils/ingredient_classifier.dart';

void main() {
  group('Unit Test: normalizeIngredientName', () {
    test('Membersihkan spasi berlebih dan huruf kapital', () {
      expect(normalizeIngredientName('  Garam  Dapur  '), 'garam dapur');
      expect(normalizeIngredientName('BAWANG   MERAH'), 'bawang merah');
      expect(normalizeIngredientName('\tcabai rawit\n'), 'cabai rawit');
    });
  });

  group('Unit Test: isSeasoning', () {
    test('Mengembalikan true untuk bumbu umum dan rempah dasar', () {
      const seasonings = [
        'Garam',
        'garam dapur',
        'Gula Pasir',
        'gula merah',
        'Merica',
        'Merica Bubuk',
        'Lada Hitam',
        'Ketumbar',
        'Kemiri',
        'Jahe',
        'Kunyit',
        'Lengkuas',
        'Serai',
        'Daun Salam',
        'Daun Jeruk',
        'Kecap Manis',
        'Saus Tiram',
        'Terasi',
        'Penyedap Rasa',
        'Kaldu Bubuk',
        'Cuka',
      ];

      for (final s in seasonings) {
        expect(isSeasoning(s), isTrue, reason: '$s seharusnya dianggap bumbu');
      }
    });

    test('Mengembalikan true untuk bawang dan cabai sebagai bumbu dasar', () {
      const aromatics = [
        'Bawang Merah',
        'Bawang Putih',
        'Bawang Bombai',
        'bawang bombay',
        'Cabai Rawit',
        'Cabai Merah',
        'cabe keriting',
        'cabai bubuk',
      ];

      for (final a in aromatics) {
        expect(isSeasoning(a), isTrue, reason: '$a seharusnya dianggap bumbu dasar');
      }
    });

    test('Mengembalikan true untuk bumbu dengan kata keterangan persiapan umum', () {
      expect(isSeasoning('bawang putih cincang'), isTrue);
      expect(isSeasoning('jahe geprek'), isTrue);
      expect(isSeasoning('kunyit parut'), isTrue);
      expect(isSeasoning('serai memar'), isTrue);
    });

    test('Memanfaatkan parameter category jika tersedia', () {
      // Jika category adalah Protein/Sayur, bahan tidak dianggap bumbu
      expect(isSeasoning('Bahan Eksotis', 'Protein dan Lauk'), isFalse);
      expect(isSeasoning('Bahan Eksotis', 'Sayuran Segar'), isFalse);
      expect(isSeasoning('Bahan Eksotis', 'Karbohidrat'), isFalse);

      // Jika category adalah Bumbu Dapur, bahan dianggap bumbu
      expect(isSeasoning('Bahan Eksotis', 'Bumbu Dapur'), isTrue);
    });

    test('Mengembalikan false untuk bahan utama (protein, karbo, sayuran)', () {
      const mainIngredients = [
        'Ayam',
        'Daging Ayam',
        'Daging Sapi',
        'Telur',
        'Telur Ayam',
        'Tahu',
        'Tahu Putih',
        'Tempe',
        'Beras',
        'Kentang',
        'Wortel',
        'Kangkung',
        'Ikan',
        'Udang',
      ];

      for (final m in mainIngredients) {
        expect(isSeasoning(m), isFalse, reason: '$m seharusnya dianggap bahan utama');
      }
    });

    test('Bawang goreng dan minyak bumbu dianggap bumbu', () {
      expect(isSeasoning('bawang goreng'), isTrue);
      expect(isSeasoning('bawang merah goreng'), isTrue);
      expect(isSeasoning('minyak bawang putih'), isTrue);
      expect(isSeasoning('minyak goreng'), isTrue);
    });

    test('Kasus Olahan Bahan Utama: olahan yang memuat nama bumbu tetap bahan utama', () {
      // Memuat kata bumbu/bawang tetapi merupakan lauk atau bahan utama
      expect(isSeasoning('kerupuk bawang'), isFalse, reason: 'kerupuk adalah makanan olahan/lauk');
      expect(isSeasoning('ayam bumbu rujak'), isFalse, reason: 'hidangan ayam adalah bahan utama');
      expect(isSeasoning('tahu cabai garam'), isFalse, reason: 'tahu adalah bahan utama');
    });

    test('Bahan tidak dikenal dianggap bahan utama (default safe)', () {
      expect(isSeasoning('Bahan Aneh Yang Belum Dikenal'), isFalse);
    });
  });

  group('Unit Test: hasMainIngredient & isOnlySeasonings', () {
    test('hasMainIngredient mengembalikan false jika kosong atau hanya bumbu', () {
      expect(hasMainIngredient([]), isFalse);
      expect(hasMainIngredient(['Garam']), isFalse);
      expect(hasMainIngredient(['Bawang Goreng']), isFalse);
      expect(hasMainIngredient(['Garam', 'Bawang Merah', 'Cabai Rawit']), isFalse);
      expect(hasMainIngredient(['Kunyit', 'Jahe', 'Lengkuas']), isFalse);
    });

    test('hasMainIngredient mengembalikan true jika ada minimal 1 bahan utama', () {
      expect(hasMainIngredient(['Ayam']), isTrue);
      expect(hasMainIngredient(['Garam', 'Ayam']), isTrue);
      expect(hasMainIngredient(['Garam', 'Bawang Merah', 'Telur Ayam']), isTrue);
      expect(hasMainIngredient(['Tahu Putih']), isTrue);
    });

    test('isOnlySeasonings mendeteksi kondisi hanya-bumbu secara akurat', () {
      expect(isOnlySeasonings([]), isFalse);
      expect(isOnlySeasonings(['Garam']), isTrue);
      expect(isOnlySeasonings(['Garam', 'Merica', 'Bawang Putih']), isTrue);
      expect(isOnlySeasonings(['Garam', 'Ayam']), isFalse);
      expect(isOnlySeasonings(['Ayam']), isFalse);
    });
  });
}

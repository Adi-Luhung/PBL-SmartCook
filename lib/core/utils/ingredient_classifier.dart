/// Utility untuk mengklasifikasikan bahan masakan menjadi bumbu (seasoning)
/// atau bahan utama (main ingredient).
///
/// Daftar kata kunci bumbu dapat diperluas secara mandiri melalui [kSeasoningKeywords].
library;

/// Normalisasi teks nama bahan: huruf kecil, pangkas spasi awal/akhir,
/// dan ganti beberapa spasi berurutan dengan satu spasi.
String normalizeIngredientName(String raw) {
  return raw.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Daftar kata kunci dan nama bumbu masakan Indonesia.
/// Kata kunci ini mencakup bumbu dasar, rempah-rempah, penyedap, saus, dan herba aromatik.
const Set<String> kSeasoningKeywords = {
  // Garam & Gula
  'garam',
  'garam dapur',
  'garam halus',
  'garam kasar',
  'garam beryodium',
  'gula',
  'gula pasir',
  'gula merah',
  'gula aren',
  'gula jawa',
  'gula batu',
  'gula kelapa',

  // Lada & Merica
  'merica',
  'merica bubuk',
  'merica putih',
  'merica hitam',
  'lada',
  'lada putih',
  'lada hitam',
  'lada bubuk',
  'garam & merica',
  'garam dan merica',

  // Bawang-bawangan dasar bumbu & taburan
  'bawang',
  'bawang merah',
  'bawang putih',
  'bawang bombai',
  'bawang bombay',
  'bawang merah & putih',
  'bawang merah dan putih',
  'bawang goreng',
  'bawang merah goreng',
  'bawang putih goreng',
  'bawang putih bubuk',
  'bawang bombai bubuk',
  'bawang bombay bubuk',
  'bawang prei',
  'bawang tunggal',
  'bawang putih tunggal',
  'bawang kucai',

  // Cabai-cabaian dasar bumbu
  'cabai',
  'cabe',
  'cabai rawit',
  'cabe rawit',
  'cabai merah',
  'cabe merah',
  'cabai hijau',
  'cabe hijau',
  'cabai keriting',
  'cabe keriting',
  'cabai bubuk',
  'cabe bubuk',
  'cabai merah besar',
  'cabe merah besar',
  'cabai merah keriting',
  'cabe merah keriting',
  'cabai kering',
  'cabe kering',

  // Rempah rimpang & herba aromatik
  'jahe',
  'jahe bubuk',
  'kunyit',
  'kunyit bubuk',
  'kunir',
  'lengkuas',
  'laos',
  'kencur',
  'temu kunci',
  'kunci',
  'serai',
  'sereh',
  'batang serai',
  'batang sereh',
  'daun salam',
  'daun jeruk',
  'daun jeruk purut',
  'daun kunyit',
  'daun serai',
  'daun pandan',
  'daun kari',

  // Rempah biji & rempah kering
  'ketumbar',
  'ketumbar bubuk',
  'kemiri',
  'kemiri sangrai',
  'pala',
  'biji pala',
  'pala bubuk',
  'cengkeh',
  'cengkih',
  'kapulaga',
  'jintan',
  'jinten',
  'kayu manis',
  'bunga lawang',
  'pekak',
  'adas',
  'kas-kas',

  // Saus, Kecap & Minyak perasa/masak
  'kecap',
  'kecap manis',
  'kecap asin',
  'kecap ikan',
  'kecap inggris',
  'saus',
  'saos',
  'saus tiram',
  'saos tiram',
  'saus sambal',
  'saos sambal',
  'saus tomat',
  'saos tomat',
  'saus teriyaki',
  'saus lada hitam',
  'saus bbq',
  'minyak',
  'minyak goreng',
  'minyak kelapa',
  'minyak sayur',
  'minyak sawit',
  'minyak zaitun',
  'minyak jagung',
  'minyak kanola',
  'minyak wijen',
  'minyak ikan',
  'minyak bawang',
  'minyak bawang putih',
  'minyak cabai',
  'chili oil',

  // Sambal & Pasta Bumbu
  'sambal',
  'sambal terasi',
  'sambal bajak',
  'sambal ulek',
  'sambal oelek',
  'sambal matah',
  'sambal ijo',
  'sambal cabai',
  'sambal cabe',
  'sambal bawang',
  'bumbu racik',
  'bumbu instan',
  'bumbu gulai',
  'bumbu rendang',
  'bumbu soto',
  'bumbu rawon',
  'bumbu kare',
  'bumbu kari',
  'bumbu opor',
  'bumbu balado',
  'bumbu halus',
  'bumbu kuning',
  'bumbu merah',
  'bumbu putih',

  // Taburan & Herba
  'seledri',
  'daun seledri',
  'wijen',
  'biji wijen',
  'wijen sangrai',
  'oregano',
  'basil',
  'rosemary',
  'thyme',
  'parsley',
  'daun ketumbar',

  // Asam, terasi & fermentasi
  'terasi',
  'belacan',
  'petis',
  'petis udang',
  'cuka',
  'cuka makan',
  'cuka apel',
  'cuka putih',
  'asam jawa',
  'air asam jawa',
  'asam kandis',
  'asam gelugur',

  // Penyedap, kaldu & pengembang
  'penyedap',
  'penyedap rasa',
  'micin',
  'msg',
  'vetsin',
  'kaldu',
  'kaldu bubuk',
  'kaldu ayam',
  'kaldu sapi',
  'kaldu jamur',
  'royco',
  'masako',
  'totole',
  'maggi',
  'vanili',
  'baking powder',
  'baking soda',
  'soda kue',
  'ragi',
};

/// Kata kunci indikator bahan utama (protein, karbohidrat, sayuran segar, lauk olahan).
/// Jika nama bahan memuat kata kunci ini (misalnya "ayam goreng", "kerupuk bawang"),
/// maka bahan tersebut TIDAK diklasifikasikan sebagai bumbu, melainkan bahan utama.
const Set<String> _kMainIngredientExceptions = {
  'ayam',
  'daging',
  'sapi',
  'kambing',
  'bebek',
  'ikan',
  'udang',
  'cumi',
  'kepiting',
  'telur',
  'tahu',
  'tempe',
  'nasi',
  'beras',
  'mie',
  'bihun',
  'pasta',
  'spageti',
  'makaroni',
  'kentang',
  'singkong',
  'ubi',
  'jagung',
  'roti',
  'kangkung',
  'bayam',
  'sawi',
  'wortel',
  'brokoli',
  'kubis',
  'kol',
  'buncis',
  'kacang panjang',
  'terong',
  'jamur',
  'labu',
  'pare',
  'tomat',
  'kerupuk',
  'keripik',
};

/// Kata kaldu yang diperbolehkan memuat kata "ayam" atau "sapi".
const Set<String> _kBrothSeasonings = {
  'kaldu ayam',
  'kaldu sapi',
  'kaldu jamur',
  'royco ayam',
  'royco sapi',
  'masako ayam',
  'masako sapi',
};

/// Menentukan apakah nama yang dinormalisasi cocok dengan kriteria bumbu.
bool _matchesSeasoning(String clean) {
  // 1. Cek kaldu spesifik (misal kaldu ayam / kaldu sapi)
  if (_kBrothSeasonings.contains(clean)) {
    return true;
  }

  // 2. Jika nama memuat indikator bahan utama (seperti ayam, telur, tahu, nasi, kerupuk),
  // bahan tersebut dianggap bahan utama (bukan bumbu).
  final words = clean.split(' ');
  for (final word in words) {
    if (_kMainIngredientExceptions.contains(word)) {
      return false;
    }
  }

  // 3. Pencocokan langsung dengan kumpulan kata kunci bumbu
  if (kSeasoningKeywords.contains(clean)) {
    return true;
  }

  // 3b. Minyak beraroma bumbu (misal: "minyak bawang", "minyak bawang putih")
  if (clean.startsWith('minyak ')) {
    final sub = clean.substring(7).trim();
    if (kSeasoningKeywords.contains(sub) || _matchesSeasoning(sub)) {
      return true;
    }
  }

  // 4. Pencocokan dengan menghilangkan kata keterangan olahan umum di akhir/awal
  // (misal: "bawang putih geprek", "jahe parut", "kunyit cincang", "serai memar", "bawang goreng")
  final stripped = clean
      .replaceAll(
        RegExp(
          r'\b(geprek|memar|cincang|iris|parut|halus|bubuk|ruas|siung|batang|lembar|butir|biji|goreng|sangrai|bakar|kering|segar|rajang|cacah|rebus|tumis)\b',
        ),
        '',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (stripped.isNotEmpty && kSeasoningKeywords.contains(stripped)) {
    return true;
  }

  // 5. Jika tidak cocok, anggap BAHAN UTAMA (agar user tidak terblokir secara keliru).
  return false;
}

/// Fungsi murni untuk memeriksa apakah suatu bahan merupakan bumbu dapur.
///
/// Jika [category] tersedia:
/// - Kategori protein, lauk, sayuran, buah, karbohidrat langsung dinyatakan BUKAN bumbu (`false`).
/// - Kategori bumbu/rempah/penyedap dinyatakan bumbu (`true`).
///
/// Jika [category] null atau tidak dikenal:
/// - Nama dinormalisasi dan dicocokkan dengan aturan kata kunci bumbu secara kata utuh.
/// - Bahan yang tidak dikenal dianggap BAHAN UTAMA (`false`).
bool isSeasoning(String name, [String? category]) {
  if (category != null && category.trim().isNotEmpty) {
    final cat = category.toLowerCase().trim();
    if (cat.contains('protein') ||
        cat.contains('lauk') ||
        cat.contains('daging') ||
        cat.contains('ikan') ||
        cat.contains('sayur') ||
        cat.contains('buah') ||
        cat.contains('karbo')) {
      return false;
    }
    if (cat.contains('bumbu') ||
        cat.contains('rempah') ||
        cat.contains('penyedap') ||
        cat.contains('seasoning')) {
      return true;
    }
  }

  final clean = normalizeIngredientName(name);
  if (clean.isEmpty) return false;

  return _matchesSeasoning(clean);
}

/// Fungsi murni untuk memeriksa apakah daftar bahan memiliki minimal satu bahan utama.
///
/// Jika [categoryLookup] diberikan, pengecekan dapat menggunakan kategori asli katalog.
/// Mengembalikan `true` jika terdapat minimal satu bahan yang BUKAN bumbu.
/// Mengembalikan `false` jika daftar kosong atau seluruh bahan merupakan bumbu.
bool hasMainIngredient(
  Iterable<String> names, [
  Map<String, String>? categoryLookup,
]) {
  return names.any((name) {
    final cat = categoryLookup?[normalizeIngredientName(name)];
    return !isSeasoning(name, cat);
  });
}

/// Fungsi penolong untuk memeriksa apakah bahan yang dipilih HANYA bumbu (tanpa bahan utama).
///
/// Mengembalikan `true` jika daftar tidak kosong dan semua bahan adalah bumbu.
bool isOnlySeasonings(
  Iterable<String> names, [
  Map<String, String>? categoryLookup,
]) {
  return names.isNotEmpty && !hasMainIngredient(names, categoryLookup);
}

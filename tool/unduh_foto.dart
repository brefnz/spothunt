// Jalankan dari folder project: dart run tool/unduh_foto.dart
// Mengganti ilustrasi dengan foto utama artikel Wikipedia.
import 'dart:convert';
import 'dart:io';

const folder = 'assets/images/spots';

// nama file -> judul artikel
const spots = {
  'masjid_raya_baiturrahman': 'Masjid Raya Baiturrahman',
  'danau_toba': 'Danau Toba',
  'istana_maimun': 'Istana Maimun',
  'jam_gadang': 'Jam Gadang',
  'ngarai_sianok': 'Ngarai Sianok',
  'lembah_harau': 'Lembah Harau',
  'candi_muara_takus': 'Candi Muara Takus',
  'jembatan_barelang': 'Jembatan Barelang',
  'jembatan_ampera': 'Jembatan Ampera',
  'gunung_kerinci': 'Gunung Kerinci',
  'pantai_tanjung_tinggi': 'Pantai Tanjung Tinggi',
  'benteng_marlborough': 'Benteng Marlborough',
  'taman_nasional_way_kambas': 'Taman Nasional Way Kambas',
  'kawah_putih': 'Kawah Putih',
  'gedung_sate': 'Gedung Sate',
  'kota_lama_semarang': 'Kota Lama Semarang',
  'candi_borobudur': 'Borobudur',
  'candi_prambanan': 'Prambanan',
  'jalan_malioboro': 'Jalan Malioboro',
  'pantai_parangtritis': 'Pantai Parangtritis',
  'gunung_bromo': 'Gunung Bromo',
  'kawah_ijen': 'Ijen',
  'tumpak_sewu': 'Air Terjun Tumpak Sewu',
  'pantai_sawarna': 'Pantai Sawarna',
  'tanah_lot': 'Tanah Lot',
  'tegallalang': 'Tegallalang, Gianyar',
  'pura_ulun_danu_beratan': 'Pura Ulun Danu Bratan',
  'gunung_rinjani': 'Gunung Rinjani',
  'pantai_kuta_mandalika': 'Mandalika',
  'pulau_padar': 'Pulau Padar',
  'danau_kelimutu': 'Kelimutu',
  'tugu_khatulistiwa': 'Tugu Khatulistiwa',
  'taman_nasional_tanjung_puting': 'Taman Nasional Tanjung Puting',
  'pasar_terapung_lok_baintan': 'Pasar Terapung Lok Baintan',
  'pulau_derawan': 'Pulau Derawan',
  'pantai_losari': 'Pantai Losari',
  'rammang_rammang': 'Rammang-Rammang',
  'londa': 'Londa',
  'bunaken': 'Bunaken',
  'pantai_bira': 'Pantai Bira',
  'danau_poso': 'Danau Poso',
  'benteng_belgica': 'Benteng Belgica',
  'raja_ampat': 'Kepulauan Raja Ampat',
  'danau_sentani': 'Danau Sentani',
};

final client = HttpClient()..userAgent = 'SpotHuntStudentProject/1.0 (tugas kuliah)';

Future<List<int>> get(Uri url) async {
  for (var attempt = 1; ; attempt++) {
    final response = await (await client.getUrl(url)).close();
    if (response.statusCode == 200) {
      return response.fold<List<int>>([], (all, part) => all..addAll(part));
    }
    await response.drain<void>();
    if (response.statusCode != 429 || attempt == 5) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    // Server minta pelan-pelan: tunggu dulu, lalu coba lagi.
    final wait =
        int.tryParse(response.headers.value('retry-after') ?? '') ??
        30 * attempt;
    stdout.writeln('       kena batas, tunggu $wait detik...');
    await Future<void>.delayed(Duration(seconds: wait));
  }
}

// Kata kunci cadangan kalau artikelnya tidak punya foto.
const keywords = {'Londa': 'Londa Toraja', 'Pantai Bira': 'Tanjung Bira beach'};

Future<(String, String)?> searchCommons(String query) async {
  final url = Uri.https('commons.wikimedia.org', '/w/api.php', {
    'action': 'query',
    'format': 'json',
    'generator': 'search',
    'gsrsearch': '$query filetype:bitmap',
    'gsrnamespace': '6',
    'gsrlimit': '1',
    'prop': 'imageinfo',
    'iiprop': 'url',
    'iiurlwidth': '960',
  });
  final json = jsonDecode(utf8.decode(await get(url))) as Map;
  final pages = json['query']?['pages'] as Map?;
  if (pages == null) return null;
  final info = (pages.values.first as Map)['imageinfo'][0] as Map;
  return (info['thumburl'] as String, info['descriptionurl'] as String);
}

/// Cari di Wikipedia Indonesia, lalu Inggris.
Future<(String, String)?> findPhoto(String title) async {
  for (final lang in ['id', 'en']) {
    final url = Uri.https('$lang.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'format': 'json',
      'redirects': '1',
      'prop': 'pageimages',
      'piprop': 'thumbnail|name',
      'pithumbsize': '960',
      'titles': title,
    });
    final json = jsonDecode(utf8.decode(await get(url))) as Map;
    final page = (json['query']['pages'] as Map).values.first as Map;
    final image = page['thumbnail']?['source'] as String?;
    final name = (page['pageimage'] as String? ?? '').toLowerCase();
    // Lewati peta, logo, dan lambang.
    if (image != null &&
        !RegExp(r'map|peta|logo|locator|lambang|\.svg').hasMatch(name)) {
      return (image, 'https://commons.wikimedia.org/wiki/File:${page['pageimage']}');
    }
  }
  return null;
}

Future<void> main() async {
  if (!Directory(folder).existsSync()) {
    stderr.writeln('Jalankan dari folder project (folder $folder tidak ada).');
    exit(1);
  }
  // Yang sudah berhasil sebelumnya dilewati.
  final source = File('foto_sumber.txt');
  final credits = source.existsSync()
      ? source.readAsLinesSync().where((l) => l.isNotEmpty).toList()
      : <String>[];
  final missing = <String>[];

  for (final MapEntry(key: file, value: title) in spots.entries) {
    if (credits.any((l) => l.startsWith('$title: '))) continue;
    try {
      final photo =
          await findPhoto(title) ?? await searchCommons(keywords[title] ?? title);
      if (photo == null) {
        missing.add(title);
      } else {
        final bytes = await get(Uri.parse(photo.$1));
        File('$folder/$file.jpg').writeAsBytesSync(bytes);
        credits.add('$title: ${photo.$2}');
        source.writeAsStringSync(credits.join('\n'));
        stdout.writeln('OK     $title');
      }
    } catch (e) {
      missing.add(title);
      stdout.writeln('GAGAL  $title: $e');
    }
    await Future<void>.delayed(const Duration(seconds: 6));
  }

  stdout.writeln('\nTotal ${credits.length} dari ${spots.length} foto.');
  if (missing.isNotEmpty) {
    stdout.writeln('Masih ilustrasi: ${missing.join(', ')}');
  }
  client.close();
}

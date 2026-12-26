import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';

/// Ganti sumber lagu cukup dengan membuat kelas baru turunan SumberLagu,
/// lalu ubah satu baris di main.dart.
abstract class SumberLagu {
  Future<List<MediaItem>> ambil();
}

/// Membaca assets/katalog.json. "url" boleh https://... atau asset:///assets/...
/// Isi hanya dengan audio yang kamu punya izinnya.
class SumberKatalog implements SumberLagu {
  @override
  Future<List<MediaItem>> ambil() async {
    final data = jsonDecode(await rootBundle.loadString('assets/katalog.json'))
        as List<dynamic>;
    return [
      for (final m in data)
        MediaItem(
          id: m['url'] as String,
          title: m['judul'] as String,
          artist: m['artis'] as String?,
          artUri: m['sampul'] == null ? null : Uri.parse(m['sampul'] as String),
        ),
    ];
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'umum.dart';

/// Lagu milik pengguna yang diambil dari HP. Disalin ke folder aplikasi.
Future<List<MediaItem>> muatLokal() async {
  final p = await SharedPreferences.getInstance();
  final data = jsonDecode(p.getString('lokal') ?? '[]') as List<dynamic>;
  final folder = await getApplicationDocumentsDirectory();
  return [
    for (final d in data)
      if (File('${folder.path}/${d['berkas']}').existsSync())
        _item('${folder.path}/${d['berkas']}', d['nama'] as String),
  ];
}

/// Nama berkas "Artis - Judul.mp3" dipisah otomatis.
MediaItem _item(String jalur, String nama) {
  final titik = nama.lastIndexOf('.');
  final polos = titik > 0 ? nama.substring(0, titik) : nama;
  final pisah = polos.indexOf(' - ');
  return MediaItem(
    id: Uri.file(jalur).toString(),
    title: pisah > 0 ? polos.substring(pisah + 3).trim() : polos,
    artist: pisah > 0 ? polos.substring(0, pisah).trim() : 'Dari HP',
  );
}

Future<void> tambahDariHp(BuildContext context) async {
  final pesan = ScaffoldMessenger.of(context);
  try {
    final pilihan = await openFiles(acceptedTypeGroups: const [
      XTypeGroup(label: 'Audio', mimeTypes: ['audio/*']),
    ]);
    if (pilihan.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    final data = jsonDecode(p.getString('lokal') ?? '[]') as List<dynamic>;
    final folder = await getApplicationDocumentsDirectory();
    final baru = <MediaItem>[];
    var n = 0;
    for (final f in pilihan) {
      final akhir = f.name.contains('.') ? f.name.split('.').last : 'mp3';
      final berkas = 'lagu-${DateTime.now().microsecondsSinceEpoch}-${n++}.$akhir';
      await f.saveTo('${folder.path}/$berkas');
      data.add({'berkas': berkas, 'nama': f.name});
      baru.add(_item('${folder.path}/$berkas', f.name));
    }
    await p.setString('lokal', jsonEncode(data));
    katalog.value = [...katalog.value, ...baru];
    pesan.showSnackBar(
        SnackBar(content: Text('${baru.length} lagu ditambahkan')));
  } catch (e) {
    debugPrint('Tambah lagu gagal: $e');
    pesan.showSnackBar(
        const SnackBar(content: Text('Lagu tidak bisa ditambahkan')));
  }
}

/// Menghapus salinan di Rayora. Berkas asli di HP tidak disentuh.
Future<void> hapusLokal(String id) async {
  final jalur = Uri.parse(id).toFilePath();
  final nama = jalur.split('/').last;
  final p = await SharedPreferences.getInstance();
  final data = jsonDecode(p.getString('lokal') ?? '[]') as List<dynamic>;
  data.removeWhere((d) => d['berkas'] == nama);
  await p.setString('lokal', jsonEncode(data));
  katalog.value = katalog.value.where((m) => m.id != id).toList();
  await pemutar.buangId(id, katalog.value);
  final f = File(jalur);
  if (await f.exists()) await f.delete();
}

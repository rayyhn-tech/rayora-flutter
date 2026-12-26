import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'akun.dart';
import 'umum.dart';

/// Naikkan setiap merilis APK baru.
const versiApp = 8;

/// Isi yang diatur admin di dashboard (dokumen musik/content).
final kabar = ValueNotifier<Map<String, dynamic>>(const {});

bool _sedangTampil = false;
bool _updateSudah = false;

Future<void> muatKabar() async {
  try {
    final c = jsonDecode(
        (await http.get(Uri.parse('$situs/__/firebase/init.json'))).body);
    final r = await http.get(Uri.parse(
        'https://firestore.googleapis.com/v1/projects/${c['projectId']}'
        '/databases/(default)/documents/musik/content?key=${c['apiKey']}'));
    if (r.statusCode != 200) return;
    final d = jsonDecode(utf8.decode(r.bodyBytes));
    kabar.value = jsonDecode(d['fields']['json']['stringValue'] as String)
        as Map<String, dynamic>;
  } catch (e) {
    debugPrint('Kabar gagal dimuat: $e');
  }
}

Map<String, dynamic> _bagian(String nama) {
  final v = kabar.value[nama];
  return v is Map<String, dynamic> ? v : const {};
}

Future<void> tampilkanKabar(BuildContext context) async {
  if (_sedangTampil || kabar.value.isEmpty) return;
  _sedangTampil = true;
  try {
    final up = _bagian('update');
    final ver = int.tryParse('${up['ver']}') ?? 0;
    final url = '${up['url'] ?? ''}';
    if (!_updateSudah && ver > versiApp && url.startsWith('https://')) {
      _updateSudah = true;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: panel,
          title: Text('Ada update versi $ver'),
          content: Text('${up['catatan'] ?? 'Versi baru sudah tersedia.'}\n\n'
              'Salin tautan, lalu buka di Chrome.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Nanti')),
            FilledButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: url));
                  Navigator.pop(context);
                },
                child: const Text('Salin tautan')),
          ],
        ),
      );
    }
    final um = _bagian('umum');
    final p = await SharedPreferences.getInstance();
    if (um['on'] == true &&
        '${um['isi'] ?? ''}'.isNotEmpty &&
        p.getString('umum') != '${um['id']}' &&
        context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: panel,
          scrollable: true,
          title: Text('${um['judul'] ?? 'Pengumuman'}'),
          content: Text('${um['isi']}'),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti')),
          ],
        ),
      );
      await p.setString('umum', '${um['id']}');
    }
  } finally {
    _sedangTampil = false;
  }
}

class BannerKabar extends StatelessWidget {
  const BannerKabar({super.key});

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, dynamic>>(
        valueListenable: kabar,
        builder: (context, _, __) {
          final b = _bagian('banner');
          if (b['on'] != true || '${b['judul'] ?? ''}'.isEmpty) {
            return const SizedBox.shrink();
          }
          final img = '${b['img'] ?? ''}';
          return Card(
            color: panel,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ListTile(
              leading: img.startsWith('https://')
                  ? Image.network(img,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.campaign_rounded, color: lime))
                  : const Icon(Icons.campaign_rounded, color: lime),
              title: Text('${b['judul']}'),
              subtitle: Text('${b['ket'] ?? ''}'),
            ),
          );
        },
      );
}

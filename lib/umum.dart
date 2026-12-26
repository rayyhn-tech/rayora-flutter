import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'lokal.dart';
import 'pemutar.dart';
import 'story.dart';

const lime = Color(0xFFBBEF1F);
const gelap = Color(0xFF0E0E0F);
const panel = Color(0xFF181819);
const garis = Color(0xFF282829);
const redup = Color(0xFFA7A7AB);
const tinta = Color(0xFFEFF8FF);
const pink = Color(0xFFFF0055);

late final Pemutar pemutar;

/// Lagu yang disukai, disimpan di perangkat.
final suka = ValueNotifier<Set<String>>({});

Future<void> muatSuka() async {
  final p = await SharedPreferences.getInstance();
  suka.value = (p.getStringList('suka') ?? const <String>[]).toSet();
}

Future<void> gantiSuka(String id) async {
  final baru = {...suka.value};
  if (!baru.remove(id)) baru.add(id);
  suka.value = baru;
  final p = await SharedPreferences.getInstance();
  await p.setStringList('suka', baru.toList());
}

/// Semua lagu dari sumber. Antrean pemutar bisa berbeda (misalnya playlist).
final katalog = ValueNotifier<List<MediaItem>>(const []);

/// Playlist buatan pengguna: nama -> daftar id lagu.
final daftarPutar = ValueNotifier<Map<String, List<String>>>({});

/// Berapa kali tiap lagu diputar (id -> jumlah).
final hitungan = ValueNotifier<Map<String, int>>({});

Future<void> muatHitungan() async {
  final p = await SharedPreferences.getInstance();
  final data = jsonDecode(p.getString('hitungan') ?? '{}') as Map<String, dynamic>;
  hitungan.value = data.cast<String, int>();
  riwayat.value = p.getStringList('riwayat') ?? const <String>[];
}

/// Id lagu yang terakhir diputar, terbaru di depan.
final riwayat = ValueNotifier<List<String>>(const []);

Future<void> catatPutar(String id) async {
  riwayat.value =
      [id, ...riwayat.value.where((x) => x != id)].take(10).toList();
  (await SharedPreferences.getInstance()).setStringList('riwayat', riwayat.value);
  hitungan.value = {...hitungan.value, id: (hitungan.value[id] ?? 0) + 1};
  final p = await SharedPreferences.getInstance();
  await p.setString('hitungan', jsonEncode(hitungan.value));
}

Future<void> muatDaftarPutar() async {
  final p = await SharedPreferences.getInstance();
  final data = jsonDecode(p.getString('playlist') ?? '{}') as Map<String, dynamic>;
  daftarPutar.value = {
    for (final e in data.entries) e.key: (e.value as List).cast<String>(),
  };
}

Future<void> simpanDaftarPutar(Map<String, List<String>> baru) async {
  daftarPutar.value = baru;
  final p = await SharedPreferences.getInstance();
  await p.setString('playlist', jsonEncode(baru));
}

/// Membuat playlist, mengembalikan namanya, atau null kalau dibatalkan.
Future<String?> buatPlaylist(BuildContext context) async {
  final nama = await showDialog<String>(
      context: context, builder: (_) => const _DialogNama());
  if (nama == null || nama.isEmpty) return null;
  if (!daftarPutar.value.containsKey(nama)) {
    await simpanDaftarPutar({...daftarPutar.value, nama: <String>[]});
  }
  return nama;
}

Future<String?> gantiNamaPlaylist(BuildContext context, String lama) async {
  final nama = await showDialog<String>(
      context: context, builder: (_) => _DialogNama(awal: lama));
  if (nama == null || nama.isEmpty || nama == lama) return null;
  if (daftarPutar.value.containsKey(nama)) return null;
  await simpanDaftarPutar({
    for (final e in daftarPutar.value.entries)
      e.key == lama ? nama : e.key: e.value,
  });
  return nama;
}

class _DialogNama extends StatefulWidget {
  const _DialogNama({this.awal = ''});

  final String awal;

  @override
  State<_DialogNama> createState() => _DialogNamaState();
}

class _DialogNamaState extends State<_DialogNama> {
  late final _teks = TextEditingController(text: widget.awal);

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  void _simpan() => Navigator.pop(context, _teks.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: panel,
        title: Text(widget.awal.isEmpty ? 'Playlist baru' : 'Ganti nama'),
        content: TextField(
          controller: _teks,
          autofocus: true,
          maxLength: 40,
          onSubmitted: (_) => _simpan(),
          decoration: const InputDecoration(hintText: 'Nama playlist'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(onPressed: _simpan, child: const Text('Simpan')),
        ],
      );
}

Future<void> tambahKePlaylist(BuildContext context, String id) async {
  const baru = '\u0000baru';
  var nama = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      backgroundColor: panel,
      title: const Text('Tambah ke playlist'),
      children: [
        for (final n in daftarPutar.value.keys)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(context, n), child: Text(n)),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, baru),
          child: const Text('+ Playlist baru', style: TextStyle(color: lime)),
        ),
      ],
    ),
  );
  if (nama == baru) {
    if (!context.mounted) return;
    nama = await buatPlaylist(context);
  }
  if (nama == null) return;
  final isi = daftarPutar.value[nama] ?? const <String>[];
  if (!isi.contains(id)) {
    await simpanDaftarPutar({...daftarPutar.value, nama: [...isi, id]});
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Ada di "$nama"')));
  }
}

Map<String, dynamic> dataLokal() => {
      'suka': suka.value.toList(),
      'playlist': daftarPutar.value,
      'hitungan': hitungan.value,
    };

/// Menggabungkan cadangan dengan data di HP (tidak ada yang dibuang).
Future<void> gabungData(Map<String, dynamic> d) async {
  final p = await SharedPreferences.getInstance();
  suka.value = {...suka.value, ...((d['suka'] as List?) ?? []).cast<String>()};
  await p.setStringList('suka', suka.value.toList());
  final daftar = {...daftarPutar.value};
  for (final e in ((d['playlist'] as Map?) ?? {}).entries) {
    final nama = e.key as String;
    daftar[nama] = <String>{
      ...?daftar[nama],
      ...(e.value as List).cast<String>(),
    }.toList();
  }
  await simpanDaftarPutar(daftar);
  final h = {...hitungan.value};
  for (final e in ((d['hitungan'] as Map?) ?? {}).entries) {
    final k = e.key as String, n = (e.value as num).toInt();
    if (n > (h[k] ?? 0)) h[k] = n;
  }
  hitungan.value = h;
  await p.setString('hitungan', jsonEncode(h));
}

Future<void> hapusDataLokal() async {
  final p = await SharedPreferences.getInstance();
  for (final k in ['suka', 'playlist', 'hitungan', 'riwayat']) {
    await p.remove(k);
  }
  suka.value = {};
  daftarPutar.value = {};
  hitungan.value = {};
  riwayat.value = const [];
}

class Sampul extends StatelessWidget {
  const Sampul(this.lagu, {super.key, this.ukuran = 52, this.sudut = 12});

  final MediaItem lagu;
  final double ukuran;
  final double sudut;

  @override
  Widget build(BuildContext context) {
    const warna = [pink, Color(0xFF6A2CFF), Color(0xFF0B6E63), Color(0xFF2742A8)];
    final dasar = warna[lagu.id.hashCode.abs() % warna.length];
    final polos = Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [dasar, panel],
        ),
      ),
      child: Icon(Icons.music_note_rounded, color: lime, size: ukuran * .45),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(sudut),
      child: lagu.artUri == null
          ? polos
          : Image.network(
              lagu.artUri.toString(),
              width: ukuran,
              height: ukuran,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => polos,
            ),
    );
  }
}

class TombolSuka extends StatelessWidget {
  const TombolSuka(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
        valueListenable: suka,
        builder: (context, s, _) => IconButton(
          tooltip: s.contains(id) ? 'Batal suka' : 'Suka',
          onPressed: () => gantiSuka(id),
          icon: Icon(
            s.contains(id)
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: s.contains(id) ? pink : redup,
          ),
        ),
      );
}

class BarisLagu extends StatelessWidget {
  const BarisLagu(this.lagu, {super.key, this.daftar, this.hapus});

  final MediaItem lagu;

  /// Antrean yang diputar saat baris ditekan. Kosong berarti semua lagu.
  final List<MediaItem>? daftar;

  /// Kalau diisi, menu menampilkan "Hapus dari playlist".
  final VoidCallback? hapus;

  @override
  Widget build(BuildContext context) => StreamBuilder<MediaItem?>(
        stream: pemutar.mediaItem,
        builder: (context, s) => ListTile(
          contentPadding: const EdgeInsets.only(left: 16, right: 8),
          leading: Sampul(lagu),
          title: Text(
            lagu.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: s.data?.id == lagu.id ? lime : tinta,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(lagu.artist ?? '',
              maxLines: 1, style: const TextStyle(color: redup)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            TombolSuka(lagu.id),
            PopupMenuButton<String>(
              tooltip: 'Menu lagu',
              color: panel,
              onSelected: (v) {
                switch (v) {
                  case 'berikutnya':
                    pemutar.sisipkan(lagu, berikutnya: true);
                  case 'antre':
                    pemutar.sisipkan(lagu, berikutnya: false);
                  case 'tambah':
                    tambahKePlaylist(context, lagu.id);
                  case 'story':
                    Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => HalamanStory(lagu)));
                  case 'hapus':
                    hapus?.call();
                  case 'buang':
                    hapusLokal(lagu.id);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                    value: 'berikutnya', child: Text('Putar berikutnya')),
                const PopupMenuItem(
                    value: 'antre', child: Text('Tambah ke antrean')),
                const PopupMenuItem(
                    value: 'tambah', child: Text('Tambah ke playlist')),
                const PopupMenuItem(
                    value: 'story', child: Text('Kartu untuk Story')),
                if (hapus != null)
                  const PopupMenuItem(
                      value: 'hapus', child: Text('Hapus dari playlist')),
                if (lagu.id.startsWith('file:'))
                  const PopupMenuItem(
                      value: 'buang', child: Text('Hapus dari Rayora')),
              ],
            ),
          ]),
          onTap: () => pemutar.putarDari(daftar ?? katalog.value, lagu.id),
        ),
      );
}

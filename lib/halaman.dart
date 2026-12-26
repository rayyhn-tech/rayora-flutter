import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'artis.dart';
import 'kabar.dart';
import 'lokal.dart';
import 'mini.dart';
import 'pengaturan.dart';
import 'umum.dart';
import 'wrapped.dart';

Widget _judul(String teks) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(teks,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
    );

class _Kosong extends StatelessWidget {
  const _Kosong(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Text(teks,
            textAlign: TextAlign.center,
            style: const TextStyle(color: redup)),
      );
}

class HalamanBeranda extends StatelessWidget {
  const HalamanBeranda({super.key});

  String get _salam {
    final jam = DateTime.now().hour;
    if (jam < 11) return 'Selamat pagi';
    if (jam < 15) return 'Selamat siang';
    if (jam < 19) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<MediaItem>>(
        valueListenable: katalog,
        builder: (context, lagu, _) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Row(children: [
                  Image.asset('assets/logo.png', width: 42, height: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_salam,
                          style:
                              const TextStyle(color: redup, fontSize: 12)),
                      const Text('Rayora',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  )),
                  IconButton(
                    tooltip: 'Pengaturan',
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => const HalamanPengaturan())),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ]),
              ),
              const BannerKabar(),
              const BannerWrapped(),
              if (lagu.isEmpty) const _Kosong('Belum ada lagu'),
              GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 2.8,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final m in lagu.take(6))
                    Material(
                      color: panel,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => pemutar.putarDari(lagu, m.id),
                        child: Row(children: [
                          Sampul(m, ukuran: 56, sudut: 0),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(m.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                    ),
                ],
              ),
              const _Terakhir(),
              if (lagu.isNotEmpty) _judul('Rekomendasi'),
              for (final m in lagu) BarisLagu(m),
            ],
          );
        },
      );
}

class _Terakhir extends StatelessWidget {
  const _Terakhir();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([riwayat, katalog]),
        builder: (context, _) {
          final lagu = [
            for (final id in riwayat.value)
              ...katalog.value.where((m) => m.id == id),
          ];
          if (lagu.isEmpty) return const SizedBox.shrink();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _judul('Terakhir diputar'),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: lagu.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) => InkWell(
                  onTap: () => pemutar.putarDari(katalog.value, lagu[i].id),
                  child: SizedBox(
                    width: 110,
                    child: Column(children: [
                      Sampul(lagu[i], ukuran: 110, sudut: 16),
                      const SizedBox(height: 6),
                      Text(lagu[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
                ),
              ),
            ),
          ]);
        },
      );
}

class HalamanCari extends StatefulWidget {
  const HalamanCari({super.key});

  @override
  State<HalamanCari> createState() => _HalamanCariState();
}

class _HalamanCariState extends State<HalamanCari> {
  String _kata = '';

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<MediaItem>>(
        valueListenable: katalog,
        builder: (context, semua, _) {
          final k = _kata.trim().toLowerCase();
          final hasil = semua
              .where((m) =>
                  '${m.title} ${m.artist ?? ''}'.toLowerCase().contains(k))
              .toList();
          return ListView(children: [
            _judul('Cari'),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (v) => setState(() => _kata = v),
                decoration: InputDecoration(
                  hintText: 'Mau dengar lagu apa?',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: panel,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            if (hasil.isEmpty) const _Kosong('Lagu tidak ditemukan'),
            for (final m in hasil) BarisLagu(m),
          ]);
        },
      );
}

class HalamanKoleksi extends StatelessWidget {
  const HalamanKoleksi({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([katalog, suka, daftarPutar]),
        builder: (context, _) {
          final favorit = katalog.value
              .where((m) => suka.value.contains(m.id))
              .toList();
          final artis = {for (final m in katalog.value) m.artist ?? ''}
            ..remove('');
          return ListView(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: FilledButton.icon(
                onPressed: () => tambahDariHp(context),
                icon: const Icon(Icons.file_upload_rounded),
                label: const Text('Tambah lagu dari HP'),
              ),
            ),
            _judul('Playlist'),
            ListTile(
              leading: const Icon(Icons.add_box_rounded, color: lime, size: 40),
              title: const Text('Buat playlist'),
              onTap: () => buatPlaylist(context),
            ),
            for (final e in daftarPutar.value.entries)
              ListTile(
                leading: const Icon(Icons.queue_music_rounded,
                    color: redup, size: 40),
                title: Text(e.key),
                subtitle: Text('${e.value.length} lagu',
                    style: const TextStyle(color: redup)),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => HalamanPlaylist(e.key))),
              ),
            _judul('Musik Favorit'),
            if (favorit.isEmpty)
              const _Kosong('Tekan ikon hati untuk menyimpan lagu di sini'),
            for (final m in favorit) BarisLagu(m, daftar: favorit),
            _judul('Artis'),
            for (final a in artis)
              ListTile(
                leading: const CircleAvatar(
                    backgroundColor: panel,
                    child: Icon(Icons.person_rounded, color: lime)),
                title: Text(a),
                onTap: () => Navigator.push(context,
                    MaterialPageRoute<void>(builder: (_) => HalamanArtis(a))),
              ),
          ]);
        },
      );
}

class HalamanPlaylist extends StatelessWidget {
  const HalamanPlaylist(this.nama, {super.key});

  final String nama;

  Future<void> _hapusPlaylist(BuildContext context) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: Text('Hapus "$nama"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true || !context.mounted) return;
    Navigator.pop(context);
    await simpanDaftarPutar({...daftarPutar.value}..remove(nama));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: gelap,
          title: Text(nama),
          actions: [
            IconButton(
                tooltip: 'Ganti nama',
                onPressed: () async {
                  final baru = await gantiNamaPlaylist(context, nama);
                  if (baru == null || !context.mounted) return;
                  Navigator.pushReplacement(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => HalamanPlaylist(baru)));
                },
                icon: const Icon(Icons.edit_rounded)),
            IconButton(
                tooltip: 'Hapus playlist',
                onPressed: () => _hapusPlaylist(context),
                icon: const Icon(Icons.delete_outline_rounded)),
          ],
        ),
        body: ListenableBuilder(
          listenable: Listenable.merge([katalog, daftarPutar]),
          builder: (context, _) {
            final ids = daftarPutar.value[nama] ?? const <String>[];
            final lagu = [
              for (final id in ids) ...katalog.value.where((m) => m.id == id),
            ];
            if (lagu.isEmpty) {
              return const _Kosong(
                  'Masih kosong. Tambahkan lewat menu titik tiga di lagu.');
            }
            return ListView(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: () => pemutar.putarDari(lagu, lagu.first.id),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Putar semua'),
                ),
              ),
              for (final m in lagu)
                BarisLagu(
                  m,
                  daftar: lagu,
                  hapus: () => simpanDaftarPutar({
                    ...daftarPutar.value,
                    nama: [...ids]..remove(m.id),
                  }),
                ),
            ]);
          },
        ),
        bottomNavigationBar: const SafeArea(child: MiniPlayer()),
      );
}

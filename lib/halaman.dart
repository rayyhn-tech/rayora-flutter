import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'umum.dart';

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
  Widget build(BuildContext context) => StreamBuilder<List<MediaItem>>(
        stream: pemutar.queue,
        builder: (context, s) {
          final lagu = s.data ?? const <MediaItem>[];
          return ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Row(children: [
                  Image.asset('assets/logo.png', width: 42, height: 42),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_salam,
                          style:
                              const TextStyle(color: redup, fontSize: 12)),
                      const Text('Rayora',
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ]),
              ),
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
                        onTap: () => pemutar.putar(m.id),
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
              if (lagu.isNotEmpty) _judul('Rekomendasi'),
              for (final m in lagu) BarisLagu(m),
            ],
          );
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
  Widget build(BuildContext context) => StreamBuilder<List<MediaItem>>(
        stream: pemutar.queue,
        builder: (context, s) {
          final k = _kata.trim().toLowerCase();
          final hasil = (s.data ?? const <MediaItem>[])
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
  Widget build(BuildContext context) => StreamBuilder<List<MediaItem>>(
        stream: pemutar.queue,
        builder: (context, s) => ValueListenableBuilder<Set<String>>(
          valueListenable: suka,
          builder: (context, disukai, _) {
            final lagu = (s.data ?? const <MediaItem>[])
                .where((m) => disukai.contains(m.id))
                .toList();
            return ListView(children: [
              _judul('Musik Favorit'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('${lagu.length} lagu',
                    style: const TextStyle(color: redup)),
              ),
              if (lagu.isEmpty)
                const _Kosong('Tekan ikon hati untuk menyimpan lagu di sini'),
              for (final m in lagu) BarisLagu(m),
            ]);
          },
        ),
      );
}

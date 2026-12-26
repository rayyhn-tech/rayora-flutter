import 'package:flutter/material.dart';

import 'umum.dart';

class BannerWrapped extends StatelessWidget {
  const BannerWrapped({super.key});

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, int>>(
        valueListenable: hitungan,
        builder: (context, h, _) {
          if (h.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Material(
              color: lime,
              borderRadius: BorderRadius.circular(20),
              child: ListTile(
                leading: Image.asset('assets/logo.png', width: 44, height: 44),
                title: const Text('RAYORA WRAPPED',
                    style: TextStyle(
                        color: gelap, fontWeight: FontWeight.w900)),
                subtitle: const Text('Lihat cerita musikmu',
                    style: TextStyle(color: gelap)),
                trailing:
                    const Icon(Icons.arrow_forward_rounded, color: gelap),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => const HalamanWrapped())),
              ),
            ),
          );
        },
      );
}

class HalamanWrapped extends StatelessWidget {
  const HalamanWrapped({super.key});

  Widget _kartu(Color warna, Color teks, String judul, List<String> baris) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            color: warna, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul,
                style: TextStyle(color: teks, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final b in baris)
              Text(b,
                  style: TextStyle(
                      color: teks,
                      fontSize: 24,
                      fontWeight: FontWeight.w900)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final h = hitungan.value;
    final lagu = katalog.value.where((m) => h[m.id] != null).toList()
      ..sort((a, b) => h[b.id]!.compareTo(h[a.id]!));
    final artis = <String, int>{};
    for (final m in lagu) {
      final n = m.artist ?? 'Tanpa nama';
      artis[n] = (artis[n] ?? 0) + h[m.id]!;
    }
    final top = artis.keys.toList()
      ..sort((a, b) => artis[b]!.compareTo(artis[a]!));
    final total = h.values.fold<int>(0, (a, b) => a + b);
    return Scaffold(
      appBar: AppBar(backgroundColor: gelap),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Image.asset('assets/logo.png', height: 80),
        const SizedBox(height: 8),
        const Text('Wrapped kamu',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 20),
        if (lagu.isEmpty)
          const Text('Putar beberapa lagu dulu.',
              textAlign: TextAlign.center, style: TextStyle(color: redup))
        else ...[
          _kartu(lime, gelap, 'KAMU MEMUTAR LAGU', ['$total kali']),
          _kartu(pink, Colors.white, 'LAGU TERATAS', [
            for (var i = 0; i < lagu.length && i < 3; i++)
              '${i + 1}. ${lagu[i].title}',
          ]),
          _kartu(const Color(0xFF6A2CFF), Colors.white, 'ARTIS TERATAS',
              top.take(3).toList()),
        ],
      ]),
    );
  }
}

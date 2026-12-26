import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'mini.dart';
import 'umum.dart';

class HalamanArtis extends StatelessWidget {
  const HalamanArtis(this.nama, {super.key});

  final String nama;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: gelap, title: Text(nama)),
        body: ValueListenableBuilder<List<MediaItem>>(
          valueListenable: katalog,
          builder: (context, semua, _) {
            final lagu = semua.where((m) => m.artist == nama).toList();
            return ListView(children: [
              if (lagu.isNotEmpty) ...[
                const SizedBox(height: 16),
                Center(child: Sampul(lagu.first, ukuran: 140, sudut: 140)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: () => pemutar.putarDari(lagu, lagu.first.id),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('Putar ${lagu.length} lagu'),
                  ),
                ),
              ],
              for (final m in lagu) BarisLagu(m, daftar: lagu),
            ]);
          },
        ),
        bottomNavigationBar: const SafeArea(child: MiniPlayer()),
      );
}

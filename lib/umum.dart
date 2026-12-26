import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pemutar.dart';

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
  const BarisLagu(this.lagu, {super.key});

  final MediaItem lagu;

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
          trailing: TombolSuka(lagu.id),
          onTap: () => pemutar.putar(lagu.id),
        ),
      );
}

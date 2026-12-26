import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'umum.dart';

class _Baris {
  const _Baris(this.waktu, this.teks);

  final Duration? waktu;
  final String teks;
}

Future<List<_Baris>> _cari(MediaItem m) async {
  final r = await http
      .get(Uri.https('lrclib.net', '/api/search',
          {'track_name': m.title, 'artist_name': m.artist ?? ''}))
      .timeout(const Duration(seconds: 15));
  final data = jsonDecode(utf8.decode(r.bodyBytes)) as List<dynamic>;
  if (data.isEmpty) return const [];
  final pilih = data.firstWhere((d) => d['syncedLyrics'] != null,
      orElse: () => data.first) as Map<String, dynamic>;
  final sinkron = pilih['syncedLyrics'] as String?;
  if (sinkron != null) {
    final pola = RegExp(r'^\[(\d+):(\d+(?:\.\d+)?)\]\s?(.*)$');
    return [
      for (final b in sinkron.split('\n'))
        if (pola.firstMatch(b) case final c?)
          _Baris(
            Duration(
                milliseconds: (int.parse(c[1]!) * 60000 +
                        double.parse(c[2]!) * 1000)
                    .round()),
            c[3]!,
          ),
    ];
  }
  final polos = pilih['plainLyrics'] as String?;
  return [for (final b in polos?.split('\n') ?? const <String>[]) _Baris(null, b)];
}

/// Baris lirik tanpa waktu, dipakai kartu Story.
Future<List<String>> teksLirik(MediaItem m) async => [
      for (final b in await _cari(m))
        if (b.teks.trim().isNotEmpty) b.teks.trim(),
    ];

class HalamanLirik extends StatefulWidget {
  const HalamanLirik(this.lagu, {super.key});

  final MediaItem lagu;

  @override
  State<HalamanLirik> createState() => _HalamanLirikState();
}

class _HalamanLirikState extends State<HalamanLirik> {
  late final Future<List<_Baris>> _data = _cari(widget.lagu);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: gelap, title: Text(widget.lagu.title)),
        body: FutureBuilder<List<_Baris>>(
          future: _data,
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final baris = s.data ?? const <_Baris>[];
            if (baris.isEmpty) {
              return const Center(
                  child: Text('Lirik tidak ditemukan',
                      style: TextStyle(color: redup)));
            }
            return StreamBuilder<Duration>(
              stream: AudioService.position,
              builder: (context, p) {
                final kini = p.data ?? Duration.zero;
                // Sorot hanya kalau lagu yang dibuka memang sedang diputar.
                final cocok = pemutar.mediaItem.value?.id == widget.lagu.id;
                var aktif = -1;
                for (var i = 0; cocok && i < baris.length; i++) {
                  final w = baris[i].waktu;
                  if (w != null && w <= kini) aktif = i;
                }
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    for (var i = 0; i < baris.length; i++)
                      InkWell(
                        onTap: cocok && baris[i].waktu != null
                            ? () => pemutar.seek(baris[i].waktu!)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            baris[i].teks,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: i == aktif ? lime : redup,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      );
}

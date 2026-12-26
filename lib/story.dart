import 'dart:ui' as ui;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import 'lirik.dart';
import 'umum.dart';

/// Kartu 9:16 berisi lagu, untuk dibagikan ke Story.
class HalamanStory extends StatefulWidget {
  const HalamanStory(this.lagu, {super.key});

  final MediaItem lagu;

  @override
  State<HalamanStory> createState() => _HalamanStoryState();
}

class _HalamanStoryState extends State<HalamanStory> {
  final _kunci = GlobalKey();
  int _warna = 0;
  bool _sibuk = false;
  List<String> _lirik = const [];

  Future<void> _pilihLirik() async {
    final pesan = ScaffoldMessenger.of(context);
    var semua = const <String>[];
    try {
      semua = await teksLirik(widget.lagu);
    } catch (e) {
      debugPrint('Lirik: $e');
    }
    if (!mounted) return;
    if (semua.isEmpty) {
      pesan.showSnackBar(
          const SnackBar(content: Text('Lirik tidak ditemukan')));
      return;
    }
    final dipilih = <int>{};
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: panel,
      builder: (context) => StatefulBuilder(
        builder: (context, ubah) => ListView(children: [
          const ListTile(title: Text('Pilih maksimal 4 baris')),
          for (var i = 0; i < semua.length; i++)
            CheckboxListTile(
              value: dipilih.contains(i),
              title: Text(semua[i]),
              onChanged: (v) => ubah(() {
                if (v == true && dipilih.length < 4) {
                  dipilih.add(i);
                } else {
                  dipilih.remove(i);
                }
              }),
            ),
        ]),
      ),
    );
    if (mounted) {
      final urut = dipilih.toList()..sort();
      setState(() => _lirik = [for (final i in urut) semua[i]]);
    }
  }

  static const _pilihan = [pink, Color(0xFF6A2CFF), Color(0xFF0B6E63), panel];

  Future<void> _bagikan() async {
    setState(() => _sibuk = true);
    final pesan = ScaffoldMessenger.of(context);
    try {
      final kartu =
          _kunci.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final gambar = await kartu.toImage(pixelRatio: 4);
      final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
      gambar.dispose();
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(data!.buffer.asUint8List(), mimeType: 'image/png'),
        ],
        fileNameOverrides: const ['rayora.png'],
      ));
    } catch (e) {
      debugPrint('Bagikan gagal: $e');
      pesan.showSnackBar(
          const SnackBar(content: Text('Kartu tidak bisa dibagikan')));
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            backgroundColor: gelap, title: const Text('Kartu untuk Story')),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _kunci,
                    child: Container(
                      width: 270,
                      height: 480,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_pilihan[_warna], gelap],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Sampul(widget.lagu,
                              ukuran: _lirik.isEmpty ? 190 : 110, sudut: 20),
                          const SizedBox(height: 24),
                          Text(widget.lagu.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: tinta,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 6),
                          Text(widget.lagu.artist ?? '',
                              style: const TextStyle(color: tinta)),
                          for (final baris in _lirik)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(baris,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: tinta,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                            ),
                          const SizedBox(height: 24),
                          Image.asset('assets/logo.png', height: 40),
                          const Text('Rayora',
                              style: TextStyle(
                                  color: lime, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _pilihan.length; i++)
                IconButton(
                  tooltip: 'Warna ${i + 1}',
                  onPressed: () => setState(() => _warna = i),
                  icon: Icon(
                      i == _warna ? Icons.check_circle : Icons.circle,
                      color: i == 3 ? redup : _pilihan[i]),
                ),
            ]),
            TextButton.icon(
              onPressed: _pilihLirik,
              icon: const Icon(Icons.lyrics_outlined),
              label: const Text('Pilih lirik'),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _sibuk ? null : _bagikan,
                icon: const Icon(Icons.share_rounded),
                label: const Text('Bagikan'),
              ),
            ),
          ]),
        ),
      );
}

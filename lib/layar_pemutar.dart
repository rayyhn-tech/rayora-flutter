import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'antrean.dart';
import 'ekualiser.dart';
import 'lirik.dart';
import 'story.dart';
import 'tampilan.dart';
import 'umum.dart';

String _waktu(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

class LayarPemutar extends StatefulWidget {
  const LayarPemutar({super.key});

  @override
  State<LayarPemutar> createState() => _LayarPemutarState();
}

class _LayarPemutarState extends State<LayarPemutar>
    with SingleTickerProviderStateMixin {
  late final _putaran =
      AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void dispose() {
    _putaran.dispose();
    super.dispose();
  }

  void _antrean() => showModalBottomSheet<void>(
        context: context,
        backgroundColor: panel,
        builder: (_) => const LembarAntrean(),
      );

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width;
    final tinggi = MediaQuery.sizeOf(context).height;
    final piring = (lebar * .74).clamp(120.0, tinggi * .34).toDouble();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: gelap,
        leading: IconButton(
          tooltip: 'Tutup',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
        ),
        actions: [
          StreamBuilder<MediaItem?>(
            stream: pemutar.mediaItem,
            builder: (context, s) => IconButton(
              tooltip: 'Kartu untuk Story',
              onPressed: s.data == null
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => HalamanStory(s.data!))),
              icon: const Icon(Icons.ios_share_rounded),
            ),
          ),
          IconButton(
              tooltip: 'Ekualiser',
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => const HalamanEkualiser())),
              icon: const Icon(Icons.equalizer_rounded)),
          IconButton(
              tooltip: 'Antrean',
              onPressed: _antrean,
              icon: const Icon(Icons.queue_music_rounded)),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<MediaItem?>(
          stream: pemutar.mediaItem,
          builder: (context, s) {
            final m = s.data;
            if (m == null) return const SizedBox.shrink();
            return StreamBuilder<PlaybackState>(
              stream: pemutar.playbackState,
              builder: (context, st) {
                final state = st.data;
                final main = state?.playing ?? false;
                if (main && !_putaran.isAnimating) _putaran.repeat();
                if (!main && _putaran.isAnimating) _putaran.stop();
                final acak =
                    state?.shuffleMode == AudioServiceShuffleMode.all;
                final ulang =
                    state?.repeatMode ?? AudioServiceRepeatMode.none;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(children: [
                    const Spacer(),
                    if (gayaPiringan.value)
                      RotationTransition(
                        turns: _putaran,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black,
                            border: Border.all(color: garis, width: 2),
                          ),
                          child: Sampul(m, ukuran: piring, sudut: piring),
                        ),
                      )
                    else
                      Sampul(m, ukuran: piring, sudut: 24),
                    const Spacer(),
                    Row(children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 22, fontWeight: FontWeight.w800)),
                            Text(m.artist ?? '',
                                maxLines: 1,
                                style: const TextStyle(color: redup)),
                          ],
                        ),
                      ),
                      TombolSuka(m.id),
                    ]),
                    const SizedBox(height: 8),
                    Geser(m),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'Acak',
                          onPressed: () => pemutar.setShuffleMode(acak
                              ? AudioServiceShuffleMode.none
                              : AudioServiceShuffleMode.all),
                          icon: Icon(Icons.shuffle_rounded,
                              color: acak ? lime : redup),
                        ),
                        IconButton(
                          tooltip: 'Sebelumnya',
                          iconSize: 38,
                          onPressed: pemutar.skipToPrevious,
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        IconButton.filled(
                          tooltip: main ? 'Jeda' : 'Putar',
                          iconSize: 42,
                          padding: const EdgeInsets.all(14),
                          onPressed: main ? pemutar.pause : pemutar.play,
                          icon: Icon(main
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded),
                        ),
                        IconButton(
                          tooltip: 'Berikutnya',
                          iconSize: 38,
                          onPressed: pemutar.skipToNext,
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                        IconButton(
                          tooltip: 'Ulangi',
                          onPressed: () => pemutar.setRepeatMode(switch (ulang) {
                            AudioServiceRepeatMode.none =>
                              AudioServiceRepeatMode.all,
                            AudioServiceRepeatMode.all =>
                              AudioServiceRepeatMode.one,
                            _ => AudioServiceRepeatMode.none,
                          }),
                          icon: Icon(
                            ulang == AudioServiceRepeatMode.one
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: ulang == AudioServiceRepeatMode.none
                                ? redup
                                : lime,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => HalamanLirik(m))),
                          icon: const Icon(Icons.lyrics_outlined),
                          label: const Text('Lirik'),
                        ),
                        PopupMenuButton<int>(
                          tooltip: 'Timer tidur',
                          color: panel,
                          onSelected: pemutar.aturTimer,
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 15, child: Text('15 menit')),
                            PopupMenuItem(value: 30, child: Text('30 menit')),
                            PopupMenuItem(value: 60, child: Text('60 menit')),
                            PopupMenuItem(
                                value: -1, child: Text('Setelah lagu ini')),
                            PopupMenuItem(value: 0, child: Text('Matikan')),
                          ],
                          child: ValueListenableBuilder<int>(
                            valueListenable: pemutar.timer,
                            builder: (context, t, _) => Padding(
                              padding: const EdgeInsets.all(8),
                              child: Row(children: [
                                Icon(Icons.bedtime_outlined,
                                    color: t != 0 ? lime : redup),
                                const SizedBox(width: 6),
                                Text(t > 0 ? '$t mnt' : (t < 0 ? 'Lagu ini' : 'Timer')),
                              ]),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            const pilihan = [1.0, 1.25, 1.5, 0.75];
                            final i = pilihan.indexOf(state?.speed ?? 1.0);
                            pemutar.setSpeed(pilihan[(i + 1) % pilihan.length]);
                          },
                          child: Text('${state?.speed ?? 1.0}x'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ]),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class Geser extends StatelessWidget {
  const Geser(this.lagu, {super.key});

  final MediaItem lagu;

  @override
  Widget build(BuildContext context) => StreamBuilder<Duration>(
        stream: AudioService.position,
        builder: (context, p) {
          final total = lagu.duration ?? Duration.zero;
          final maks = total.inMilliseconds > 0
              ? total.inMilliseconds.toDouble()
              : 1.0;
          final kini = (p.data ?? Duration.zero);
          return Column(children: [
            Slider(
              max: maks,
              value: kini.inMilliseconds.toDouble().clamp(0.0, maks),
              onChanged: (v) =>
                  pemutar.seek(Duration(milliseconds: v.round())),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_waktu(kini > total ? total : kini),
                      style: const TextStyle(color: redup, fontSize: 12)),
                  Text(_waktu(total),
                      style: const TextStyle(color: redup, fontSize: 12)),
                ],
              ),
            ),
          ]);
        },
      );
}

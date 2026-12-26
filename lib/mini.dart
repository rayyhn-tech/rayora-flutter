import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'layar_pemutar.dart';
import 'umum.dart';

/// Muncul hanya setelah ada lagu yang dipilih.
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  static bool _pernah = false;

  @override
  Widget build(BuildContext context) => StreamBuilder<PlaybackState>(
        stream: pemutar.playbackState,
        builder: (context, st) {
          final main = st.data?.playing ?? false;
          _pernah = _pernah || main;
          return StreamBuilder<MediaItem?>(
            stream: pemutar.mediaItem,
            builder: (context, s) {
              final m = s.data;
              if (m == null || !_pernah) return const SizedBox.shrink();
              return GestureDetector(
                onHorizontalDragEnd: (d) {
                  final laju = d.primaryVelocity ?? 0;
                  if (laju < -200) pemutar.skipToNext();
                  if (laju > 200) pemutar.skipToPrevious();
                },
                child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                child: Material(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    contentPadding: const EdgeInsets.only(left: 10, right: 6),
                    leading: Sampul(m, ukuran: 44),
                    title: Text(m.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(m.artist ?? '',
                        maxLines: 1, style: const TextStyle(color: redup)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton.filled(
                          tooltip: main ? 'Jeda' : 'Putar',
                          onPressed: main ? pemutar.pause : pemutar.play,
                          icon: Icon(main
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded)),
                      IconButton(
                          tooltip: 'Berikutnya',
                          onPressed: pemutar.skipToNext,
                          icon: const Icon(Icons.skip_next_rounded)),
                    ]),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => const LayarPemutar())),
                  ),
                ),
              ),
              );
            },
          );
        },
      );
}

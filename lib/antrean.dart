import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'umum.dart';

/// Antrean yang bisa diseret untuk disusun ulang.
class LembarAntrean extends StatelessWidget {
  const LembarAntrean({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<MediaItem>>(
        stream: pemutar.queue,
        builder: (context, s) {
          final q = s.data ?? const <MediaItem>[];
          return ReorderableListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: q.length,
            onReorder: (dari, ke) =>
                pemutar.pindah(dari, ke > dari ? ke - 1 : ke),
            itemBuilder: (context, i) => ListTile(
              key: ValueKey('$i-${q[i].id}'),
              leading: Sampul(q[i], ukuran: 44),
              title: Text(q[i].title,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(q[i].artist ?? '', maxLines: 1),
              onTap: () => pemutar.skipToQueueItem(i),
              trailing: IconButton(
                tooltip: 'Keluarkan dari antrean',
                onPressed: () => pemutar.buang(i),
                icon: const Icon(Icons.close_rounded, color: redup),
              ),
            ),
          );
        },
      );
}

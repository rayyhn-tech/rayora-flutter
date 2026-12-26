import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'pemutar.dart';
import 'sumber.dart';

const lime = Color(0xFFBBEF1F);
const gelap = Color(0xFF0E0E0F);

late final Pemutar pemutar;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  pemutar = await AudioService.init(
    builder: Pemutar.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.rayhan.rayora.audio',
      androidNotificationChannelName: 'Pemutar musik',
      androidNotificationOngoing: true,
    ),
  );
  // Ganti sumber lagu di sini.
  final SumberLagu sumber = SumberKatalog();
  try {
    await pemutar.muat(await sumber.ambil());
  } catch (e) {
    debugPrint('Gagal memuat lagu: $e');
  }
  runApp(const RayoraApp());
}

class RayoraApp extends StatelessWidget {
  const RayoraApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Rayora',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: gelap,
          colorScheme: const ColorScheme.dark(
              primary: lime, onPrimary: gelap, surface: gelap),
        ),
        home: const Beranda(),
      );
}

class Beranda extends StatelessWidget {
  const Beranda({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Rayora'), backgroundColor: gelap),
        body: StreamBuilder<List<MediaItem>>(
          stream: pemutar.queue,
          builder: (context, s) {
            final lagu = s.data ?? const <MediaItem>[];
            if (lagu.isEmpty) return const Center(child: Text('Belum ada lagu'));
            return ListView.builder(
              itemCount: lagu.length,
              itemBuilder: (context, i) => ListTile(
                leading: const Icon(Icons.music_note, color: lime),
                title: Text(lagu[i].title),
                subtitle: Text(lagu[i].artist ?? ''),
                onTap: () => pemutar.skipToQueueItem(i),
              ),
            );
          },
        ),
        bottomNavigationBar: const SafeArea(child: MiniPlayer()),
      );
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<MediaItem?>(
        stream: pemutar.mediaItem,
        builder: (context, s) {
          final m = s.data;
          if (m == null) return const SizedBox.shrink();
          return Column(mainAxisSize: MainAxisSize.min, children: [
            StreamBuilder<Duration>(
              stream: AudioService.position,
              builder: (context, p) {
                final total = (m.duration?.inMilliseconds ?? 1).toDouble();
                final kini = (p.data?.inMilliseconds ?? 0).toDouble();
                return Slider(
                  max: total,
                  value: kini.clamp(0, total).toDouble(),
                  onChanged: (v) =>
                      pemutar.seek(Duration(milliseconds: v.round())),
                );
              },
            ),
            ListTile(
              title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(m.artist ?? ''),
              trailing: StreamBuilder<PlaybackState>(
                stream: pemutar.playbackState,
                builder: (context, st) {
                  final main = st.data?.playing ?? false;
                  return Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        onPressed: pemutar.skipToPrevious,
                        tooltip: 'Sebelumnya',
                        icon: const Icon(Icons.skip_previous)),
                    IconButton.filled(
                        onPressed: main ? pemutar.pause : pemutar.play,
                        tooltip: main ? 'Jeda' : 'Putar',
                        icon: Icon(main ? Icons.pause : Icons.play_arrow)),
                    IconButton(
                        onPressed: pemutar.skipToNext,
                        tooltip: 'Berikutnya',
                        icon: const Icon(Icons.skip_next)),
                  ]);
                },
              ),
            ),
          ]);
        },
      );
}

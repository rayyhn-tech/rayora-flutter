import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'halaman.dart';
import 'layar_pemutar.dart';
import 'pemutar.dart';
import 'sumber.dart';
import 'umum.dart';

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
    await muatSuka();
    await pemutar.muat(await sumber.ambil());
  } catch (e) {
    debugPrint('Gagal memuat: $e');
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
              primary: lime,
              onPrimary: gelap,
              surface: gelap,
              onSurface: tinta),
        ),
        home: const Kerangka(),
      );
}

class Kerangka extends StatefulWidget {
  const Kerangka({super.key});

  @override
  State<Kerangka> createState() => _KerangkaState();
}

class _KerangkaState extends State<Kerangka> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: IndexedStack(index: _tab, children: const [
            HalamanBeranda(),
            HalamanCari(),
            HalamanKoleksi(),
          ]),
        ),
        bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) {
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() => _tab = i);
            },
            backgroundColor: gelap,
            indicatorColor: lime.withValues(alpha: .18),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded, color: lime),
                  label: 'Beranda'),
              NavigationDestination(
                  icon: Icon(Icons.search_rounded),
                  selectedIcon: Icon(Icons.search_rounded, color: lime),
                  label: 'Cari'),
              NavigationDestination(
                  icon: Icon(Icons.library_music_outlined),
                  selectedIcon: Icon(Icons.library_music_rounded, color: lime),
                  label: 'Koleksi'),
            ],
          ),
        ]),
      );
}

/// Muncul hanya setelah ada lagu yang dipilih.
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  bool _pernah = false;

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
              return Padding(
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
              );
            },
          );
        },
      );
}

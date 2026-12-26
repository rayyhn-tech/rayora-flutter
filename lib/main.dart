import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'admin.dart';
import 'akun.dart';
import 'halaman.dart';
import 'kabar.dart';
import 'lokal.dart';
import 'pembuka.dart';
import 'mini.dart';
import 'pemutar.dart';
import 'sumber.dart';
import 'tampilan.dart';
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
  pemutar.saatDiputar = catatPutar;
  // Ganti sumber lagu di sini.
  final SumberLagu sumber = SumberKatalog();
  try {
    await muatSuka();
    await muatHitungan();
    await muatAkun();
    await muatTampilan();
    pantauPerubahan();
    kabar.addListener(gabungLaguAdmin);
    await muatDaftarPutar();
    katalog.value = [...await sumber.ambil(), ...await muatLokal()];
    await pemutar.muat(katalog.value);
  } catch (e) {
    debugPrint('Gagal memuat: $e');
  }
  unawaited(sinkronAwal());
  unawaited(muatKabar());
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
        home: Pembuka(
          child: ListenableBuilder(
            listenable: Listenable.merge([pengguna, tamu]),
            builder: (context, _) => pengguna.value == null && !tamu.value
                ? const LayarMasuk()
                : const Kerangka(),
          ),
        ),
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
  void initState() {
    super.initState();
    kabar.addListener(_umumkan);
    WidgetsBinding.instance.addPostFrameCallback((_) => _umumkan());
  }

  @override
  void dispose() {
    kabar.removeListener(_umumkan);
    super.dispose();
  }

  void _umumkan() {
    if (mounted) tampilkanKabar(context);
  }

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

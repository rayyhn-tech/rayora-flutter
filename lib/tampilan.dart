import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'umum.dart';

/// Animasi masuk: 0 logo, 1 gelombang, 2 piringan.
final animasiMasuk = ValueNotifier<int>(0);

/// true: sampul di pemutar berbentuk piringan berputar.
final gayaPiringan = ValueNotifier<bool>(true);

Future<void> muatTampilan() async {
  final p = await SharedPreferences.getInstance();
  animasiMasuk.value = p.getInt('animasi') ?? 0;
  gayaPiringan.value = p.getBool('piringan') ?? true;
}

class HalamanTampilan extends StatelessWidget {
  const HalamanTampilan({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: gelap, title: const Text('Tampilan')),
        body: ListenableBuilder(
          listenable: Listenable.merge([animasiMasuk, gayaPiringan]),
          builder: (context, _) => ListView(children: [
            const ListTile(title: Text('Animasi masuk')),
            for (final (i, nama) in const ['Logo', 'Gelombang', 'Piringan']
                .indexed)
              ListTile(
                title: Text(nama),
                trailing: animasiMasuk.value == i
                    ? const Icon(Icons.check_circle_rounded, color: lime)
                    : null,
                onTap: () async {
                  animasiMasuk.value = i;
                  (await SharedPreferences.getInstance()).setInt('animasi', i);
                },
              ),
            SwitchListTile(
              title: const Text('Piringan berputar di pemutar'),
              value: gayaPiringan.value,
              onChanged: (v) async {
                gayaPiringan.value = v;
                (await SharedPreferences.getInstance()).setBool('piringan', v);
              },
            ),
          ]),
        ),
      );
}

class HalamanBantuan extends StatelessWidget {
  const HalamanBantuan({super.key});

  static const _isi = [
    ('Menambah lagu dari HP', 'Buka Koleksi, tekan Tambah lagu dari HP.'),
    ('Menyusun antrean', 'Buka pemutar, tekan ikon antrean, lalu tahan dan seret.'),
    ('Ganti lagu cepat', 'Geser mini player ke kiri atau kanan.'),
    ('Cadangan', 'Favorit dan playlist disimpan ke akunmu. Lagu dari HP tidak ikut.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: gelap, title: const Text('Bantuan')),
        body: ListView(children: [
          for (final (judul, teks) in _isi)
            ExpansionTile(
              title: Text(judul),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [Text(teks, style: const TextStyle(color: redup))],
            ),
        ]),
      );
}

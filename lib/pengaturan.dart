import 'package:flutter/material.dart';

import 'akun.dart';
import 'tampilan.dart';
import 'umum.dart';
import 'wrapped.dart';

class HalamanPengaturan extends StatelessWidget {
  const HalamanPengaturan({super.key});

  void _buka(BuildContext context, Widget halaman) => Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => halaman));

  @override
  Widget build(BuildContext context) {
    final u = pengguna.value;
    return Scaffold(
      appBar: AppBar(backgroundColor: gelap, title: const Text('Pengaturan')),
      body: ListView(children: [
        ListTile(
          leading: const CircleAvatar(
              backgroundColor: panel,
              child: Icon(Icons.person_rounded, color: lime)),
          title: Text(u?.nama ?? 'Tanpa akun'),
          subtitle: Text(u?.email ?? 'Masuk untuk mengirim masukan'),
        ),
        ListTile(
          leading: const Icon(Icons.palette_outlined),
          title: const Text('Tampilan'),
          onTap: () => _buka(context, const HalamanTampilan()),
        ),
        ListTile(
          leading: const Icon(Icons.help_outline_rounded),
          title: const Text('Bantuan'),
          onTap: () => _buka(context, const HalamanBantuan()),
        ),
        ListTile(
          leading: const Icon(Icons.bar_chart_rounded),
          title: const Text('Statistik dengarmu'),
          onTap: () => _buka(context, const HalamanStatistik()),
        ),
        ListTile(
          leading: const Icon(Icons.auto_awesome_rounded),
          title: const Text('Wrapped'),
          onTap: () => _buka(context, const HalamanWrapped()),
        ),
        ListTile(
          leading: const Icon(Icons.feedback_outlined),
          title: const Text('Kirim masukan'),
          onTap: () => showDialog<void>(
              context: context, builder: (_) => const _DialogMasukan()),
        ),
        ListTile(
          leading: const Icon(Icons.logout_rounded, color: pink),
          title: Text(u == null ? 'Ke halaman masuk' : 'Keluar'),
          onTap: () async {
            await pemutar.pause();
            try {
              await cadangkan();
            } catch (_) {
              if (!context.mounted) return;
              final tetap = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: panel,
                  title: const Text('Cadangan gagal'),
                  content: const Text(
                      'Kalau tetap keluar, perubahan terakhir di HP ini hilang.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Batal')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Tetap keluar')),
                  ],
                ),
              );
              if (tetap != true) return;
            }
            if (context.mounted) {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
            await keluar();
          },
        ),
      ]),
    );
  }
}

class HalamanStatistik extends StatelessWidget {
  const HalamanStatistik({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            backgroundColor: gelap, title: const Text('Statistik dengarmu')),
        body: ValueListenableBuilder<Map<String, int>>(
          valueListenable: hitungan,
          builder: (context, h, _) {
            final urut = katalog.value.where((m) => h[m.id] != null).toList()
              ..sort((a, b) => h[b.id]!.compareTo(h[a.id]!));
            final total = h.values.fold<int>(0, (a, b) => a + b);
            return ListView(children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  Text('$total',
                      style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w800,
                          color: lime)),
                  const Text('kali memutar lagu',
                      style: TextStyle(color: redup)),
                ]),
              ),
              for (var i = 0; i < urut.length; i++)
                ListTile(
                  leading: Text('${i + 1}',
                      style: const TextStyle(fontSize: 18, color: redup)),
                  title: Text(urut[i].title),
                  subtitle: Text(urut[i].artist ?? ''),
                  trailing: Text('${h[urut[i].id]}x'),
                ),
            ]);
          },
        ),
      );
}

class _DialogMasukan extends StatefulWidget {
  const _DialogMasukan();

  @override
  State<_DialogMasukan> createState() => _DialogMasukanState();
}

class _DialogMasukanState extends State<_DialogMasukan> {
  final _isi = TextEditingController();
  String _jenis = 'saran';
  String _info = '';
  bool _sibuk = false;

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final teks = _isi.text.trim();
    if (teks.isEmpty) return;
    setState(() => _sibuk = true);
    try {
      await kirimMasukan(_jenis, teks);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _sibuk = false;
          _info = e is GagalAkun ? e.pesan : 'Gagal mengirim.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: panel,
        scrollable: true,
        title: const Text('Kirim masukan'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(spacing: 8, children: [
            for (final j in const ['saran', 'minta lagu', 'lagu rusak'])
              ChoiceChip(
                label: Text(j),
                selected: _jenis == j,
                onSelected: (_) => setState(() => _jenis = j),
              ),
          ]),
          TextField(controller: _isi, maxLength: 500, maxLines: 4),
          if (_info.isNotEmpty)
            Text(_info, style: const TextStyle(color: pink)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: _sibuk ? null : _kirim, child: const Text('Kirim')),
        ],
      );
}

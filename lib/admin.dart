import 'package:audio_service/audio_service.dart';

import 'akun.dart';
import 'kabar.dart';
import 'umum.dart';

/// Mengambil lagu dari dashboard admin yang punya berkas audio langsung ("src").
/// Lagu YouTube dilewati. Isi hanya audio yang kamu punya izinnya.
void gabungLaguAdmin() {
  final semua = [
    ...(kabar.value['music'] as List? ?? const []),
    for (final r in (kabar.value['recs'] as List? ?? const []))
      if (r is Map && r['hide'] != true) ...(r['tracks'] as List? ?? const []),
  ];
  String? alamat(Object? v) {
    final s = '${v ?? ''}';
    if (s.isEmpty) return null;
    final u = Uri.tryParse('$situs/')?.resolve(s);
    return u != null && u.scheme == 'https' ? u.toString() : null;
  }

  final ada = {for (final m in katalog.value) m.id};
  final baru = <MediaItem>[];
  for (final t in semua) {
    if (t is! Map) continue;
    final id = alamat(t['src']);
    if (id == null || !ada.add(id)) continue;
    final sampul = alamat(t['cover']);
    baru.add(MediaItem(
      id: id,
      title: '${t['title'] ?? 'Tanpa judul'}',
      artist: '${t['artist'] ?? 'Rayora'}',
      artUri: sampul == null ? null : Uri.parse(sampul),
    ));
  }
  if (baru.isNotEmpty) katalog.value = [...katalog.value, ...baru];
}

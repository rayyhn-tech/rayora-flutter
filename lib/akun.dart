import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'umum.dart';

/// Alamat situs Rayora. Config Firebase dibaca dari sini (bukan rahasia).
const situs = 'https://rayora-music.web.app';

class Pengguna {
  const Pengguna(this.uid, this.nama, this.email, this.kunci);

  final String uid, nama, email, kunci; // kunci = refresh token
}

final pengguna = ValueNotifier<Pengguna?>(null);

/// true kalau pengguna memilih lanjut saat server tidak bisa dihubungi.
final tamu = ValueNotifier<bool>(false);

class GagalAkun implements Exception {
  const GagalAkun(this.pesan, {this.server = false});

  final String pesan;
  final bool server;
}

Map<String, dynamic>? _config;

Future<Map<String, dynamic>> _cfg() async {
  if (_config != null) return _config!;
  try {
    final r = await http
        .get(Uri.parse('$situs/__/firebase/init.json'))
        .timeout(const Duration(seconds: 15));
    final d = jsonDecode(r.body) as Map<String, dynamic>;
    if (d['apiKey'] == null) throw const FormatException();
    return _config = d;
  } catch (_) {
    throw const GagalAkun('Server Rayora tidak bisa dihubungi.', server: true);
  }
}

const _pesan = {
  'EMAIL_EXISTS': 'Email ini sudah terdaftar. Pilih Masuk.',
  'INVALID_EMAIL': 'Format email salah.',
  'INVALID_LOGIN_CREDENTIALS': 'Email atau kata sandi salah.',
  'EMAIL_NOT_FOUND': 'Akun tidak ditemukan.',
  'INVALID_PASSWORD': 'Email atau kata sandi salah.',
  'TOO_MANY_ATTEMPTS_TRY_LATER': 'Terlalu banyak percobaan. Coba lagi nanti.',
};

Future<Map<String, dynamic>> _kirim(String url, Object isi,
    {String? token}) async {
  final http.Response r;
  try {
    r = await http
        .post(Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(isi))
        .timeout(const Duration(seconds: 20));
  } catch (_) {
    throw const GagalAkun('Tidak ada koneksi internet.');
  }
  final d = jsonDecode(r.body) as Map<String, dynamic>;
  if (r.statusCode != 200) {
    final kode = '${(d['error'] as Map?)?['message']}'.split(' ').first;
    throw GagalAkun(_pesan[kode] ?? 'Gagal: $kode');
  }
  return d;
}

Future<Map<String, dynamic>> _auth(String aksi, Object isi) async {
  final kunci = (await _cfg())['apiKey'];
  return _kirim(
      'https://identitytoolkit.googleapis.com/v1/accounts:$aksi?key=$kunci',
      isi);
}

Future<void> muatAkun() async {
  final p = await SharedPreferences.getInstance();
  final d = p.getStringList('akun');
  if (d != null && d.length == 4) {
    pengguna.value = Pengguna(d[0], d[1], d[2], d[3]);
  }
}

Future<void> masuk(String email, String sandi, {String? namaBaru}) async {
  var d = await _auth(namaBaru == null ? 'signInWithPassword' : 'signUp',
      {'email': email, 'password': sandi, 'returnSecureToken': true});
  var nama = '${d['displayName'] ?? ''}';
  if (namaBaru != null) {
    nama = namaBaru;
    await _auth('update', {'idToken': d['idToken'], 'displayName': nama});
  }
  if (nama.isEmpty) nama = email.split('@').first;
  final u = Pengguna('${d['localId']}', nama, email, '${d['refreshToken']}');
  final p = await SharedPreferences.getInstance();
  await p.setStringList('akun', [u.uid, u.nama, u.email, u.kunci]);
  await p.setBool('pulih', false);
  pengguna.value = u;
  unawaited(sinkronAwal());
}

Future<void> lupaSandi(String email) =>
    _auth('sendOobCode', {'requestType': 'PASSWORD_RESET', 'email': email});

Future<void> keluar() async {
  _tunda?.cancel();
  final p = await SharedPreferences.getInstance();
  final adaAkun = pengguna.value != null;
  await p.remove('akun');
  await p.remove('pulih');
  pengguna.value = null;
  // Data akun dihapus dari HP supaya tidak terbawa ke akun berikutnya.
  if (adaAkun) await hapusDataLokal();
  tamu.value = false;
}

Future<String> _token(Pengguna u) async {
  final c = await _cfg();
  final t = await _kirim(
      'https://securetoken.googleapis.com/v1/token?key=${c['apiKey']}',
      {'grant_type': 'refresh_token', 'refresh_token': u.kunci});
  return '${t['id_token']}';
}

String _pendek(String s) => s.length > 59 ? s.substring(0, 59) : s;

/// Kirim masukan ke dashboard admin Rayora.
Future<void> kirimMasukan(String jenis, String isi) async {
  final u = pengguna.value;
  if (u == null) throw const GagalAkun('Masuk dulu untuk mengirim masukan.');
  final c = await _cfg();
  final token = await _token(u);
  final akar = 'projects/${c['projectId']}/databases/(default)/documents';
  final id = '${u.uid}-${DateTime.now().millisecondsSinceEpoch}';
  Map<String, String> teks(String s) => {'stringValue': s};
  await _kirim(
    'https://firestore.googleapis.com/v1/$akar:commit',
    {
      'writes': [
        {
          'update': {
            'name': '$akar/masukan/$id',
            'fields': {
              'uid': teks(u.uid),
              'name': teks(_pendek(u.nama)),
              'jenis': teks(jenis),
              'isi': teks(isi),
            },
          },
          'updateTransforms': [
            {'fieldPath': 'at', 'setToServerValue': 'REQUEST_TIME'}
          ],
          'currentDocument': {'exists': false},
        }
      ]
    },
    token: token,
  );
}

/* ---------- Cadangan akun & daftar anggota ---------- */

Future<String> _akar() async =>
    'projects/${(await _cfg())['projectId']}/databases/(default)/documents';

/// Isi field "data" di users/{uid}. Kosong kalau dokumennya belum ada.
Future<Map<String, dynamic>> _bacaData(Pengguna u, String token) async {
  final akar = await _akar();
  final r = await http.get(
      Uri.parse('https://firestore.googleapis.com/v1/$akar/users/${u.uid}'),
      headers: {'Authorization': 'Bearer $token'}).timeout(
      const Duration(seconds: 20));
  if (r.statusCode == 404) return {};
  if (r.statusCode != 200) throw const GagalAkun('Cadangan tidak terbaca.');
  final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  final teks = d['fields']?['data']?['stringValue'] as String?;
  return teks == null ? {} : jsonDecode(teks) as Map<String, dynamic>;
}

Future<void> _tulis(String jalur, Map<String, String> isi, String waktu,
    String token) async {
  final akar = await _akar();
  await _kirim(
    'https://firestore.googleapis.com/v1/$akar:commit',
    {
      'writes': [
        {
          'update': {
            'name': '$akar/$jalur',
            'fields': {
              for (final e in isi.entries) e.key: {'stringValue': e.value},
            },
          },
          'updateTransforms': [
            {'fieldPath': waktu, 'setToServerValue': 'REQUEST_TIME'}
          ],
        }
      ]
    },
    token: token,
  );
}

/// Menyimpan favorit, playlist, dan hitungan ke akun. Data Rayora lama
/// di dokumen yang sama dipertahankan.
Future<void> cadangkan() async {
  final u = pengguna.value;
  if (u == null) return;
  final p = await SharedPreferences.getInstance();
  final token = await _token(u);
  final data = await _bacaData(u, token);
  // Sebelum pernah dipulihkan, gabungkan dulu supaya cadangan tidak tertimpa.
  if (p.getBool('pulih') != true) {
    final fl = data['fl'] as Map<String, dynamic>?;
    if (fl != null) await gabungData(fl);
  }
  data['fl'] = dataLokal();
  await _tulis(
      'users/${u.uid}',
      {'name': _pendek(u.nama), 'email': u.email, 'data': jsonEncode(data)},
      'updatedAt',
      token);
  await p.setBool('pulih', true);
}

Future<void> _catatAnggota() async {
  final u = pengguna.value;
  if (u == null) return;
  final token = await _token(u);
  final kunci = (await _cfg())['apiKey'];
  final d = await _kirim(
      'https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=$kunci',
      {'idToken': token});
  final saya = (d['users'] as List).first as Map<String, dynamic>;
  final dibuat = int.tryParse('${saya['createdAt']}');
  await _tulis(
      'anggota/${u.uid}',
      {
        'name': _pendek(u.nama),
        'email': '${saya['email']}',
        'joined': dibuat == null
            ? ''
            : HttpDate.format(DateTime.fromMillisecondsSinceEpoch(dibuat)),
      },
      'seen',
      token);
}

/// Dipanggil setelah masuk dan saat aplikasi dibuka.
Future<void> sinkronAwal() async {
  try {
    await cadangkan();
    await _catatAnggota();
  } catch (e) {
    debugPrint('Sinkron gagal: $e');
  }
}

Timer? _tunda;

/// Cadangkan otomatis beberapa detik setelah data berubah.
void pantauPerubahan() {
  Listenable.merge([suka, daftarPutar, hitungan]).addListener(() {
    if (pengguna.value == null) return;
    _tunda?.cancel();
    _tunda = Timer(const Duration(seconds: 8), () {
      cadangkan().catchError((Object e) => debugPrint('Cadangan gagal: $e'));
    });
  });
}

class LayarMasuk extends StatefulWidget {
  const LayarMasuk({super.key});

  @override
  State<LayarMasuk> createState() => _LayarMasukState();
}

class _LayarMasukState extends State<LayarMasuk> {
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _daftar = false, _sibuk = false, _lihat = false, _putus = false;
  String _info = '';

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _jalankan(Future<void> Function() aksi) async {
    setState(() {
      _sibuk = true;
      _info = '';
    });
    try {
      await aksi();
    } on GagalAkun catch (e) {
      if (mounted) {
        setState(() {
          _info = e.pesan;
          _putus = e.server;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _info = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _kirimForm() {
    final nama = _nama.text.trim();
    final email = _email.text.trim();
    if ((_daftar && nama.isEmpty) ||
        !email.contains('@') ||
        _sandi.text.length < 6) {
      setState(() => _info = 'Isi semua kolom. Kata sandi minimal 6 karakter.');
      return;
    }
    _jalankan(() => masuk(email, _sandi.text, namaBaru: _daftar ? nama : null));
  }

  InputDecoration _kotak(String label, {Widget? ekor}) => InputDecoration(
        labelText: label,
        suffixIcon: ekor,
        filled: true,
        fillColor: panel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset('assets/logo.png', height: 96),
                  const SizedBox(height: 16),
                  Text(_daftar ? 'Buat akun' : 'Masuk',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 24),
                  if (_daftar) ...[
                    TextField(
                        controller: _nama,
                        maxLength: 30,
                        decoration: _kotak('Nama')),
                    const SizedBox(height: 4),
                  ],
                  TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: _kotak('Email')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _sandi,
                    obscureText: !_lihat,
                    onSubmitted: (_) => _kirimForm(),
                    decoration: _kotak(
                      'Kata sandi',
                      ekor: IconButton(
                        tooltip: 'Lihat kata sandi',
                        onPressed: () => setState(() => _lihat = !_lihat),
                        icon: Icon(_lihat
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(_info,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: pink)),
                  ),
                  FilledButton(
                    onPressed: _sibuk ? null : _kirimForm,
                    child: Text(_sibuk
                        ? 'Tunggu...'
                        : (_daftar ? 'Daftar' : 'Masuk')),
                  ),
                  if (!_daftar)
                    TextButton(
                      onPressed: _sibuk
                          ? null
                          : () => _jalankan(() async {
                                final email = _email.text.trim();
                                if (!email.contains('@')) {
                                  throw const GagalAkun('Isi email dulu.');
                                }
                                await lupaSandi(email);
                                if (mounted) {
                                  setState(() => _info =
                                      'Cek email untuk mengganti kata sandi.');
                                }
                              }),
                      child: const Text('Lupa kata sandi?'),
                    ),
                  TextButton(
                    onPressed: () => setState(() {
                      _daftar = !_daftar;
                      _info = '';
                    }),
                    child: Text(_daftar
                        ? 'Sudah punya akun? Masuk'
                        : 'Belum punya akun? Daftar'),
                  ),
                  if (_putus)
                    TextButton(
                      onPressed: () => tamu.value = true,
                      child: const Text('Lanjut tanpa akun'),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

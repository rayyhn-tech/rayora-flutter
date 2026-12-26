import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pemutar yang tetap jalan di latar belakang dan punya notifikasi.
class Pemutar extends BaseAudioHandler with QueueHandler, SeekHandler {
  final ekualiser = AndroidEqualizer();
  late final _player = AudioPlayer(
      audioPipeline: AudioPipeline(androidAudioEffects: [ekualiser]));

  /// Menit timer tidur yang aktif (0 = mati).
  final timer = ValueNotifier<int>(0);
  Timer? _tidur;
  String? _terhitung;
  int? _batas; // indeks lagu untuk "Setelah lagu ini"

  /// Dipanggil sekali setiap lagu mulai didengar.
  void Function(String id)? saatDiputar;

  Pemutar() {
    _pulihkanEq();
    _player.playbackEventStream.listen((_) {
      _cekAkhirLagu();
      _lagu();
      _siarkan();
    }, onError: (Object e, StackTrace s) {});
    _player.playingStream.listen((_) {
      _hitung();
      _siarkan();
    });
    _player.speedStream.listen((_) => _siarkan());
    _player.shuffleModeEnabledStream.listen((_) => _siarkan());
    _player.loopModeStream.listen((_) => _siarkan());
  }

  Future<void> muat(List<MediaItem> lagu) async {
    queue.add(lagu);
    if (lagu.isEmpty) return;
    await _player.setAudioSources(
        [for (final m in lagu) AudioSource.uri(Uri.parse(m.id))]);
  }

  /* ---------- Antrean ---------- */

  Future<void> sisipkan(MediaItem m, {required bool berikutnya}) async {
    final q = List.of(queue.value);
    if (q.isEmpty) return putarDari([m], m.id);
    final di = berikutnya ? (_player.currentIndex ?? -1) + 1 : q.length;
    q.insert(di, m);
    queue.add(q);
    await _player.insertAudioSource(di, AudioSource.uri(Uri.parse(m.id)));
    _lagu();
  }

  Future<void> pindah(int dari, int ke) async {
    if (dari == ke) return;
    final q = List.of(queue.value);
    q.insert(ke, q.removeAt(dari));
    queue.add(q);
    await _player.moveAudioSource(dari, ke);
    _lagu();
  }

  Future<void> buang(int i) async {
    final q = List.of(queue.value);
    if (q.length <= 1) return;
    q.removeAt(i);
    queue.add(q);
    await _player.removeAudioSourceAt(i);
    _lagu();
  }

  /// Mengeluarkan lagu yang berkasnya dihapus.
  Future<void> buangId(String id, List<MediaItem> cadangan) async {
    for (var i = queue.value.length - 1; i >= 0; i--) {
      if (queue.value[i].id != id) continue;
      if (queue.value.length > 1) {
        await buang(i);
      } else {
        await pause();
        await muat(cadangan);
      }
    }
  }

  /* ---------- Ekualiser ---------- */

  Future<void> _pulihkanEq() async {
    try {
      final p = await SharedPreferences.getInstance();
      final data = await ekualiser.parameters;
      final simpan = p.getStringList('eq') ?? const <String>[];
      for (var i = 0; i < data.bands.length && i < simpan.length; i++) {
        await data.bands[i].setGain(double.tryParse(simpan[i]) ?? 0);
      }
      await ekualiser.setEnabled(p.getBool('eqAktif') ?? false);
    } catch (e) {
      debugPrint('Ekualiser: $e');
    }
  }

  Future<void> nyalakanEq(bool aktif) async {
    await ekualiser.setEnabled(aktif);
    final p = await SharedPreferences.getInstance();
    await p.setBool('eqAktif', aktif);
  }

  Future<void> simpanEq() async {
    final data = await ekualiser.parameters;
    final p = await SharedPreferences.getInstance();
    await p.setStringList('eq', [for (final b in data.bands) '${b.gain}']);
  }

  Future<void> presetEq(String nama) async {
    final data = await ekualiser.parameters;
    final kuat = data.maxDecibels * .5;
    for (final b in data.bands) {
      final f = b.centerFrequency;
      final naik = (nama == 'Bass' && f < 300) ||
          (nama == 'Vokal' && f >= 300 && f <= 4000) ||
          (nama == 'Treble' && f > 4000);
      await b.setGain(naik ? kuat : 0);
    }
    await nyalakanEq(true);
    await simpanEq();
  }

  /// Memutar [daftar] mulai dari lagu [id].
  Future<void> putarDari(List<MediaItem> daftar, String id) async {
    final i = daftar.indexWhere((m) => m.id == id);
    if (i < 0) return;
    final sama = daftar.length == queue.value.length &&
        List.generate(daftar.length, (n) => daftar[n].id == queue.value[n].id)
            .every((x) => x);
    if (sama) return skipToQueueItem(i);
    queue.add(List.of(daftar));
    await _player.setAudioSources(
        [for (final m in daftar) AudioSource.uri(Uri.parse(m.id))],
        initialIndex: i);
    if (_player.shuffleModeEnabled) await _player.shuffle();
    play();
  }

  @override
  Future<void> play() async {
    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero, index: _player.currentIndex);
    }
    await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.seekToNext();

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) async {
    await _player.seek(Duration.zero, index: index);
    play();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final aktif = shuffleMode != AudioServiceShuffleMode.none;
    if (aktif) await _player.shuffle();
    await _player.setShuffleModeEnabled(aktif);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await _player.setLoopMode(switch (repeatMode) {
      AudioServiceRepeatMode.none => LoopMode.off,
      AudioServiceRepeatMode.one => LoopMode.one,
      _ => LoopMode.all,
    });
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  void _lagu() {
    final i = _player.currentIndex;
    final q = queue.value;
    if (i == null || i >= q.length) return;
    final baru = q[i].copyWith(duration: _player.duration);
    final lama = mediaItem.value;
    if (lama?.id != baru.id || lama?.duration != baru.duration) {
      mediaItem.add(baru);
    }
    _hitung();
  }

  void _hitung() {
    final id = mediaItem.value?.id;
    if (!_player.playing || id == null || id == _terhitung) return;
    _terhitung = id;
    saatDiputar?.call(id);
  }

  void _cekAkhirLagu() {
    if (timer.value != -1) return;
    if (_player.processingState == ProcessingState.completed) {
      timer.value = 0;
    } else if (_player.currentIndex != _batas) {
      timer.value = 0;
      pause();
    }
  }

  /// [menit] -1 berarti berhenti setelah lagu ini.
  void aturTimer(int menit) {
    _tidur?.cancel();
    _batas = _player.currentIndex;
    if (menit == -1 && _player.loopMode == LoopMode.one) {
      _player.setLoopMode(LoopMode.off);
    }
    timer.value = menit;
    if (menit > 0) {
      _tidur = Timer(Duration(minutes: menit), () {
        timer.value = 0;
        pause();
      });
    }
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  void _siarkan() {
    final selesai = _player.processingState == ProcessingState.completed;
    final jalan = _player.playing && !selesai;
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        jalan ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: switch (_player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: jalan,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _player.currentIndex,
      shuffleMode: _player.shuffleModeEnabled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
      repeatMode: switch (_player.loopMode) {
        LoopMode.off => AudioServiceRepeatMode.none,
        LoopMode.one => AudioServiceRepeatMode.one,
        LoopMode.all => AudioServiceRepeatMode.all,
      },
    ));
  }
}

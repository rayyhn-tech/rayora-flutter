import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Pemutar yang tetap jalan di latar belakang dan punya notifikasi.
class Pemutar extends BaseAudioHandler with QueueHandler, SeekHandler {
  final _player = AudioPlayer();

  /// Menit timer tidur yang aktif (0 = mati).
  final timer = ValueNotifier<int>(0);
  Timer? _tidur;
  String? _terhitung;

  /// Dipanggil sekali setiap lagu mulai didengar.
  void Function(String id)? saatDiputar;

  Pemutar() {
    _player.playbackEventStream.listen((_) {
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

  void aturTimer(int menit) {
    _tidur?.cancel();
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

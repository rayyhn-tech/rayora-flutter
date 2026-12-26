import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Pemutar yang tetap jalan di latar belakang dan punya notifikasi.
class Pemutar extends BaseAudioHandler with QueueHandler, SeekHandler {
  final _player = AudioPlayer();

  Pemutar() {
    _player.playbackEventStream.listen((_) => _siarkan(),
        onError: (Object e, StackTrace s) {});
    _player.playingStream.listen((_) => _siarkan());
    _player.currentIndexStream.listen((i) {
      final q = queue.value;
      if (i != null && i < q.length) mediaItem.add(q[i]);
    });
    _player.durationStream.listen((d) {
      final m = mediaItem.value;
      if (d != null && m != null) mediaItem.add(m.copyWith(duration: d));
    });
  }

  Future<void> muat(List<MediaItem> lagu) async {
    queue.add(lagu);
    if (lagu.isEmpty) return;
    await _player.setAudioSources(
        [for (final m in lagu) AudioSource.uri(Uri.parse(m.id))]);
  }

  @override
  Future<void> play() => _player.play();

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
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  void _siarkan() {
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        _player.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _player.currentIndex,
    ));
  }
}

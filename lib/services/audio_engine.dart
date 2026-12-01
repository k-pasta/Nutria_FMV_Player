// Music: three channels (the story's music, the music while choosing, and
// the pause menu's), each fading out when stopped.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';

/// The music channels.
enum MusicChannel {
  /// Music with the videos (and the main menu's).
  story,

  /// Music while the viewer chooses.
  pause,

  /// Music in the pause menu. [AudioEngine.pauseAll] leaves it alone: it
  /// plays while the rest is paused.
  pauseMenu,
}

/// Plays music on [MusicChannel]s.
abstract interface class AudioEngine {
  /// Plays [path] on [channel] from the start at [volume] (0 to 1), fading
  /// in over [fadeInMs]. What played there fades out over
  /// [replaceFadeOutMs] meanwhile (a crossfade). [onFinished] is called when
  /// a track that doesn't loop ends.
  Future<void> play(
    MusicChannel channel,
    String path, {
    required bool loop,
    double volume = 1,
    int fadeInMs = 0,
    int replaceFadeOutMs = 0,
    void Function()? onFinished,
  });

  /// Fades [channel] out over [fadeOutMs] and stops it.
  Future<void> stop(MusicChannel channel, {int fadeOutMs = 0});

  /// Pauses [channel] where it is, and plays it on.
  void pauseChannel(MusicChannel channel);
  void resumeChannel(MusicChannel channel);

  /// Pauses and resumes every channel but [MusicChannel.pauseMenu].
  void pauseAll();
  void resumeAll();

  /// The viewer's volume, 0 to 100.
  void setVolume(double volume);
}

/// [AudioEngine] with `media_kit` players (no video output).
class MediaKitAudioEngine implements AudioEngine {
  final Map<MusicChannel, Player> _players = {};
  final Map<MusicChannel, StreamSubscription<bool>> _finished = {};

  /// Each channel's own volume (its track's, 0 to 1).
  final Map<MusicChannel, double> _levels = {};

  /// Channels paused on their own ([pauseChannel]), which [resumeAll]
  /// leaves paused.
  final Set<MusicChannel> _held = {};
  double _volume = 100;

  double _levelOf(MusicChannel channel) => _volume * (_levels[channel] ?? 1);

  /// Ramps [player]'s volume from [from] to [to] (0 to 100) over [ms], in
  /// about 20 steps; stops early once [keepGoing] says so.
  Future<void> _ramp(
    Player player,
    double from,
    double to,
    int ms,
    bool Function() keepGoing,
  ) async {
    const steps = 20;
    for (var i = 1; i <= steps; i++) {
      if (!keepGoing()) return;
      await Future<void>.delayed(Duration(milliseconds: ms ~/ steps));
      await player.setVolume(from + (to - from) * i / steps);
    }
  }

  @override
  Future<void> play(
    MusicChannel channel,
    String path, {
    required bool loop,
    double volume = 1,
    int fadeInMs = 0,
    int replaceFadeOutMs = 0,
    void Function()? onFinished,
  }) async {
    // What played fades out on its own while the new track comes in.
    final old = _players.remove(channel);
    await _finished.remove(channel)?.cancel();
    _held.remove(channel);
    if (old != null) unawaited(_fadeOutAndDispose(old, replaceFadeOutMs));
    final player = Player();
    _players[channel] = player;
    _levels[channel] = volume.clamp(0, 1);
    await player.setPlaylistMode(
      loop ? PlaylistMode.single : PlaylistMode.none,
    );
    final target = _levelOf(channel);
    await player.setVolume(fadeInMs > 0 ? 0 : target);
    await player.open(Media(path));
    if (fadeInMs > 0) {
      unawaited(
        _ramp(player, 0, target, fadeInMs, () => _players[channel] == player),
      );
    }
    if (!loop && onFinished != null) {
      _finished[channel] = player.stream.completed.listen((done) {
        if (done) onFinished();
      });
    }
  }

  Future<void> _fadeOutAndDispose(Player player, int fadeOutMs) async {
    if (fadeOutMs > 0) {
      await _ramp(player, player.state.volume, 0, fadeOutMs, () => true);
    }
    await player.dispose();
  }

  @override
  Future<void> stop(MusicChannel channel, {int fadeOutMs = 0}) async {
    final player = _players.remove(channel);
    if (player == null) return;
    await _finished.remove(channel)?.cancel();
    _held.remove(channel);
    await _fadeOutAndDispose(player, fadeOutMs);
  }

  @override
  void pauseChannel(MusicChannel channel) {
    _held.add(channel);
    _players[channel]?.pause();
  }

  @override
  void resumeChannel(MusicChannel channel) {
    _held.remove(channel);
    _players[channel]?.play();
  }

  @override
  void pauseAll() {
    for (final MapEntry(key: channel, value: p) in _players.entries) {
      if (channel != MusicChannel.pauseMenu) p.pause();
    }
  }

  @override
  void resumeAll() {
    for (final MapEntry(key: channel, value: p) in _players.entries) {
      if (channel != MusicChannel.pauseMenu && !_held.contains(channel)) {
        p.play();
      }
    }
  }

  @override
  void setVolume(double volume) {
    _volume = volume;
    for (final MapEntry(key: channel, value: p) in _players.entries) {
      p.setVolume(_levelOf(channel));
    }
  }
}

/// The app's audio engine; tests replace it.
final audioEngineProvider = Provider<AudioEngine>(
  (ref) => MediaKitAudioEngine(),
);

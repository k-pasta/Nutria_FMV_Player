// When music starts and stops while a story plays, as decisions the audio
// engine carries out. Pure: no players here.

import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';

/// What a music channel should do.
sealed class MusicCommand {
  const MusicCommand();
}

/// Play [track] from the start ([loop]ing or once) at [volume] (0 to 1),
/// fading in over [fadeInMs]. What played on the channel fades out over
/// [replaceFadeOutMs] meanwhile (a crossfade).
final class PlayMusic extends MusicCommand {
  const PlayMusic(
    this.track, {
    required this.loop,
    this.volume = 1,
    this.fadeInMs = 0,
    this.replaceFadeOutMs = 0,
  });

  /// [music] as a command; what played fades out over [replaceFadeOutMs].
  PlayMusic.of(FmvMusicTrack music, {int replaceFadeOutMs = 0})
    : this(
        music.track,
        loop: music.loop,
        volume: music.volume,
        fadeInMs: music.fadeInMs,
        replaceFadeOutMs: replaceFadeOutMs,
      );

  final String track;
  final bool loop;
  final double volume;
  final int fadeInMs;
  final int replaceFadeOutMs;

  @override
  bool operator ==(Object other) =>
      other is PlayMusic &&
      other.track == track &&
      other.loop == loop &&
      other.volume == volume &&
      other.fadeInMs == fadeInMs &&
      other.replaceFadeOutMs == replaceFadeOutMs;

  @override
  int get hashCode =>
      Object.hash(track, loop, volume, fadeInMs, replaceFadeOutMs);

  @override
  String toString() =>
      'PlayMusic($track, loop: $loop, volume: $volume, fadeIn: $fadeInMs, '
      'replaceFadeOut: $replaceFadeOutMs)';
}

/// Fade out over [fadeOutMs] and stop.
final class StopMusic extends MusicCommand {
  const StopMusic(this.fadeOutMs);

  final int fadeOutMs;

  @override
  bool operator ==(Object other) =>
      other is StopMusic && other.fadeOutMs == fadeOutMs;

  @override
  int get hashCode => fadeOutMs.hashCode;

  @override
  String toString() => 'StopMusic($fadeOutMs)';
}

/// Pause the channel (the story's music while an answer screen's plays).
final class PauseMusic extends MusicCommand {
  const PauseMusic();

  @override
  bool operator ==(Object other) => other is PauseMusic;

  @override
  int get hashCode => 1;

  @override
  String toString() => 'PauseMusic()';
}

/// Go on where [PauseMusic] left off.
final class ResumeMusic extends MusicCommand {
  const ResumeMusic();

  @override
  bool operator ==(Object other) => other is ResumeMusic;

  @override
  int get hashCode => 2;

  @override
  String toString() => 'ResumeMusic()';
}

/// Commands for the story channel and the pause (choosing) channel.
typedef MusicCommands = ({MusicCommand? story, MusicCommand? pause});

/// Decides the story music (one channel) and the music while choosing
/// (another) from what happens during playback.
///
/// Background tracks ([FmvProject.musicTracks], picked by a node's
/// `musicTrack`): the track playing goes on into a node that picks it;
/// another track crossfades; "none" fades out; a node without a pick keeps
/// what plays. An answer screen with music plays it while the viewer
/// chooses, and the story's music pauses meanwhile.
///
/// Older stories (per-video `music` with an end, `pauseMusic` on nodes)
/// still play as they did:
/// - a video with music starts it. Without music, the music of an earlier
///   video goes on if it ends "when a later node changes it" or "when the
///   track ends";
/// - music ending with the choices or the video stops then;
/// - pause music loops while the viewer chooses and fades out after.
class MusicDirector {
  MusicDirector([this.tracks = const {}]);

  /// The story's background tracks, by id.
  final Map<String, FmvMusicTrack> tracks;

  /// Older stories: the music of an earlier video playing (or `null`).
  FmvMusic? _story;

  /// The background track playing (its id), or `null`.
  String? _trackId;

  /// How long the music while choosing fades out, while it plays.
  int? _pauseFadeOutMs;

  /// Whether the story channel was paused for the answer screen's music.
  bool _storyPaused = false;

  /// The older-style story music playing (or `null`).
  FmvMusic? get current => _story;

  /// The background track playing, or `null`.
  String? get currentTrack => _trackId;

  int get _playingFadeOut =>
      tracks[_trackId]?.fadeOutMs ?? _story?.fadeOutMs ?? 0;

  bool get _somethingPlays => _trackId != null || _story != null;

  /// A video node starts playing. Returns what the story channel should do.
  MusicCommand? enterVideo(FmvNode node) {
    if (node.musicTrack case final pick?) {
      if (pick == kFmvNoMusic) {
        if (!_somethingPlays) return null;
        final fade = _playingFadeOut;
        _trackId = null;
        _story = null;
        return StopMusic(fade);
      }
      final track = tracks[pick];
      // A track that isn't in the story keeps what plays.
      if (track == null || pick == _trackId) return null;
      final fade = _somethingPlays ? _playingFadeOut : 0;
      _trackId = pick;
      _story = null;
      return PlayMusic.of(track, replaceFadeOutMs: fade);
    }
    final music = node.music;
    final previous = _story;
    if (music != null) {
      _story = music;
      _trackId = null;
      return PlayMusic(music.track, loop: music.loop);
    }
    // Background tracks go on until a node changes them.
    if (_trackId != null) return null;
    if (previous == null ||
        previous.end == FmvMusicEnd.laterNodeChanges ||
        previous.end == FmvMusicEnd.trackEnds) {
      return null;
    }
    // Anything else should have stopped already; make sure it does.
    _story = null;
    return StopMusic(previous.fadeOutMs);
  }

  /// The story track played to its end (it doesn't loop).
  void trackFinished() {
    _story = null;
    _trackId = null;
  }

  /// The answers of the current video appear, on [screen]. Returns the
  /// commands for the story channel and the pause channel.
  MusicCommands choicesAppear(
    FmvNode node, [
    FmvMenuScreen screen = const FmvMenuScreen(),
  ]) {
    MusicCommand? story;
    final music = _story;
    if (music != null && music.end == FmvMusicEnd.choicesAppear) {
      _story = null;
      story = StopMusic(music.fadeOutMs);
    }
    MusicCommand? pause;
    if (screen.music case final own?) {
      _pauseFadeOutMs = own.fadeOutMs;
      pause = PlayMusic.of(own);
      if (story == null && _somethingPlays) {
        _storyPaused = true;
        story = const PauseMusic();
      }
    } else if (node.pauseMusic case final loop?) {
      _pauseFadeOutMs = loop.fadeOutMs;
      pause = PlayMusic(loop.track, loop: true);
    }
    return (story: story, pause: pause);
  }

  /// The viewer picked an answer, or the time ran out: the music while
  /// choosing fades out, and the story's goes on.
  MusicCommands choiceMade() {
    final fade = _pauseFadeOutMs;
    _pauseFadeOutMs = null;
    final resume = _storyPaused;
    _storyPaused = false;
    return (
      story: resume ? const ResumeMusic() : null,
      pause: fade == null ? null : StopMusic(fade),
    );
  }

  /// The current video ended.
  MusicCommand? videoEnded() {
    final music = _story;
    if (music == null || music.end != FmvMusicEnd.videoEnds) return null;
    _story = null;
    return StopMusic(music.fadeOutMs);
  }

  /// The story stops (back to the menu): everything fades out.
  MusicCommands stopAll() {
    final story = _somethingPlays ? StopMusic(_playingFadeOut) : null;
    final pause = _pauseFadeOutMs;
    _story = null;
    _trackId = null;
    _pauseFadeOutMs = null;
    _storyPaused = false;
    return (story: story, pause: pause == null ? null : StopMusic(pause));
  }
}

/// The menus' music.
extension FmvMenuMusic on FmvProject {
  /// The main menu's music: its screen's, or (older stories) the story's.
  FmvMusicTrack? get menuMusic =>
      menuScreen.music ??
      switch (info.menuMusic) {
        final old? => FmvMusicTrack(track: old.track, fadeOutMs: old.fadeOutMs),
        null => null,
      };

  /// The pause menu's music: its screen's, or (older stories) the story's.
  FmvMusicTrack? get pauseMenuMusic =>
      pauseScreen.music ??
      switch (info.pauseMenuMusic) {
        final old? => FmvMusicTrack(track: old.track, fadeOutMs: old.fadeOutMs),
        null => null,
      };
}

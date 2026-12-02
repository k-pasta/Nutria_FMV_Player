// Plays the music director's commands on the audio engine, with the story's
// media.
import 'package:nutria_fmv_player/core/music_director.dart';
import 'package:nutria_fmv_player/services/audio_engine.dart';
import 'package:nutria_fmv_player/services/story_media.dart';

/// Runs [command] (nothing for `null`) on [channel]. [onFinished] runs when
/// a story track that doesn't loop ends.
Future<void> runMusicCommand(
  AudioEngine audio,
  StoryMedia media,
  MusicChannel channel,
  MusicCommand? command, {
  void Function()? onFinished,
}) async {
  switch (command) {
    case PlayMusic(
      :final track,
      :final loop,
      :final volume,
      :final fadeInMs,
      :final replaceFadeOutMs,
    ):
      await audio.play(
        channel,
        media.playable(track),
        loop: loop,
        volume: volume,
        fadeInMs: fadeInMs,
        replaceFadeOutMs: replaceFadeOutMs,
        onFinished: channel == MusicChannel.story ? onFinished : null,
      );
    case StopMusic(:final fadeOutMs):
      await audio.stop(channel, fadeOutMs: fadeOutMs);
    case PauseMusic():
      audio.pauseChannel(channel);
    case ResumeMusic():
      audio.resumeChannel(channel);
    case null:
      break;
  }
}

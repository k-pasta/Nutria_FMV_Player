// The Player's state: which story is loaded, where the viewer is in it,
// and everything that happens while it plays (choices, music, pausing,
// saving).
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nutria_fmv_player/app/settings.dart';
import 'package:nutria_fmv_player/core/music_director.dart';
import 'package:nutria_fmv_player/core/save_game.dart';
import 'package:nutria_fmv_player/core/story.dart';
import 'package:nutria_fmv_player/services/audio_engine.dart';
import 'package:nutria_fmv_player/services/story_files.dart';
import 'package:nutria_fmv_player/services/story_media.dart';
import 'package:nutria_fmv_player/services/video_engine.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';

/// Where the Player is.
enum Phase {
  /// Nothing loaded: the button to open a story.
  noStory,

  /// The story's main menu.
  menu,

  /// A video plays (possibly paused, with the pause menu).
  playing,
}

/// The Player's state, for the screens to show.
class Playthrough {
  const Playthrough({
    this.phase = Phase.noStory,
    this.storyPath,
    this.problem,
    this.nodeId,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.choicesShown = false,
    this.picked,
    this.pickedByDefault = false,
    this.waitingAtEnd = false,
    this.paused = false,
    this.settingsOpen = false,
    this.savesOpen = false,
    this.savedAt,
    this.leaving = false,
    this.creditsScreen,
    this.creditsVideo = false,
  });

  final Phase phase;
  final String? storyPath;

  /// Why the last story couldn't be opened (the file's path), or `null`.
  final String? problem;

  /// The video node playing.
  final String? nodeId;
  final Duration position;
  final Duration duration;

  /// Whether the answers are on screen.
  final bool choicesShown;

  /// The answer the viewer picked, once they have.
  final int? picked;

  /// [picked] was taken for the viewer when the time ran out.
  final bool pickedByDefault;

  /// The video ended and waits: for an answer, or (without answers) for a
  /// click to go on ("pause on end").
  final bool waitingAtEnd;

  /// The pause menu is open.
  final bool paused;

  /// The settings are open (over the menu or the pause menu).
  final bool settingsOpen;

  /// An answer was picked: the answers fade out (while the video waited,
  /// before the next one starts).
  final bool leaving;

  /// The credits screen shown over the main menu (its id), or `null`.
  final String? creditsScreen;

  /// The credits video plays (over the main menu, whose music pauses).
  final bool creditsVideo;

  /// Whether the credits are showing.
  bool get creditsOpen => creditsScreen != null || creditsVideo;

  /// The saved games are open (to load one).
  final bool savesOpen;

  /// When the story's saved game was made, or `null` without one.
  final DateTime? savedAt;

  /// The story has a saved game to load.
  bool get hasSave => savedAt != null;

  Playthrough copyWith({
    Phase? phase,
    String? storyPath,
    String? Function()? problem,
    String? Function()? nodeId,
    Duration? position,
    Duration? duration,
    bool? choicesShown,
    int? Function()? picked,
    bool? pickedByDefault,
    bool? waitingAtEnd,
    bool? paused,
    bool? settingsOpen,
    bool? savesOpen,
    DateTime? Function()? savedAt,
    bool? leaving,
    String? Function()? creditsScreen,
    bool? creditsVideo,
  }) => Playthrough(
    phase: phase ?? this.phase,
    storyPath: storyPath ?? this.storyPath,
    problem: problem == null ? this.problem : problem(),
    nodeId: nodeId == null ? this.nodeId : nodeId(),
    position: position ?? this.position,
    duration: duration ?? this.duration,
    choicesShown: choicesShown ?? this.choicesShown,
    picked: picked == null ? this.picked : picked(),
    pickedByDefault: pickedByDefault ?? this.pickedByDefault,
    waitingAtEnd: waitingAtEnd ?? this.waitingAtEnd,
    paused: paused ?? this.paused,
    settingsOpen: settingsOpen ?? this.settingsOpen,
    savesOpen: savesOpen ?? this.savesOpen,
    savedAt: savedAt == null ? this.savedAt : savedAt(),
    leaving: leaving ?? this.leaving,
    creditsScreen: creditsScreen == null ? this.creditsScreen : creditsScreen(),
    creditsVideo: creditsVideo ?? this.creditsVideo,
  );
}

/// Runs the story: one method per thing the viewer does, and the video
/// engine's events.
class PlaythroughNotifier extends Notifier<Playthrough>
    implements VideoListener {
  Story? _story;
  FmvVariableState? _variables;

  /// The variables as they were when the current video started (what a
  /// save stores, so loading plays that video again from the same state).
  Map<String, Object> _variablesAtNode = const {};
  MusicDirector _music = MusicDirector();
  int _lastPicked = 0;
  final _random = math.Random();

  VideoEngine get _video => ref.read(videoEngineProvider);
  AudioEngine get _audio => ref.read(audioEngineProvider);
  StoryFiles get _files => ref.read(storyFilesProvider);

  /// The loaded story.
  Story? get story => _story;

  /// Where the loaded story's media are.
  StoryMedia get media => _media;
  StoryMedia _media = const PlainMedia();

  /// The variables' values now (their starting values outside a story), by
  /// name: what `$name` shows in texts.
  Map<String, Object> get variableValues =>
      _variables?.values ??
      {
        for (final MapEntry(:key, :value)
            in (_story?.project.variables ?? const {}).entries)
          key: value.initial,
      };

  /// The video node playing.
  FmvNode? get currentNode => _story?.node(state.nodeId);

  @override
  Playthrough build() {
    ref.read(videoEngineProvider).listener = this;
    // Keep both engines at the viewer's volume.
    ref.listen(
      settingsProvider,
      (_, settings) => applyVolume(settings),
      fireImmediately: true,
    );
    return const Playthrough();
  }

  // ---------------------------------------------------------------- story

  /// Asks for a story file and opens it.
  Future<void> openStory() async {
    final path = await _files.pickStory();
    if (path != null) await loadStory(path);
  }

  /// Opens the story at [path] (a .fmv or a .fmvpack) and shows its main
  /// menu.
  Future<void> loadStory(String path) async {
    final opened = await _files.openStory(path);
    final text = opened?.text;
    FmvProject? project;
    if (text != null) {
      try {
        project = FmvProject.decode(text);
      } on FmvFormatException {
        project = null;
      } on FormatException {
        project = null;
      }
    }
    if (project == null) {
      await opened?.media.close();
      state = state.copyWith(problem: () => path);
      return;
    }
    await _stopPlaying();
    await _media.close();
    _media = opened!.media;
    _story = Story(project);
    state = Playthrough(
      phase: Phase.menu,
      storyPath: path,
      savedAt: SaveGame.decode(_files.readSave(path))?.savedAt,
    );
    await _playMenuMusic();
  }

  /// The main menu's music: its screen's, or (older stories) the story's.
  FmvMusicTrack? get _menuMusic {
    final project = _story?.project;
    if (project == null) return null;
    return project.menuScreen.music ??
        switch (project.info.menuMusic) {
          final old? => FmvMusicTrack(
            track: old.track,
            fadeOutMs: old.fadeOutMs,
          ),
          null => null,
        };
  }

  /// The pause menu's music: its screen's, or (older stories) the story's.
  FmvMusicTrack? get _pauseMenuMusic {
    final project = _story?.project;
    if (project == null) return null;
    return project.pauseScreen.music ??
        switch (project.info.pauseMenuMusic) {
          final old? => FmvMusicTrack(
            track: old.track,
            fadeOutMs: old.fadeOutMs,
          ),
          null => null,
        };
  }

  Future<void> _playMenuMusic() async {
    if (_menuMusic case final music?) {
      await _run(MusicChannel.story, PlayMusic.of(music));
    }
  }

  /// Starts the story from the beginning, or from [save].
  Future<void> start({SaveGame? save}) async {
    final story = _story;
    if (story == null) return;
    final variables = FmvVariableState(story.project.variables);
    if (save != null) variables.restore(save.values);
    _variables = variables;
    _lastPicked = save?.lastPicked ?? 0;
    _music = MusicDirector(story.project.musicTracks);
    await _audio.stop(
      MusicChannel.story,
      fadeOutMs: _menuMusic?.fadeOutMs ?? 0,
    );
    final first = save != null && story.node(save.nodeId) != null
        ? save.nodeId
        : story.resolve(story.startId, variables);
    await _enter(first);
  }

  /// Loads the story's saved game.
  Future<void> loadSave() async {
    final path = state.storyPath;
    if (path == null) return;
    final save = SaveGame.decode(_files.readSave(path));
    if (save != null) await start(save: save);
  }

  /// Saves the current place (the video playing restarts when loaded).
  Future<void> save() async {
    final path = state.storyPath;
    final nodeId = state.nodeId;
    if (path == null || nodeId == null) return;
    final now = DateTime.now();
    await _files.writeSave(
      path,
      SaveGame(
        nodeId: nodeId,
        values: _variablesAtNode,
        lastPicked: _lastPicked,
        savedAt: now,
      ).encode(),
    );
    state = state.copyWith(savedAt: () => now);
  }

  /// Back to the main menu.
  Future<void> toMenu() async {
    await _stopPlaying();
    state = Playthrough(
      phase: _story == null ? Phase.noStory : Phase.menu,
      storyPath: state.storyPath,
      savedAt: state.savedAt,
    );
    await _playMenuMusic();
  }

  Future<void> _stopPlaying() async {
    await _video.stop();
    final stops = _music.stopAll();
    await _run(MusicChannel.story, stops.story);
    await _run(MusicChannel.pause, stops.pause);
    // The menus' music, if it was playing.
    await _audio.stop(MusicChannel.story);
    await _audio.stop(MusicChannel.pauseMenu);
  }

  // -------------------------------------------------------------- playing

  Future<void> _enter(String? nodeId) async {
    final story = _story!;
    final node = story.node(nodeId);
    if (node == null) {
      await toMenu();
      return;
    }
    final variables = _variables!;
    _variablesAtNode = Map.of(variables.values);
    state = state.copyWith(
      phase: Phase.playing,
      nodeId: () => nodeId,
      position: Duration.zero,
      duration: Duration.zero,
      choicesShown: false,
      picked: () => null,
      pickedByDefault: false,
      waitingAtEnd: false,
      paused: false,
      settingsOpen: false,
      savesOpen: false,
      leaving: false,
    );
    await _run(MusicChannel.story, _music.enterVideo(node));
    final video = node.video;
    if (video == null) {
      // Nothing to show: go on as if it had played.
      onCompleted();
      return;
    }
    await _video.play(_media.playable(video));
    await _video.preload({
      for (final id in story.upcoming(node, variables))
        if (story.node(id)?.video case final next?) _media.playable(next),
    });
  }

  @override
  void onPosition(Duration position, Duration duration) {
    final node = currentNode;
    if (node == null || state.phase != Phase.playing) return;
    state = state.copyWith(position: position, duration: duration);
    final remaining = duration - position;
    if (node.isBranched &&
        !state.choicesShown &&
        duration > Duration.zero &&
        remaining.inMilliseconds <= _showAnswersBefore(node)) {
      _showChoices(node);
    }
  }

  /// How long before the end of [node]'s video its answers appear: the
  /// choosing time, or, for a video that waits with none, the answer
  /// screen's fade-in (so it's in when the video stops).
  int _showAnswersBefore(FmvNode node) {
    final settings = _story!.settingsOf(node);
    if (settings.pauseOnEnd && settings.selectionTimeMs == 0) {
      return _story!.project.choiceScreenOf(node).fadeInMs;
    }
    return settings.selectionTimeMs;
  }

  void _showChoices(FmvNode node) {
    state = state.copyWith(choicesShown: true);
    final commands = _music.choicesAppear(
      node,
      _story!.project.choiceScreenOf(node),
    );
    _run(MusicChannel.story, commands.story);
    _run(MusicChannel.pause, commands.pause);
  }

  /// The viewer picks answer [index].
  void pick(int index) {
    final node = currentNode;
    final count = node?.choices?.length ?? 0;
    if (node == null ||
        !state.choicesShown ||
        state.picked != null ||
        index < 0 ||
        index >= count) {
      return;
    }
    _lastPicked = index;
    // The answers fade out at once; the video plays on to its end (or, if
    // it waits there, the next one starts once they have gone).
    state = state.copyWith(picked: () => index, leaving: true);
    _choiceMade();
    if (state.waitingAtEnd) {
      // The answer screen fades out first.
      final fade = _story!.project.choiceScreenOf(node).fadeOutMs;
      if (fade <= 0) {
        _advance();
        return;
      }
      Future<void>.delayed(Duration(milliseconds: fade), () {
        if (currentNode == node && state.leaving) _advance();
      });
    }
  }

  /// Goes on after a video that waits at its end (no answers).
  void continueAtEnd() {
    final node = currentNode;
    if (node == null || !state.waitingAtEnd || node.isBranched) return;
    _advance();
  }

  // -------------------------------------------------------------- credits

  /// The menu's Credits button: its credits screen, or its video (full
  /// window, the menu's music paused). `false` when it links neither (an
  /// older story): the Player shows its own.
  bool openCredits() {
    final project = _story?.project;
    if (project == null || state.phase != Phase.menu) return false;
    final button = project.menuScreen.elements
        .where((e) => e.kind == 'credits')
        .firstOrNull;
    if (button?.screen case final id? when project.screens.containsKey(id)) {
      state = state.copyWith(creditsScreen: () => id);
      return true;
    }
    if (button?.video case final path?) {
      state = state.copyWith(creditsVideo: true);
      _audio.pauseChannel(MusicChannel.story);
      _video.play(_media.playable(path));
      return true;
    }
    return false;
  }

  /// Back to the menu from the credits (the video skipped or ended).
  void closeCredits() {
    if (!state.creditsOpen) return;
    if (state.creditsVideo) {
      _video.stop();
      _audio.resumeChannel(MusicChannel.story);
    }
    state = state.copyWith(creditsScreen: () => null, creditsVideo: false);
  }

  @override
  void onCompleted() {
    if (state.creditsVideo) {
      closeCredits();
      return;
    }
    final node = currentNode;
    if (node == null || state.phase != Phase.playing) return;
    _run(MusicChannel.story, _music.videoEnded());
    final waits = _story!.settingsOf(node).pauseOnEnd;
    if (node.isBranched) {
      // A video shorter than the choosing time shows its answers now.
      if (!state.choicesShown) _showChoices(node);
      if (state.picked == null) {
        if (waits) {
          state = state.copyWith(waitingAtEnd: true);
          return;
        }
        final choice = _story!.defaultChoice(
          node,
          lastPicked: _lastPicked,
          random: _random,
        );
        _lastPicked = choice;
        state = state.copyWith(picked: () => choice, pickedByDefault: true);
        _choiceMade();
      }
    } else if (waits) {
      state = state.copyWith(waitingAtEnd: true);
      return;
    }
    _advance();
  }

  void _advance() {
    final node = currentNode!;
    final next = _story!.resolve(
      _story!.nextOf(node, state.picked ?? 0),
      _variables!,
    );
    _enter(next);
  }

  /// Opens the pause menu: the video and its music pause, and the pause
  /// menu's own music (if the story has one) plays.
  void pause() {
    if (state.phase != Phase.playing || state.paused) return;
    _video.pause();
    _audio.pauseAll();
    if (_pauseMenuMusic case final music?) {
      _run(MusicChannel.pauseMenu, PlayMusic.of(music));
    }
    state = state.copyWith(paused: true);
  }

  /// Closes the pause menu and plays on.
  void resume() {
    if (!state.paused) return;
    state = state.copyWith(
      paused: false,
      settingsOpen: false,
      savesOpen: false,
    );
    _audio.stop(
      MusicChannel.pauseMenu,
      fadeOutMs: _pauseMenuMusic?.fadeOutMs ?? 0,
    );
    _video.resume();
    _audio.resumeAll();
  }

  void togglePause() => state.paused ? resume() : pause();

  void openSettings() => state = state.copyWith(settingsOpen: true);

  void closeSettings() => state = state.copyWith(settingsOpen: false);

  /// Opens the saved games (to load one).
  void openSaves() => state = state.copyWith(savesOpen: true);

  void closeSaves() => state = state.copyWith(savesOpen: false);

  /// Applies the viewer's volume to both engines.
  void applyVolume(PlayerSettings settings) {
    _video.setVolume(settings.volume);
    _audio.setVolume(settings.volume);
  }

  /// An answer is taken: the music while choosing fades, the story's goes
  /// on.
  void _choiceMade() {
    final commands = _music.choiceMade();
    _run(MusicChannel.pause, commands.pause);
    _run(MusicChannel.story, commands.story);
  }

  Future<void> _run(MusicChannel channel, MusicCommand? command) async {
    switch (command) {
      case PlayMusic(
        :final track,
        :final loop,
        :final volume,
        :final fadeInMs,
        :final replaceFadeOutMs,
      ):
        await _audio.play(
          channel,
          _media.playable(track),
          loop: loop,
          volume: volume,
          fadeInMs: fadeInMs,
          replaceFadeOutMs: replaceFadeOutMs,
          onFinished: channel == MusicChannel.story
              ? _music.trackFinished
              : null,
        );
      case StopMusic(:final fadeOutMs):
        await _audio.stop(channel, fadeOutMs: fadeOutMs);
      case PauseMusic():
        _audio.pauseChannel(channel);
      case ResumeMusic():
        _audio.resumeChannel(channel);
      case null:
        break;
    }
  }
}

final playthroughProvider = NotifierProvider<PlaythroughNotifier, Playthrough>(
  PlaythroughNotifier.new,
);

// The Player's state, for its screens to show: where it is (no story, the
// menu, playing) and what's on screen.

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

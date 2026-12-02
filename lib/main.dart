// Entry point: initializes video and the window, then opens the Player
// (with a story given on the command line, if any).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/app/settings.dart';
import 'package:nutria_fmv_player/app/window.dart';
import 'package:nutria_fmv_player/services/story_files.dart';
import 'package:nutria_fmv_player/ui/player_home.dart';
import 'package:nutria_fmv_protocol/bundle.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await windowManager.ensureInitialized();
  // The licences of the fonts screens can use.
  registerScreenFontLicences();
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      storyFilesProvider.overrideWithValue(LocalStoryFiles(preferences)),
    ],
  );
  // Opening a story with the Player passes it as the first argument.
  if (args.isNotEmpty &&
      (args.first.toLowerCase().endsWith('.fmv') ||
          args.first.toLowerCase().endsWith('.$kFmvBundleExtension'))) {
    await container.read(playthroughProvider.notifier).loadStory(args.first);
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const PlayerApp()),
  );
}

/// The Player app: the home screen with the Player's keys.
class PlayerApp extends StatelessWidget {
  const PlayerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Nutria FMV Player',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFF4E6A),
        brightness: Brightness.dark,
      ),
    ),
    home: const Scaffold(body: PlayerKeys(child: PlayerHome())),
  );
}

/// The Player's keys:
/// - Escape: back (closes the credits, the settings or the saved games) or
///   the pause menu; Space: the pause menu;
/// - 1 to 9: pick that answer; Enter: go on after a video that waits;
/// - F or F11: full screen;
/// - Up and Down: volume.
///
/// And a gamepad's: B is Escape, Start the pause menu (A and the d-pad or
/// stick pick answers, see `ChoiceInput`), A goes on after a video that
/// waits.
class PlayerKeys extends ConsumerStatefulWidget {
  const PlayerKeys({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PlayerKeys> createState() => _PlayerKeysState();
}

class _PlayerKeysState extends ConsumerState<PlayerKeys> {
  StreamSubscription<ScreenInputAction>? _gamepad;

  @override
  void initState() {
    super.initState();
    _gamepad = gamepadActions().listen((action) {
      final playthrough = ref.read(playthroughProvider.notifier);
      switch (action) {
        case ScreenInputAction.back:
          _back();
        case ScreenInputAction.menu:
          playthrough.togglePause();
        case ScreenInputAction.confirm:
          playthrough.continueAtEnd();
        default:
          break;
      }
    });
  }

  @override
  void dispose() {
    unawaited(_gamepad?.cancel());
    super.dispose();
  }

  /// Escape: closes what's open, else pauses (or resumes).
  void _back() {
    final playthrough = ref.read(playthroughProvider.notifier);
    final p = ref.read(playthroughProvider);
    if (p.creditsOpen) {
      playthrough.closeCredits();
    } else if (p.settingsOpen) {
      playthrough.closeSettings();
    } else if (p.savesOpen) {
      playthrough.closeSaves();
    } else {
      playthrough.togglePause();
    }
  }

  @override
  Widget build(BuildContext context) {
    final playthrough = ref.read(playthroughProvider.notifier);
    final settings = ref.read(settingsProvider.notifier);
    void volume(double by) =>
        settings.setVolume(ref.read(settingsProvider).volume + by);
    final fullScreen = ref.read(fullScreenProvider.notifier).toggle;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _back,
        const SingleActivator(LogicalKeyboardKey.space):
            playthrough.togglePause,
        const SingleActivator(LogicalKeyboardKey.enter):
            playthrough.continueAtEnd,
        const SingleActivator(LogicalKeyboardKey.keyF): fullScreen,
        const SingleActivator(LogicalKeyboardKey.f11): fullScreen,
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => volume(10),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => volume(-10),
        for (var i = 1; i <= 9; i++)
          SingleActivator(LogicalKeyboardKey(0x30 + i)): () =>
              playthrough.pick(i - 1),
      },
      child: Focus(autofocus: true, child: widget.child),
    );
  }
}

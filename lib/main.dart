// Entry point: initializes video and the window, then opens the Player
// (with a story given on the command line, if any). The Player itself is
// the nutria_fmv_playback package, in the Maker's repository.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:nutria_fmv_playback/nutria_fmv_playback.dart';
import 'package:nutria_fmv_player/desktop_window.dart';
import 'package:nutria_fmv_protocol/bundle.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await windowManager.ensureInitialized();
  // The licences of the fonts screens can use.
  registerScreenFontLicences();
  final preferences = await SharedPreferences.getInstance();
  // A game exported from the Maker: this program, renamed, with its story
  // next to it. It plays that story and no other.
  final ownStory = args.isEmpty ? gameStoryPath() : null;
  final isGame = ownStory != null;
  final container = ProviderContainer(
    overrides: [
      storyFilesProvider.overrideWithValue(LocalStoryFiles(preferences)),
      playerWindowProvider.overrideWithValue(const DesktopWindow()),
      canOpenStoriesProvider.overrideWithValue(!isGame),
    ],
  );
  // Opening a story with the Player passes it as the first argument.
  final story =
      ownStory ??
      (args.isNotEmpty &&
              (args.first.toLowerCase().endsWith('.fmv') ||
                  args.first.toLowerCase().endsWith('.$kFmvBundleExtension'))
          ? args.first
          : null);
  if (story != null) {
    await container.read(playthroughProvider.notifier).loadStory(story);
  }
  runApp(
    UncontrolledProviderScope(container: container, child: const PlayerApp()),
  );
}

/// The story of a game exported from the Maker: `<exe name>.fmvpack`, or
/// `story.fmvpack`, next to this program; `null` when there's none (the
/// Player as such).
String? gameStoryPath() {
  final exe = File(Platform.resolvedExecutable);
  final name = p.basenameWithoutExtension(exe.path);
  for (final file in ['$name.$kFmvBundleExtension', kGameStoryFile]) {
    final path = p.join(exe.parent.path, file);
    if (File(path).existsSync()) return path;
  }
  return null;
}

/// The story file of an exported game, next to its program.
const kGameStoryFile = 'story.$kFmvBundleExtension';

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

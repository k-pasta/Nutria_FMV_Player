// A designed screen as the Player shows it: with its background, its
// fonts, and the story's variables in its texts; and what Load does.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/ui/screen_parts.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';

/// [screen] with the Player's additions: its background, and its font
/// files once loaded.
class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({
    super.key,
    required this.screen,
    required this.content,
    this.visibility = 1,
  });

  final FmvMenuScreen screen;
  final ScreenContent content;

  /// How far the screen has come in (see [ScreenView.visibility]).
  final double visibility;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fonts = loadedFonts(ref, screen);
    final notifier = ref.read(playthroughProvider.notifier);
    return ScreenView(
      screen: screen,
      // `$name` in the author's texts shows that variable.
      content: content.resolve != null
          ? content
          : content.withResolve(
              (text) => fmvInterpolate(text, notifier.variableValues),
            ),
      background: backgroundOf(screen),
      fontFamilyOf: (path) => fonts[path],
      visibility: visibility,
    );
  }
}

/// What Load does: the saved games screen when the story designed one,
/// else loading the saved game straight away.
void openLoad(PlaythroughNotifier notifier) {
  final project = notifier.story?.project;
  if (project != null && !project.savesScreen.isEmpty) {
    notifier.openSaves();
  } else {
    notifier.loadSave();
  }
}

// The pause menu over the stopped video.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/app/window.dart';
import 'package:nutria_fmv_player/ui/default_screens.dart';
import 'package:nutria_fmv_player/ui/screens/player_screen.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';

/// The pause menu over the stopped video, designed or the default one.
class PauseMenu extends ConsumerWidget {
  const PauseMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(playthroughProvider.notifier);
    final hasSave = ref.watch(playthroughProvider.select((p) => p.hasSave));
    final project = notifier.story!.project;
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.55),
      child: PlayerScreen(
        screen: designedOr(project.pauseScreen, kDefaultPauseScreen),
        content: ScreenContent(
          title: project.info.title,
          description: project.info.description,
          disabled: {if (!hasSave) 'load'},
          onButton: (kind) => switch (kind) {
            'resume' => notifier.resume(),
            'save' => notifier.save(),
            'load' => openLoad(notifier),
            'settings' => notifier.openSettings(),
            'mainMenu' => notifier.toMenu(),
            'quit' => quitApp(),
            _ => null,
          },
        ),
      ),
    );
  }
}

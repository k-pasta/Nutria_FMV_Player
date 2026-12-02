// The story's main menu, and its credits (a screen, a video, or the
// Player's own box for older stories).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/app/window.dart';
import 'package:nutria_fmv_player/services/video_engine.dart';
import 'package:nutria_fmv_player/ui/default_screens.dart';
import 'package:nutria_fmv_player/ui/screens/player_screen.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';

/// The story's main menu, designed or the default one.
class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(playthroughProvider.notifier);
    final hasSave = ref.watch(playthroughProvider.select((p) => p.hasSave));
    final creditsScreen = ref.watch(
      playthroughProvider.select((p) => p.creditsScreen),
    );
    final creditsVideo = ref.watch(
      playthroughProvider.select((p) => p.creditsVideo),
    );
    final project = notifier.story!.project;
    // The credits: their video (a click skips it), or their screen.
    if (creditsVideo) {
      return GestureDetector(
        onTap: notifier.closeCredits,
        child: ColoredBox(
          color: const Color(0xFF000000),
          child: ref.read(videoEngineProvider).view(BoxFit.contain),
        ),
      );
    }
    if (project.screens[creditsScreen] case final credits?) {
      return PlayerScreen(
        screen: credits,
        content: ScreenContent(
          title: project.info.title,
          description: project.info.description,
          onButton: (kind) {
            if (kind == 'back') notifier.closeCredits();
          },
        ),
      );
    }
    return PlayerScreen(
      screen: designedOr(project.menuScreen, kDefaultMenuScreen),
      content: ScreenContent(
        title: project.info.title,
        description: project.info.description,
        disabled: {if (!hasSave) 'load'},
        onButton: (kind) => switch (kind) {
          'start' => notifier.start(),
          'load' => openLoad(notifier),
          'settings' => notifier.openSettings(),
          'credits' =>
            notifier.openCredits() ? null : _showCredits(context, project.info),
          'quit' => quitApp(),
          _ => null,
        },
      ),
    );
  }
}

void _showCredits(BuildContext context, FmvProjectInfo info) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(info.title ?? ''),
        content: Text(
          [
            if (info.description case final d?) plainTextOf(d),
            'Made with Nutria FMV.',
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );

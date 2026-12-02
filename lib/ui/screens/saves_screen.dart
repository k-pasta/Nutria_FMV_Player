// The saved games, to load one.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/ui/default_screens.dart';
import 'package:nutria_fmv_player/ui/screens/player_screen.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';

/// "Saved 19 Nov, 21:14": when a saved game was made.
String saveLabel(DateTime at) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  String two(int n) => n.toString().padLeft(2, '0');
  return 'Saved ${at.day} ${months[at.month - 1]}, '
      '${two(at.hour)}:${two(at.minute)}';
}

/// The saved games, to load one.
class SavesScreen extends ConsumerWidget {
  const SavesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(playthroughProvider.notifier);
    final savedAt = ref.watch(playthroughProvider.select((p) => p.savedAt));
    final project = notifier.story?.project;
    return ColoredBox(
      // A screen of its own: what's behind doesn't show through.
      color: Colors.black,
      child: PlayerScreen(
        screen: designedOr(
          project?.savesScreen ?? const FmvMenuScreen(),
          kDefaultSavesScreen,
        ),
        content: ScreenContent(
          title: project?.info.title,
          saves: [if (savedAt != null) saveLabel(savedAt)],
          onSaveSlot: (_) {
            notifier.closeSaves();
            notifier.loadSave();
          },
          onButton: (kind) {
            if (kind == 'back') notifier.closeSaves();
          },
        ),
      ),
    );
  }
}

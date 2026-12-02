// The answers over the video, on the node's answer screen.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutria_fmv_player/app/playthrough.dart';
import 'package:nutria_fmv_player/ui/default_screens.dart';
import 'package:nutria_fmv_player/ui/screens/player_screen.dart';
import 'package:nutria_fmv_protocol/nutria_fmv_protocol.dart';
import 'package:nutria_fmv_screens/nutria_fmv_screens.dart';

/// The answers over the video, once it's time to choose, on the node's
/// answer screen.
class ChoicesOverlay extends ConsumerWidget {
  const ChoicesOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(playthroughProvider);
    final notifier = ref.read(playthroughProvider.notifier);
    final story = notifier.story!;
    final node = notifier.currentNode;
    if (node == null || !p.choicesShown) return const SizedBox.shrink();
    final settings = story.settingsOf(node);
    final remaining = p.duration - p.position;
    final timeLeft = settings.showTimer && !p.waitingAtEnd && p.picked == null
        ? (remaining.inMilliseconds / settings.selectionTimeMs).clamp(0.0, 1.0)
        : null;
    final design = designedOr(
      story.project.choiceScreenOf(node),
      kDefaultChoiceScreen,
    );
    final layout = design.elements
        .where((e) => e.kind == 'choices')
        .firstOrNull;
    final answers = [for (final c in node.choices!) c.text];
    // The screen comes in over its fade-in (once per video), and fades out
    // after a pick while the video waits; its own background goes over the
    // video.
    return TweenAnimationBuilder<double>(
      key: ValueKey(p.nodeId),
      tween: Tween(begin: 0, end: p.leaving ? 0 : 1),
      duration: Duration(
        milliseconds: p.leaving ? design.fadeOutMs : design.fadeInMs,
      ),
      curve: Curves.easeOut,
      // The keys (shared with the Maker's preview) highlight and pick.
      builder: (context, visibility, _) => ChoiceInput(
        key: ValueKey(p.nodeId),
        count: answers.length,
        layout: layout?.layout ?? FmvChoiceLayout.vertical,
        rotation: layout?.rotation ?? 0,
        aspect: MediaQuery.sizeOf(context).aspectRatio,
        enabled: p.picked == null,
        onPick: notifier.pick,
        actions: gamepadActions(),
        builder: (context, highlight) => PlayerScreen(
          screen: design,
          visibility: visibility,
          content: ScreenContent(
            question: node.question,
            answers: answers,
            picked: p.picked,
            pickedByDefault: p.pickedByDefault,
            focused: highlight.focused,
            pressed: highlight.pressed,
            onFocus: highlight.focus,
            timeLeft: timeLeft,
            onAnswer: notifier.pick,
          ),
        ),
      ),
    );
  }
}

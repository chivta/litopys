import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../widgets/actions.dart';
import '../../widgets/dog_ear.dart';
import 'timer_state.dart';

const _tick = Duration(seconds: 1);
const _mainButtonSize = 96.0;

String clock(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});

  @override
  ConsumerState<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends ConsumerState<TimerScreen> {
  late final Timer _ticker;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(_tick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _finish(TimerState timer) async {
    setState(() => _finishing = true);
    final notifier = ref.read(timerProvider.notifier);
    final stopped = timer.pause(DateTime.now());
    await notifier.set(stopped);
    if (!mounted) return;
    final entered = await promptText(
      context,
      title: context.l10n.whereStopped,
      label: context.l10n.stoppedAtLabel,
      keyboard: TextInputType.number,
    );
    if (entered == null) {
      if (!timer.paused) await notifier.set(stopped.resume(DateTime.now()));
    } else if (mounted) {
      final saved = await runAction(
        context,
        ref,
        (api) => api.logSession(
          stopped.readId,
          startedAt: stopped.startedAt,
          elapsed: stopped.elapsed(DateTime.now()),
          page: int.tryParse(entered),
        ),
      );
      if (saved) {
        if (mounted) context.pop();
        await notifier.set(null);
        return;
      }
    }
    if (mounted) setState(() => _finishing = false);
  }

  Future<void> _discard() async {
    final notifier = ref.read(timerProvider.notifier);
    final sure = await confirm(
      context,
      title: context.l10n.discardTitle,
      message: context.l10n.discardMessage,
      action: context.l10n.discard,
    );
    if (!sure || !mounted) return;
    context.pop();
    await notifier.set(null);
  }

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(timerProvider);
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Palette.aubergine,
      appBar: AppBar(
        backgroundColor: Palette.aubergine,
        foregroundColor: Palette.paper,
        leading: IconButton(
          tooltip: l10n.keepRunning,
          onPressed: context.pop,
          icon: const Icon(Icons.keyboard_arrow_down),
        ),
      ),
      body: timer == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(Space.l),
                child: Column(
                  children: [
                    Text(
                      timer.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(color: Palette.paper),
                    ),
                    Expanded(
                      child: Center(
                        child: DogEar(
                          fold: Space.xl * 1.5,
                          corner: Space.l,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: Space.xl * 2,
                              horizontal: Space.m,
                            ),
                            color: Palette.paper,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FittedBox(
                                  child: Text(
                                    clock(timer.elapsed(DateTime.now())),
                                    style: text.displayLarge?.copyWith(
                                      fontFeatures: tabular,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: Space.s),
                                Text(
                                  timer.paused
                                      ? l10n.statusPaused
                                      : l10n.statusReading,
                                  style: text.labelLarge?.copyWith(
                                    color: Palette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Palette.paper,
                            ),
                            onPressed: _finishing ? null : _discard,
                            child: Text(l10n.discard),
                          ),
                        ),
                        IconButton.filled(
                          tooltip: timer.paused ? l10n.resume : l10n.pause,
                          style: IconButton.styleFrom(
                            backgroundColor: Palette.apricot,
                            foregroundColor: Palette.ink,
                            fixedSize: const Size.square(_mainButtonSize),
                          ),
                          iconSize: 48,
                          onPressed: _finishing
                              ? null
                              : () => ref
                                    .read(timerProvider.notifier)
                                    .set(
                                      timer.paused
                                          ? timer.resume(DateTime.now())
                                          : timer.pause(DateTime.now()),
                                    ),
                          icon: Icon(
                            timer.paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Palette.paper,
                            ),
                            onPressed: _finishing ? null : () => _finish(timer),
                            child: Text(l10n.finish),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

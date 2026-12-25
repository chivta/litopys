import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'features/timer/timer_state.dart';
import 'theme/theme.dart';

import 'l10n/l10n.dart';

class Shell extends ConsumerWidget {
  const Shell(this.shell, {super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(timerProvider);
    final l10n = context.l10n;
    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (timer != null)
            Material(
              color: Palette.aubergine,
              child: ListTile(
                textColor: Palette.paper,
                iconColor: Palette.apricot,
                leading: Icon(
                  timer.paused ? Icons.pause_circle : Icons.timer_outlined,
                ),
                title: Text(
                  timer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  timer.paused ? l10n.timerPaused : l10n.timerRunning,
                ),
                trailing: const Icon(Icons.keyboard_arrow_up),
                onTap: () => context.push('/timer'),
              ),
            ),
          NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: l10n.navHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.collections_bookmark_outlined),
                selectedIcon: const Icon(Icons.collections_bookmark),
                label: l10n.library,
              ),
              NavigationDestination(
                icon: const Icon(Icons.calendar_month_outlined),
                selectedIcon: const Icon(Icons.calendar_month),
                label: l10n.calendar,
              ),
              NavigationDestination(
                icon: const Icon(Icons.format_quote_outlined),
                selectedIcon: const Icon(Icons.format_quote),
                label: l10n.notes,
              ),
              NavigationDestination(
                icon: const Icon(Icons.bar_chart_outlined),
                selectedIcon: const Icon(Icons.bar_chart),
                label: l10n.stats,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

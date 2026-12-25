import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../widgets/actions.dart';
import '../../widgets/goal_dialogs.dart';
import '../../widgets/language_switch.dart';
import '../../widgets/section.dart';
import '../../widgets/states.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _importing = false;

  Future<void> _import() async {
    final file = await FilePicker.pickFile();
    if (file == null || !mounted) return;
    setState(() => _importing = true);
    late ImportResult result;
    final ok = await runAction(
      context,
      ref,
      (api) async => result = await api.importBackup(file.path!),
    );
    if (!mounted) return;
    setState(() => _importing = false);
    if (!ok) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.backupImported),
        content: Text(
          context.l10n.importSummary(
            context.l10n.bookCount(result.books),
            context.l10n.noteCount(result.notes),
            context.l10n.collectionCount(result.collections),
            result.skipped,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.done),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.xl),
        children: [
          SectionTitle(l10n.language),
          const LanguageSwitch(),
          SectionTitle(l10n.server),
          Card(
            child: ListTile(
              leading: const Icon(Icons.dns_outlined),
              title: Text(ref.watch(connectionProvider)!.url),
              subtitle: Text(l10n.changeServer),
              onTap: () => context.push('/setup'),
            ),
          ),
          SectionTitle(l10n.goals),
          AsyncView(
            value: ref.watch(goalsProvider),
            onRetry: () => ref.invalidate(goalsProvider),
            skeleton: const Skeleton(height: 144),
            builder: _goals,
          ),
          SectionTitle(l10n.import),
          Card(
            child: ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(l10n.importBackup),
              subtitle: Text(_importing ? l10n.importing : l10n.pickBackup),
              trailing: _importing
                  ? const SizedBox.square(
                      dimension: Space.l,
                      child: CircularProgressIndicator(),
                    )
                  : null,
              onTap: _importing ? null : _import,
            ),
          ),
        ],
      ),
    );
  }

  Widget _goals(Goals goals) {
    final l10n = context.l10n;
    final year = DateTime.now().year;
    final current = goals.yearly
        .where((g) => g.year == year)
        .firstOrNull
        ?.target;
    final daily = goals.daily;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.today_outlined),
            title: Text(l10n.dailyGoal),
            subtitle: Text(switch (daily?.condition) {
              null => l10n.notSet,
              GoalCondition.page => l10n.pagesADay(daily!.target),
              GoalCondition.minute => l10n.minutesADay(daily!.target),
            }),
            onTap: () => editDailyGoal(context, ref, daily),
          ),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: Text(l10n.booksInYear(year)),
            subtitle: Text(
              current == null ? l10n.notSet : l10n.bookCount(current),
            ),
            onTap: () => editYearlyGoal(context, ref, year, current),
          ),
        ],
      ),
    );
  }
}

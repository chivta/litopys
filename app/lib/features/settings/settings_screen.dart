import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../theme/theme.dart';
import '../../widgets/actions.dart';
import '../../widgets/format.dart';
import '../../widgets/goal_dialogs.dart';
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
        title: const Text('Backup imported'),
        content: Text(
          '${plural(result.books, 'book')}, ${plural(result.notes, 'note')} '
          'and ${plural(result.collections, 'collection')} added. '
          '${result.skipped} already there.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.xl),
      children: [
        const SectionTitle('Server'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: Text(ref.watch(connectionProvider)!.url),
            subtitle: const Text('Change address or token'),
            onTap: () => context.push('/setup'),
          ),
        ),
        const SectionTitle('Goals'),
        AsyncView(
          value: ref.watch(goalsProvider),
          onRetry: () => ref.invalidate(goalsProvider),
          skeleton: const Skeleton(height: 144),
          builder: _goals,
        ),
        const SectionTitle('Import'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Import a backup'),
            subtitle: Text(
              _importing
                  ? 'Importing, this can take a minute'
                  : 'Pick a .bookmory backup file',
            ),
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

  Widget _goals(Goals goals) {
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
            title: const Text('Daily goal'),
            subtitle: Text(
              daily == null
                  ? 'Not set'
                  : '${daily.target} ${daily.condition.unit} a day',
            ),
            onTap: () => editDailyGoal(context, ref, daily),
          ),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: Text('Books in $year'),
            subtitle: Text(
              current == null ? 'Not set' : plural(current, 'book'),
            ),
            onTap: () => editYearlyGoal(context, ref, year, current),
          ),
        ],
      ),
    );
  }
}

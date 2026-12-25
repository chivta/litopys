import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../theme/theme.dart';
import 'actions.dart';

const _defaultDailyTarget = 20;

Future<void> editDailyGoal(
  BuildContext context,
  WidgetRef ref,
  DailyGoal? current,
) async {
  var condition = current?.condition ?? GoalCondition.page;
  final target = TextEditingController(
    text: '${current?.target ?? _defaultDailyTarget}',
  );
  final result = await showDialog<({DailyGoal? goal})>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Daily goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<GoalCondition>(
              segments: const [
                ButtonSegment(value: GoalCondition.page, label: Text('Pages')),
                ButtonSegment(
                  value: GoalCondition.minute,
                  label: Text('Minutes'),
                ),
              ],
              selected: {condition},
              onSelectionChanged: (s) => setState(() => condition = s.first),
            ),
            const SizedBox(height: Space.m),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '${condition.unit} a day'),
            ),
          ],
        ),
        actions: [
          if (current != null)
            TextButton(
              onPressed: () => Navigator.pop(context, (goal: null)),
              child: const Text('Remove'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(target.text);
              if (value == null || value <= 0) return;
              Navigator.pop(context, (goal: DailyGoal(condition, value)));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (result != null && context.mounted) {
    await runAction(context, ref, (api) => api.setDailyGoal(result.goal));
  }
}

Future<void> editYearlyGoal(
  BuildContext context,
  WidgetRef ref,
  int year,
  int? current,
) async {
  final entered = await promptText(
    context,
    title: 'Goal for $year',
    label: 'Books to finish',
    initial: current?.toString() ?? '',
    keyboard: TextInputType.number,
  );
  final target = int.tryParse(entered ?? '');
  if (target == null || target <= 0 || !context.mounted) return;
  await runAction(context, ref, (api) => api.setYearlyGoal(year, target));
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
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
        title: Text(context.l10n.dailyGoal),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<GoalCondition>(
              segments: [
                ButtonSegment(
                  value: GoalCondition.page,
                  label: Text(context.l10n.pages),
                ),
                ButtonSegment(
                  value: GoalCondition.minute,
                  label: Text(context.l10n.minutesLabel),
                ),
              ],
              selected: {condition},
              onSelectionChanged: (s) => setState(() => condition = s.first),
            ),
            const SizedBox(height: Space.m),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: condition == GoalCondition.page
                    ? context.l10n.pagesADayField
                    : context.l10n.minutesADayField,
              ),
            ),
          ],
        ),
        actions: [
          if (current != null)
            TextButton(
              onPressed: () => Navigator.pop(context, (goal: null)),
              child: Text(context.l10n.remove),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(target.text);
              if (value == null || value <= 0) return;
              Navigator.pop(context, (goal: DailyGoal(condition, value)));
            },
            child: Text(context.l10n.save),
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
    title: context.l10n.goalForYear(year),
    label: context.l10n.booksToFinish,
    initial: current?.toString() ?? '',
    keyboard: TextInputType.number,
  );
  final target = int.tryParse(entered ?? '');
  if (target == null || target <= 0 || !context.mounted) return;
  await runAction(context, ref, (api) => api.setYearlyGoal(year, target));
}

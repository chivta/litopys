import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_row.dart';
import '../../widgets/dog_ear.dart';
import '../../widgets/format.dart';
import '../../widgets/states.dart';

const _cellGap = 4.0;
final _aMonday = DateTime(2024);
final _queryMonth = DateFormat('yyyy-MM');

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month = DateUtils.dateOnly(DateTime.now()).copyWith(day: 1);

  void _move(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final key = _queryMonth.format(_month);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.calendar)),
      body: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: context.l10n.previousMonth,
                onPressed: () => _move(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  capitalized(context.l10n.monthTitle(_month)),
                  textAlign: TextAlign.center,
                  style: text.titleLarge,
                ),
              ),
              IconButton(
                tooltip: context.l10n.nextMonth,
                onPressed: () => _move(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(calendarProvider(key).future),
              child: AsyncView(
                value: ref.watch(calendarProvider(key)),
                onRetry: () => ref.invalidate(calendarProvider(key)),
                builder: _grid,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid(CalendarMonth data) {
    final text = Theme.of(context).textTheme;
    final days = {for (final day in data.days) day.date.day: day};
    final leading = _month.weekday - DateTime.monday;
    final count = DateUtils.getDaysInMonth(_month.year, _month.month);
    final read = data.days.where((d) => d.bookIds.isNotEmpty).length;
    final finished = data.days.expand((d) => d.finishedBookIds).length;
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.s, Space.s, Space.s, Space.xl),
      children: [
        Row(
          children: [
            for (var i = 0; i < DateTime.daysPerWeek; i++)
              Expanded(
                child: Text(
                  l10n.weekday(DateUtils.addDaysToDate(_aMonday, i)),
                  textAlign: TextAlign.center,
                  style: text.labelSmall,
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.s),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: DateTime.daysPerWeek,
          childAspectRatio: coverRatio,
          mainAxisSpacing: _cellGap,
          crossAxisSpacing: _cellGap,
          children: [
            for (var i = 0; i < leading; i++) const SizedBox(),
            for (var day = 1; day <= count; day++) _cell(data, day, days[day]),
          ],
        ),
        const SizedBox(height: Space.l),
        Text(
          read == 0
              ? l10n.noReadingMonth
              : '${l10n.daysWithBook(read)} · ${l10n.booksFinished(finished)}',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: Palette.muted),
        ),
      ],
    );
  }

  Widget _cell(CalendarMonth data, int number, CalendarDay? day) {
    final text = Theme.of(context).textTheme;
    final date = DateTime(_month.year, _month.month, number);
    final today = date == DateUtils.dateOnly(DateTime.now());
    final book = day == null ? null : data.books[day.bookIds.firstOrNull];
    final finished = day != null && day.finishedBookIds.isNotEmpty;
    final border = today
        ? Border.all(color: Palette.aubergine, width: 2)
        : null;
    return Semantics(
      button: day != null,
      label: context.l10n.shortDay(date),
      child: GestureDetector(
        onTap: day == null ? null : () => _openDay(data, day),
        child: LayoutBuilder(
          builder: (context, size) => Stack(
            fit: StackFit.expand,
            children: [
              if (book == null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: day == null
                        ? Palette.card.withValues(alpha: 0.6)
                        : Palette.line,
                    borderRadius: BorderRadius.circular(Space.s),
                  ),
                )
              else
                BookCover.of(book, width: size.maxWidth),
              if (finished)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Palette.sage,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 12,
                      color: Palette.card,
                    ),
                  ),
                ),
              Container(
                alignment: Alignment.topLeft,
                decoration: BoxDecoration(
                  border: border,
                  borderRadius: BorderRadius.circular(Space.s),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  decoration: BoxDecoration(
                    color: book == null ? null : Palette.paper,
                    borderRadius: const BorderRadius.only(
                      bottomRight: Radius.circular(Space.s),
                    ),
                  ),
                  child: Text(
                    '$number',
                    style: text.labelMedium?.copyWith(fontFeatures: tabular),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDay(CalendarMonth data, CalendarDay day) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (context) {
        final text = Theme.of(context).textTheme;
        final l10n = context.l10n;
        return DraggableScrollableSheet(
          expand: false,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.l),
            children: [
              Text(
                capitalized(l10n.longDay(day.date)),
                style: text.headlineSmall,
              ),
              const SizedBox(height: Space.m),
              Row(
                spacing: Space.s,
                children: [
                  for (final (value, label) in [
                    (formatNumber(l10n, day.pages), l10n.statPages(day.pages)),
                    (formatDuration(l10n, day.time), l10n.onTimerLabel),
                  ])
                    Expanded(
                      child: DogEar(
                        child: Container(
                          color: Palette.card,
                          padding: const EdgeInsets.all(Space.m),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                value,
                                style: text.headlineSmall?.copyWith(
                                  fontFeatures: tabular,
                                ),
                              ),
                              Text(label, style: text.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.m),
              for (final id in {...day.bookIds, ...day.finishedBookIds})
                if (data.books[id] case final book?) ...[
                  BookRow(book),
                  const SizedBox(height: Space.s),
                ],
            ],
          ),
        );
      },
    );
  }
}

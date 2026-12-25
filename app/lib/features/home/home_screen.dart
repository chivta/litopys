import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../widgets/add_sheet.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/dog_ear.dart';
import '../../widgets/format.dart';
import '../../widgets/goal_dialogs.dart';
import '../../widgets/section.dart';
import '../../widgets/states.dart';
import '../timer/start_timer.dart';

const _readingCoverWidth = 88.0;
const _shelfCoverWidth = 96.0;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.appName, style: text.headlineSmall),
            Text(
              capitalized(context.l10n.longDay(DateTime.now())),
              style: text.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.l10n.settings,
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(homeProvider.future),
        child: AsyncView(
          value: ref.watch(homeProvider),
          onRetry: () => ref.invalidate(homeProvider),
          builder: (home) => _HomeBody(home),
        ),
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody(this.home);

  final Home home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final empty =
        home.reading.isEmpty &&
        home.paused.isEmpty &&
        home.givenUp.isEmpty &&
        home.upNext.isEmpty;
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.xl),
      children: [
        _TodayCard(home),
        const SizedBox(height: Space.m),
        _WeekStrip(home.week),
        if (empty)
          EmptyState(
            title: l10n.shelfEmptyTitle,
            message: l10n.shelfEmptyMessage,
            action: FilledButton.icon(
              onPressed: () => showAddSheet(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.addABook),
            ),
          ),
        if (home.reading.isNotEmpty) SectionTitle(l10n.readingNow),
        for (final book in home.reading) ...[
          _ReadingCard(book),
          const SizedBox(height: Space.s),
        ],
        if (home.paused.isNotEmpty) ...[
          SectionTitle(l10n.statusPaused),
          _Shelf(home.paused),
        ],
        if (home.givenUp.isNotEmpty) ...[
          SectionTitle(l10n.statusGivenUp),
          _Shelf(home.givenUp),
        ],
        if (home.upNext.isNotEmpty) ...[
          SectionTitle(l10n.upNext),
          _Shelf(home.upNext),
        ],
        SectionTitle(l10n.thisYear),
        _YearCard(home),
      ],
    );
  }
}

class _TodayCard extends ConsumerWidget {
  const _TodayCard(this.home);

  final Home home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final goal = home.dailyGoal;
    final byMinute = goal?.condition == GoalCondition.minute;
    final value = byMinute ? home.todayTime.inMinutes : home.todayPages;
    final l10n = context.l10n;
    final goalText = switch (goal) {
      null when byMinute => l10n.minutesReadUnit(value),
      null => l10n.pagesReadUnit(value),
      _ when byMinute => l10n.ofMinutesGoal(goal.target),
      _ => l10n.ofPagesGoal(goal.target),
    };
    final light = text.bodyMedium!.copyWith(
      color: Palette.paper,
      fontFeatures: tabular,
    );
    return DogEar(
      fold: Space.xl,
      child: Material(
        color: Palette.aubergine,
        child: InkWell(
          onTap: () => editDailyGoal(context, ref, goal),
          child: Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(l10n.today, style: light)),
                    const Icon(
                      Icons.local_fire_department,
                      size: 20,
                      color: Palette.apricot,
                    ),
                    const SizedBox(width: Space.xs),
                    Text(l10n.streak(home.streakDays), style: light),
                    const SizedBox(width: Space.m),
                  ],
                ),
                const SizedBox(height: Space.s),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatNumber(l10n, value),
                      style: text.displayLarge!.copyWith(
                        color: Palette.paper,
                        fontFeatures: tabular,
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(child: Text(goalText, style: light)),
                  ],
                ),
                const SizedBox(height: Space.s),
                if (goal != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: LinearProgressIndicator(
                      value: (value / goal.target).clamp(0, 1),
                      minHeight: Space.s,
                      backgroundColor: Palette.paper.withValues(alpha: 0.2),
                    ),
                  ),
                const SizedBox(height: Space.s),
                Text(
                  goal == null
                      ? l10n.tapDailyGoal
                      : byMinute
                      ? l10n.pagesReadCount(home.todayPages)
                      : l10n.onTimer(formatDuration(l10n, home.todayTime)),
                  style: light,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip(this.week);

  final List<WeekDay> week;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final today = DateUtils.dateOnly(DateTime.now());
    final l10n = context.l10n;
    return Row(
      children: [
        for (final day in week)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Semantics(
                label: day.read
                    ? l10n.weekdayRead(l10n.weekday(day.date))
                    : l10n.weekdayNotRead(l10n.weekday(day.date)),
                child: Column(
                  children: [
                    DogEar(
                      fold: Space.m - Space.xs,
                      corner: Space.s,
                      folded: day.read,
                      flap: Palette.aubergine,
                      child: Container(
                        height: touchTarget,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: day.read ? Palette.apricot : Palette.card,
                          border: day.date == today
                              ? Border.all(color: Palette.aubergine, width: 2)
                              : null,
                          borderRadius: BorderRadius.circular(Space.s),
                        ),
                        child: Text(
                          '${day.date.day}',
                          style: text.titleSmall?.copyWith(
                            fontFeatures: tabular,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(l10n.weekday(day.date), style: text.labelSmall),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReadingCard extends ConsumerWidget {
  const _ReadingCard(this.book);

  final ReadingBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: () => context.push('/book/${book.id}'),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCover.of(book, width: _readingCoverWidth),
                  const SizedBox(width: Space.m),
                  Expanded(child: _summary(context.l10n, text)),
                ],
              ),
              const SizedBox(height: Space.m),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => startTimer(context, ref, book),
                      icon: const Icon(Icons.timer_outlined),
                      label: Text(context.l10n.startTimer),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/note', extra: book.id),
                      icon: const Icon(Icons.format_quote),
                      label: Text(context.l10n.addNote),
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

  Widget _summary(AppLocalizations l10n, TextTheme text) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        book.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: text.titleMedium,
      ),
      Text(
        authorsText(l10n, book.authors),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: text.bodySmall,
      ),
      const SizedBox(height: Space.m),
      LinearProgressIndicator(
        value: book.progress,
        minHeight: Space.xs + 2,
        borderRadius: BorderRadius.circular(radius),
      ),
      const SizedBox(height: Space.xs),
      Row(
        children: [
          Expanded(
            child: Text(
              positionText(l10n, book, book.currentPage),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(fontFeatures: tabular),
            ),
          ),
          if (book.pageType != PageType.percent)
            Text(
              percentText(book.progress),
              style: text.labelMedium?.copyWith(fontFeatures: tabular),
            ),
        ],
      ),
      const SizedBox(height: Space.s),
      Text(
        [
          l10n.readingDay(book.readingDay),
          if (book.remaining case final left?)
            l10n.aboutLeftShort(formatDuration(l10n, left)),
        ].join(' · '),
        style: text.labelMedium?.copyWith(
          color: Palette.aubergine,
          fontFeatures: tabular,
        ),
      ),
    ],
  );
}

class _Shelf extends StatelessWidget {
  const _Shelf(this.books);

  final List<Book> books;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final book in books)
          Padding(
            padding: const EdgeInsets.only(right: Space.m),
            child: InkWell(
              onTap: () => context.push('/book/${book.id}'),
              child: SizedBox(
                width: _shelfCoverWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookCover.of(book, width: _shelfCoverWidth),
                    const SizedBox(height: Space.xs),
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _YearCard extends ConsumerWidget {
  const _YearCard(this.home);

  final Home home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final target = home.yearTarget;
    final l10n = context.l10n;
    return Card(
      child: InkWell(
        onTap: () => editYearlyGoal(context, ref, home.year, target),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${home.yearDone}',
                    style: text.displaySmall?.copyWith(fontFeatures: tabular),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(
                      target == null
                          ? l10n.finishedIn(home.yearDone, home.year)
                          : l10n.ofBooksInYear(target, home.year),
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              if (target == null)
                Text(l10n.tapYearlyGoal, style: text.bodySmall)
              else
                LinearProgressIndicator(
                  value: (home.yearDone / target).clamp(0, 1),
                  minHeight: Space.s,
                  color: Palette.sage,
                  borderRadius: BorderRadius.circular(radius),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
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
final _headerDate = DateFormat('EEEE, d MMMM');
final _weekday = DateFormat('E');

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
            Text('Litopys', style: text.headlineSmall),
            Text(_headerDate.format(DateTime.now()), style: text.bodySmall),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.xl),
      children: [
        _TodayCard(home),
        const SizedBox(height: Space.m),
        _WeekStrip(home.week),
        if (empty)
          EmptyState(
            title: 'Your shelf is empty',
            message: 'Add the book you are reading and it shows up here.',
            action: FilledButton.icon(
              onPressed: () => showAddSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('Add a book'),
            ),
          ),
        if (home.reading.isNotEmpty) const SectionTitle('Reading now'),
        for (final book in home.reading) ...[
          _ReadingCard(book),
          const SizedBox(height: Space.s),
        ],
        if (home.paused.isNotEmpty) ...[
          const SectionTitle('Paused'),
          _Shelf(home.paused),
        ],
        if (home.givenUp.isNotEmpty) ...[
          const SectionTitle('Given up'),
          _Shelf(home.givenUp),
        ],
        if (home.upNext.isNotEmpty) ...[
          const SectionTitle('Up next'),
          _Shelf(home.upNext),
        ],
        const SectionTitle('This year'),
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
    final unit = byMinute ? 'minutes' : 'pages';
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
                    Text('Today', style: light),
                    const Spacer(),
                    const Icon(
                      Icons.local_fire_department,
                      size: 20,
                      color: Palette.apricot,
                    ),
                    const SizedBox(width: Space.xs),
                    Text('${home.streakDays}-day streak', style: light),
                    const SizedBox(width: Space.m),
                  ],
                ),
                const SizedBox(height: Space.s),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      numberFormat.format(value),
                      style: text.displayLarge!.copyWith(
                        color: Palette.paper,
                        fontFeatures: tabular,
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(
                        goal == null ? '$unit read' : 'of ${goal.target} $unit',
                        style: light,
                      ),
                    ),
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
                      ? 'Tap to set a daily goal'
                      : byMinute
                      ? '${plural(home.todayPages, 'page')} read'
                      : '${formatDuration(home.todayTime)} on the timer',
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
    return Row(
      children: [
        for (final day in week)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Semantics(
                label:
                    '${_weekday.format(day.date)} '
                    '${day.read ? 'read' : 'not read'}',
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
                    Text(_weekday.format(day.date), style: text.labelSmall),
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
                  Expanded(child: _summary(text)),
                ],
              ),
              const SizedBox(height: Space.m),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => startTimer(context, ref, book),
                      icon: const Icon(Icons.timer_outlined),
                      label: const Text('Start timer'),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/note', extra: book.id),
                      icon: const Icon(Icons.format_quote),
                      label: const Text('Add note'),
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

  Widget _summary(TextTheme text) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        book.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: text.titleMedium,
      ),
      Text(
        authorsText(book.authors),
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
              positionText(book, book.currentPage),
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
          'Day ${book.readingDay}',
          if (book.remaining case final left?)
            'about ${formatDuration(left)} left',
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
                          ? 'finished in ${home.year}'
                          : 'of $target books in ${home.year}',
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              if (target == null)
                Text('Tap to set a yearly goal', style: text.bodySmall)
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

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../widgets/dog_ear.dart';
import '../../widgets/format.dart';
import '../../widgets/section.dart';
import '../../widgets/states.dart';

const _chartHeight = 180.0;
const _barWidth = 14.0;
const _axisSpace = 24.0;
const _countWidth = 40.0;
const _starLabelWidth = 72.0;
const _totalHeight = 40.0;
const _highlightHeight = 72.0;

enum _Measure {
  books,
  pages,
  hours;

  String label(AppLocalizations l10n) => switch (this) {
    books => l10n.measureBooks,
    pages => l10n.measurePages,
    hours => l10n.measureHours,
  };

  double of(MonthStats month) => switch (this) {
    books => month.finished.toDouble(),
    pages => month.pages.toDouble(),
    hours => month.time.inMinutes / Duration.minutesPerHour,
  };
}

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _year = DateTime.now().year;
  _Measure _measure = _Measure.pages;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.stats)),
    body: RefreshIndicator(
      onRefresh: () => ref.refresh(statsProvider(_year).future),
      child: AsyncView(
        value: ref.watch(statsProvider(_year)),
        onRetry: () => ref.invalidate(statsProvider(_year)),
        builder: _body,
      ),
    ),
  );

  Widget _body(Stats stats) {
    final years = {...stats.years, _year}.toList()..sort();
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.xl),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            spacing: Space.s,
            children: [
              for (final year in years)
                ChoiceChip(
                  label: Text('$year'),
                  selected: year == _year,
                  onSelected: (_) => setState(() => _year = year),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        _total(
          '${stats.finished}',
          l10n.statBooksFinished(stats.finished),
          highlight: true,
        ),
        const SizedBox(height: Space.s),
        Row(
          spacing: Space.s,
          children: [
            Expanded(
              child: _total(
                formatNumber(l10n, stats.pages),
                l10n.statPages(stats.pages),
              ),
            ),
            Expanded(
              child: _total(
                formatDuration(l10n, stats.time),
                l10n.onTimerLabel,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        Row(
          spacing: Space.s,
          children: [
            Expanded(
              child: _total(switch (stats.averageStar) {
                null => '–',
                final star => NumberFormat.decimalPatternDigits(
                  locale: l10n.localeName,
                  decimalDigits: 1,
                ).format(star),
              }, l10n.averageRating),
            ),
            Expanded(
              child: _total(
                l10n.dayCount(stats.longestStreak),
                l10n.longestStreak,
              ),
            ),
          ],
        ),
        SectionTitle(l10n.monthByMonth),
        _chartCard(stats.months),
        ..._ranking(l10n.topTags, stats.topTags),
        ..._ranking(l10n.topAuthors, stats.topAuthors),
        ..._ranking(l10n.ratings, [
          for (final (:star, :count) in stats.stars)
            (label: l10n.rating(star), count: count),
        ], labelSuffix: ' ★'),
        ..._ranking(l10n.formats, [
          for (final (:type, :count) in stats.bookTypes)
            (label: bookTypeLabel(l10n, type), count: count),
        ]),
      ],
    );
  }

  Widget _total(String value, String label, {bool highlight = false}) {
    final text = Theme.of(context).textTheme;
    final color = highlight ? Palette.paper : Palette.ink;
    return DogEar(
      child: Container(
        width: double.infinity,
        color: highlight ? Palette.aubergine : Palette.card,
        padding: const EdgeInsets.all(Space.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: highlight ? _highlightHeight : _totalHeight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: (highlight ? text.displayLarge : text.headlineMedium)
                      ?.copyWith(color: color, fontFeatures: tabular),
                ),
              ),
            ),
            Text(label, style: text.bodySmall?.copyWith(color: color)),
          ],
        ),
      ),
    );
  }

  Widget _chartCard(List<MonthStats> months) {
    final text = Theme.of(context).textTheme;
    const hidden = AxisTitles();
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(
          children: [
            SegmentedButton<_Measure>(
              showSelectedIcon: false,
              segments: [
                for (final m in _Measure.values)
                  ButtonSegment(value: m, label: Text(m.label(l10n))),
              ],
              selected: {_measure},
              onSelectionChanged: (s) => setState(() => _measure = s.first),
            ),
            const SizedBox(height: Space.l),
            SizedBox(
              height: _chartHeight,
              child: BarChart(
                BarChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => Palette.ink,
                      getTooltipItem: (_, _, rod, _) => BarTooltipItem(
                        formatNumber(l10n, rod.toY),
                        text.labelMedium!.copyWith(color: Palette.paper),
                      ),
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: hidden,
                    rightTitles: hidden,
                    topTitles: hidden,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: _axisSpace,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            l10n.monthLetter(DateTime(_year, value.toInt())),
                            style: text.labelSmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (final month in months)
                      BarChartGroupData(
                        x: month.month,
                        barRods: [
                          BarChartRodData(
                            toY: _measure.of(month),
                            width: _barWidth,
                            color: Palette.aubergine,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(Space.xs),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _ranking(
    String title,
    List<Count> counts, {
    String labelSuffix = '',
  }) {
    if (counts.isEmpty) return const [];
    final text = Theme.of(context).textTheme;
    final most = counts.map((c) => c.count).reduce((a, b) => a > b ? a : b);
    return [
      SectionTitle(title),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            spacing: Space.s,
            children: [
              for (final entry in counts)
                Row(
                  children: [
                    SizedBox(
                      width: labelSuffix.isEmpty
                          ? MediaQuery.sizeOf(context).width * 0.36
                          : _starLabelWidth,
                      child: Text(
                        '${entry.label}$labelSuffix',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: most == 0 ? 0 : entry.count / most,
                        minHeight: Space.s,
                        backgroundColor: Colors.transparent,
                        borderRadius: BorderRadius.circular(radius),
                      ),
                    ),
                    SizedBox(
                      width: _countWidth,
                      child: Text(
                        '${entry.count}',
                        textAlign: TextAlign.end,
                        style: text.labelLarge?.copyWith(fontFeatures: tabular),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    ];
  }
}

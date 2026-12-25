import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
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
final _monthLetter = DateFormat('MMMMM');

enum _Measure {
  books('Books'),
  pages('Pages'),
  hours('Hours');

  const _Measure(this.label);

  final String label;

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
    appBar: AppBar(title: const Text('Stats')),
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
          stats.finished == 1 ? 'book finished' : 'books finished',
          highlight: true,
        ),
        const SizedBox(height: Space.s),
        Row(
          spacing: Space.s,
          children: [
            Expanded(child: _total(numberFormat.format(stats.pages), 'pages')),
            Expanded(child: _total(formatDuration(stats.time), 'on the timer')),
          ],
        ),
        const SizedBox(height: Space.s),
        Row(
          spacing: Space.s,
          children: [
            Expanded(
              child: _total(
                stats.averageStar?.toStringAsFixed(1) ?? '–',
                'average rating',
              ),
            ),
            Expanded(
              child: _total(
                plural(stats.longestStreak, 'day'),
                'longest streak',
              ),
            ),
          ],
        ),
        const SectionTitle('Month by month'),
        _chartCard(stats.months),
        ..._ranking('Top tags', stats.topTags),
        ..._ranking('Top authors', stats.topAuthors),
        ..._ranking('Ratings', stats.stars, labelSuffix: ' ★'),
        ..._ranking('Formats', stats.bookTypes),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(
          children: [
            SegmentedButton<_Measure>(
              segments: [
                for (final m in _Measure.values)
                  ButtonSegment(value: m, label: Text(m.label)),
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
                        numberFormat.format(rod.toY),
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
                            _monthLetter.format(DateTime(_year, value.toInt())),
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

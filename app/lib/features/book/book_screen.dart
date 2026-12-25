import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../theme/theme.dart';
import '../../widgets/actions.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_row.dart';
import '../../widgets/format.dart';
import '../../widgets/note_card.dart';
import '../../widgets/section.dart';
import '../../widgets/stars.dart';
import '../../widgets/states.dart';
import '../timer/start_timer.dart';
import 'collections_sheet.dart';

const _coverWidth = 144.0;
const _logPreview = 5;
const _starSize = 32.0;
final _firstDate = DateTime(1950);

class BookScreen extends ConsumerWidget {
  const BookScreen(this.id, {super.key});

  final int id;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    BookDetail book,
  ) async {
    final sure = await confirm(
      context,
      title: 'Delete this book?',
      message: 'Its reading history and notes go with it.',
      action: 'Delete',
    );
    if (!sure || !context.mounted) return;
    final router = GoRouter.of(context);
    // Leave first: reloading a deleted book would flash an error.
    router.pop();
    await runAction(
      router.routerDelegate.navigatorKey.currentContext!,
      ref,
      (api) => api.deleteBook(book.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(bookProvider(id));
    final book = value.value;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (book != null) ...[
            IconButton(
              tooltip: 'Edit',
              onPressed: () => context.push('/book/$id/edit'),
              icon: const Icon(Icons.edit_outlined),
            ),
            PopupMenuButton<VoidCallback>(
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => CollectionsSheet(id),
                  ),
                  child: const Text('Collections'),
                ),
                PopupMenuItem(
                  value: () => _delete(context, ref, book),
                  child: const Text('Delete book'),
                ),
              ],
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(bookProvider(id).future),
        child: AsyncView(
          value: value,
          onRetry: () => ref.invalidate(bookProvider(id)),
          builder: (book) => _BookBody(book),
        ),
      ),
    );
  }
}

class _BookBody extends ConsumerStatefulWidget {
  const _BookBody(this.book);

  final BookDetail book;

  @override
  ConsumerState<_BookBody> createState() => _BookBodyState();
}

class _BookBodyState extends ConsumerState<_BookBody> {
  bool _fullLog = false;

  BookDetail get book => widget.book;

  Future<void> _updateRead(int readId, Json fields) =>
      runAction(context, ref, (api) => api.updateRead(readId, fields));

  Future<void> _startRead() =>
      runAction(context, ref, (api) => api.startRead(book.id));

  Future<void> _updateProgress(Read read) async {
    final entered = await promptText(
      context,
      title: 'Where are you now?',
      label: book.pageType == PageType.percent
          ? 'Percent'
          : '${book.pageType.label} of ${book.totalPage}',
      initial: '${book.currentPage}',
      keyboard: TextInputType.number,
    );
    final page = int.tryParse(entered ?? '');
    if (page == null || !mounted) return;
    await runAction(context, ref, (api) => api.logProgress(read.id, page));
  }

  Future<void> _editComment(Read read) async {
    final comment = await promptText(
      context,
      title: 'Your thoughts on it',
      initial: read.comment,
      maxLines: 6,
    );
    if (comment != null) await _updateRead(read.id, {'comment': comment});
  }

  Future<void> _editDate(int readId, String field, DateTime current) async {
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: _firstDate,
      lastDate: DateTime.now(),
    );
    if (date == null) return;
    await _updateRead(readId, {field: date.millisecondsSinceEpoch});
  }

  Future<void> _deleteRead(Read read) async {
    final sure = await confirm(
      context,
      title: 'Delete this read?',
      message: 'Its progress and timer sessions go with it.',
      action: 'Delete',
    );
    if (!sure || !mounted) return;
    await runAction(context, ref, (api) => api.deleteRead(read.id));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final latest = book.reads.firstOrNull;
    final muted = text.bodyMedium?.copyWith(color: Palette.muted);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.xl),
      children: [
        Center(child: BookCover.of(book, width: _coverWidth)),
        const SizedBox(height: Space.m),
        Text(
          book.title,
          textAlign: TextAlign.center,
          style: text.headlineSmall,
        ),
        const SizedBox(height: Space.xs),
        Text(
          authorsText(book.authors),
          textAlign: TextAlign.center,
          style: muted,
        ),
        if (book.translators.isNotEmpty)
          Text(
            'Translated by ${book.translators.join(', ')}',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        const SizedBox(height: Space.m),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            Chip(label: Text(book.bookType.label)),
            if (book.pageType != PageType.percent && book.totalPage > 0)
              Chip(
                label: Text(
                  '${book.totalPage} ${book.pageType.plural.toLowerCase()}',
                ),
              ),
            if (book.series case final series?)
              ActionChip(
                label: Text(
                  series.number == null
                      ? series.name
                      : '${series.name} #${series.number}',
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: () =>
                    _openList(series.name, {'seriesId': '${series.id}'}),
              ),
            for (final tag in book.tags)
              ActionChip(
                label: Text('#$tag', overflow: TextOverflow.ellipsis),
                onPressed: () => _openList('#$tag', {'tag': tag}),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        _progressCard(latest),
        if (latest != null && latest.status.isFinished) ...[
          const SectionTitle('Your rating'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.s),
              child: Column(
                children: [
                  Stars(
                    value: latest.star ?? 0,
                    size: _starSize,
                    onChanged: (star) => _updateRead(latest.id, {'star': star}),
                  ),
                  if (latest.comment.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(Space.s),
                      child: Text(latest.comment),
                    ),
                  TextButton(
                    onPressed: () => _editComment(latest),
                    child: Text(
                      latest.comment.isEmpty ? 'Add a comment' : 'Edit comment',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        SectionTitle(
          'Notes',
          trailing: TextButton.icon(
            onPressed: () => context.push('/note', extra: book.id),
            icon: const Icon(Icons.add),
            label: const Text('Add note'),
          ),
        ),
        if (book.notes.isEmpty)
          Text('Quotes and thoughts from this book go here.', style: muted),
        for (final note in book.notes) ...[
          NoteCard(note, showBook: false),
          const SizedBox(height: Space.s),
        ],
        if (latest != null) ..._log(latest),
        if (book.reads.isNotEmpty) ...[
          const SectionTitle('Reads'),
          Card(
            child: Column(
              children: [for (final read in book.reads) _readTile(read)],
            ),
          ),
        ],
        if (book.description case final description?
            when description.isNotEmpty) ...[
          const SectionTitle('About'),
          Text(description),
        ],
        ..._details(),
      ],
    );
  }

  void _openList(String title, Map<String, String> filter) => context.push(
    Uri(
      path: '/books',
      queryParameters: {'title': title, ...filter},
    ).toString(),
  );

  Widget _progressCard(Read? latest) {
    final text = Theme.of(context).textTheme;
    final open = latest != null && !latest.status.isFinished;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  percentText(book.progress),
                  style: text.displaySmall?.copyWith(fontFeatures: tabular),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: latest == null
                        ? Text(book.status.label, style: text.titleSmall)
                        : _statusMenu(latest),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            LinearProgressIndicator(
              value: book.progress,
              minHeight: Space.s,
              color: statusColor(book.status),
              borderRadius: BorderRadius.circular(radius),
            ),
            const SizedBox(height: Space.s),
            Text(
              [
                positionText(book, book.currentPage),
                if (latest != null && latest.total > Duration.zero)
                  '${formatDuration(latest.total)} read',
                if (book.pagesPerMinute case final speed?)
                  '${speed.toStringAsFixed(1)} pages/min',
              ].join(' · '),
              style: text.bodySmall?.copyWith(fontFeatures: tabular),
            ),
            if (book.remaining case final remaining? when open)
              Text(
                'About ${formatDuration(remaining)} left',
                style: text.bodySmall,
              ),
            const SizedBox(height: Space.m),
            if (open)
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _updateProgress(latest),
                      child: const Text('Update progress'),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => startTimer(context, ref, book),
                      icon: const Icon(Icons.timer_outlined),
                      label: const Text('Timer'),
                    ),
                  ),
                ],
              )
            else
              FilledButton.icon(
                onPressed: _startRead,
                icon: const Icon(Icons.menu_book),
                label: Text(latest == null ? 'Start reading' : 'Read again'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statusMenu(Read read) => PopupMenuButton<ReadStatus>(
    tooltip: 'Change status',
    initialValue: read.status,
    onSelected: (status) => _updateRead(read.id, {'status': status.wire}),
    itemBuilder: (_) => [
      for (final status in ReadStatus.values)
        if (status != ReadStatus.notStarted)
          PopupMenuItem(value: status, child: Text(status.label)),
    ],
    child: Chip(
      avatar: CircleAvatar(backgroundColor: statusColor(read.status)),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(read.status.label),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    ),
  );

  List<Widget> _log(Read read) {
    final entries = [
      for (final log in read.pageLogs)
        (
          at: log.createdAt,
          icon: Icons.bookmark_outline,
          label: positionText(book, log.page),
        ),
      for (final session in read.sessions)
        (
          at: session.startedAt,
          icon: Icons.timer_outlined,
          label: '${formatDuration(session.elapsed)} on the timer',
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    if (entries.isEmpty) return const [];
    return [
      const SectionTitle('Reading log'),
      Card(
        child: Column(
          children: [
            for (final entry in _fullLog ? entries : entries.take(_logPreview))
              ListTile(
                leading: Icon(entry.icon),
                title: Text(entry.label),
                trailing: Text(shortDayFormat.format(entry.at)),
              ),
            if (entries.length > _logPreview)
              TextButton(
                onPressed: () => setState(() => _fullLog = !_fullLog),
                child: Text(
                  _fullLog ? 'Show less' : 'Show all ${entries.length}',
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _readTile(Read read) => ListTile(
    title: Text('Read ${read.nth} · ${read.status.label}'),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${dayFormat.format(read.start)} – '
          '${read.end == null ? 'now' : dayFormat.format(read.end!)}',
        ),
        if (read.star case final star?) Stars(value: star),
      ],
    ),
    trailing: PopupMenuButton<VoidCallback>(
      tooltip: 'Read options',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => _editDate(read.id, 'start', read.start),
          child: const Text('Change start date'),
        ),
        if (read.end case final end?)
          PopupMenuItem(
            value: () => _editDate(read.id, 'end', end),
            child: const Text('Change end date'),
          ),
        PopupMenuItem(
          value: () => _deleteRead(read),
          child: const Text('Delete read'),
        ),
      ],
    ),
  );

  List<Widget> _details() {
    final rows = [
      for (final (label, value) in [
        ('Publisher', book.publisher),
        ('Published', book.publicationDate),
        ('Language', book.language),
        ('ISBN', book.isbn),
        ('Link', book.link),
        ('Copy', book.owned ? 'On your shelf' : null),
        ('Wishlist', book.wishlist ? 'Yes' : null),
      ])
        if (value != null && value.isNotEmpty) (label, value),
    ];
    if (rows.isEmpty) return const [];
    final text = Theme.of(context).textTheme;
    return [
      const SectionTitle('Details'),
      for (final (label, value) in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 96, child: Text(label, style: text.bodySmall)),
              Expanded(child: SelectableText(value)),
            ],
          ),
        ),
    ];
  }
}

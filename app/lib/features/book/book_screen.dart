import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../l10n/l10n.dart';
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
      title: context.l10n.deleteBookTitle,
      message: context.l10n.deleteBookMessage,
      action: context.l10n.delete,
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
              tooltip: context.l10n.edit,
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
                  child: Text(context.l10n.collections),
                ),
                PopupMenuItem(
                  value: () => _delete(context, ref, book),
                  child: Text(context.l10n.deleteBook),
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
      title: context.l10n.whereNow,
      label: switch (book.pageType) {
        PageType.page => context.l10n.pageOfTotal(book.totalPage),
        PageType.percent => context.l10n.pageTypePercent,
        PageType.chapter => context.l10n.chapterOfTotal(book.totalPage),
      },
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
      title: context.l10n.yourThoughts,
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
      title: context.l10n.deleteReadTitle,
      message: context.l10n.deleteReadMessage,
      action: context.l10n.delete,
    );
    if (!sure || !mounted) return;
    await runAction(context, ref, (api) => api.deleteRead(read.id));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final latest = book.reads.firstOrNull;
    final muted = text.bodyMedium?.copyWith(color: Palette.muted);
    final l10n = context.l10n;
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
          authorsText(l10n, book.authors),
          textAlign: TextAlign.center,
          style: muted,
        ),
        if (book.translators.isNotEmpty)
          Text(
            l10n.translatedBy(book.translators.join(', ')),
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        const SizedBox(height: Space.m),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            Chip(label: Text(bookTypeLabel(l10n, book.bookType))),
            if (book.pageType != PageType.percent && book.totalPage > 0)
              Chip(
                label: Text(
                  book.pageType == PageType.page
                      ? l10n.pageCount(book.totalPage)
                      : l10n.chapterCount(book.totalPage),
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
          SectionTitle(l10n.yourRating),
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
                      latest.comment.isEmpty
                          ? l10n.addComment
                          : l10n.editComment,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        SectionTitle(
          l10n.notes,
          trailing: TextButton.icon(
            onPressed: () => context.push('/note', extra: book.id),
            icon: const Icon(Icons.add),
            label: Text(l10n.addNote),
          ),
        ),
        if (book.notes.isEmpty) Text(l10n.bookNotesEmpty, style: muted),
        for (final note in book.notes) ...[
          NoteCard(note, showBook: false),
          const SizedBox(height: Space.s),
        ],
        if (latest != null) ..._log(latest),
        if (book.reads.isNotEmpty) ...[
          SectionTitle(l10n.reads),
          Card(
            child: Column(
              children: [for (final read in book.reads) _readTile(read)],
            ),
          ),
        ],
        if (book.description case final description?
            when description.isNotEmpty) ...[
          SectionTitle(l10n.about),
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
    final l10n = context.l10n;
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
                        ? Text(
                            statusLabel(l10n, book.status),
                            style: text.titleSmall,
                          )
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
                positionText(l10n, book, book.currentPage),
                if (latest != null && latest.total > Duration.zero)
                  l10n.timeRead(formatDuration(l10n, latest.total)),
                if (book.pagesPerMinute case final speed?)
                  l10n.pagesPerMinute(speed),
              ].join(' · '),
              style: text.bodySmall?.copyWith(fontFeatures: tabular),
            ),
            if (book.remaining case final remaining? when open)
              Text(
                l10n.aboutLeft(formatDuration(l10n, remaining)),
                style: text.bodySmall,
              ),
            const SizedBox(height: Space.m),
            if (open)
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _updateProgress(latest),
                      child: Text(l10n.updateProgress),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => startTimer(context, ref, book),
                      icon: const Icon(Icons.timer_outlined),
                      label: Text(l10n.timer),
                    ),
                  ),
                ],
              )
            else
              FilledButton.icon(
                onPressed: _startRead,
                icon: const Icon(Icons.menu_book),
                label: Text(
                  latest == null ? l10n.startReading : l10n.readAgain,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statusMenu(Read read) => PopupMenuButton<ReadStatus>(
    tooltip: context.l10n.changeStatus,
    initialValue: read.status,
    onSelected: (status) => _updateRead(read.id, {'status': status.wire}),
    itemBuilder: (_) => [
      for (final status in ReadStatus.values)
        if (status != ReadStatus.notStarted)
          PopupMenuItem(
            value: status,
            child: Text(statusLabel(context.l10n, status)),
          ),
    ],
    child: Chip(
      avatar: CircleAvatar(backgroundColor: statusColor(read.status)),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(statusLabel(context.l10n, read.status)),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
    ),
  );

  List<Widget> _log(Read read) {
    final l10n = context.l10n;
    final entries = [
      for (final log in read.pageLogs)
        (
          at: log.createdAt,
          icon: Icons.bookmark_outline,
          label: positionText(l10n, book, log.page),
        ),
      for (final session in read.sessions)
        (
          at: session.startedAt,
          icon: Icons.timer_outlined,
          label: l10n.onTimer(formatDuration(l10n, session.elapsed)),
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    if (entries.isEmpty) return const [];
    return [
      SectionTitle(l10n.readingLog),
      Card(
        child: Column(
          children: [
            for (final entry in _fullLog ? entries : entries.take(_logPreview))
              ListTile(
                leading: Icon(entry.icon),
                title: Text(entry.label),
                trailing: Text(l10n.shortDay(entry.at)),
              ),
            if (entries.length > _logPreview)
              TextButton(
                onPressed: () => setState(() => _fullLog = !_fullLog),
                child: Text(
                  _fullLog ? l10n.showLess : l10n.showAll(entries.length),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _readTile(Read read) => ListTile(
    title: Text(
      context.l10n.readTitle(read.nth, statusLabel(context.l10n, read.status)),
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${context.l10n.day(read.start)} – '
          '${read.end == null ? context.l10n.now : context.l10n.day(read.end!)}',
        ),
        if (read.star case final star?) Stars(value: star),
      ],
    ),
    trailing: PopupMenuButton<VoidCallback>(
      tooltip: context.l10n.readOptions,
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => _editDate(read.id, 'start', read.start),
          child: Text(context.l10n.changeStartDate),
        ),
        if (read.end case final end?)
          PopupMenuItem(
            value: () => _editDate(read.id, 'end', end),
            child: Text(context.l10n.changeEndDate),
          ),
        PopupMenuItem(
          value: () => _deleteRead(read),
          child: Text(context.l10n.deleteRead),
        ),
      ],
    ),
  );

  List<Widget> _details() {
    final l10n = context.l10n;
    final rows = [
      for (final (label, value) in [
        (l10n.publisher, book.publisher),
        (l10n.published, book.publicationDate),
        (l10n.bookLanguage, book.language),
        (l10n.isbn, book.isbn),
        (l10n.link, book.link),
        (l10n.copy, book.owned ? l10n.onShelf : null),
        (l10n.wishlist, book.wishlist ? l10n.yes : null),
      ])
        if (value != null && value.isNotEmpty) (label, value),
    ];
    if (rows.isEmpty) return const [];
    final text = Theme.of(context).textTheme;
    return [
      SectionTitle(l10n.details),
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

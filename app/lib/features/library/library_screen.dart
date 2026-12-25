import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../api/models.dart';
import '../../api/providers.dart';
import '../../theme/theme.dart';
import '../../widgets/actions.dart';
import '../../widgets/add_sheet.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/format.dart';
import '../../widgets/states.dart';
import 'book_results.dart';

const _collectionCoverWidth = 40.0;
const _tabCount = 4;
const _collectionsTab = 1;

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: _tabCount, vsync: this)
    ..addListener(() => setState(() {}));
  final _search = TextEditingController();
  ReadStatus? _status;
  bool _wishlist = false;
  BookSort _sort = BookSort.updated;
  bool _grid = true;

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _newCollection() async {
    final name = await promptText(
      context,
      title: 'New collection',
      label: 'Name',
    );
    if (name == null || name.isEmpty || !mounted) return;
    await runAction(context, ref, (api) => api.addCollection(name));
  }

  @override
  Widget build(BuildContext context) {
    final onCollections = _tabs.index == _collectionsTab;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          PopupMenuButton<BookSort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (sort) => setState(() => _sort = sort),
            itemBuilder: (_) => [
              for (final sort in BookSort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
          ),
          IconButton(
            tooltip: _grid ? 'Show as list' : 'Show as grid',
            onPressed: () => setState(() => _grid = !_grid),
            icon: Icon(
              _grid ? Icons.view_agenda_outlined : Icons.grid_view_outlined,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          labelPadding: const EdgeInsets.symmetric(horizontal: Space.xs),
          tabs: const [
            Tab(text: 'Books'),
            Tab(text: 'Collections'),
            Tab(text: 'Tags'),
            Tab(text: 'Series'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: onCollections ? _newCollection : () => showAddSheet(context),
        icon: const Icon(Icons.add),
        label: Text(onCollections ? 'New collection' : 'Add book'),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [_books(), _collections(), _tags(), _series()],
      ),
    );
  }

  Widget _books() {
    final query = (
      status: _status,
      q: _search.text.trim(),
      tag: null,
      collectionId: null,
      seriesId: null,
      wishlist: _wishlist ? true : null,
      sort: _sort,
    );
    final filtered = _status != null || _wishlist || query.q.isNotEmpty;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, 0),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search your books',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          child: Row(
            spacing: Space.s,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _status == null && !_wishlist,
                onSelected: (_) => setState(() {
                  _status = null;
                  _wishlist = false;
                }),
              ),
              for (final status in [
                ReadStatus.reading,
                ReadStatus.notStarted,
                ReadStatus.pause,
                ReadStatus.done,
                ReadStatus.giveUp,
              ])
                ChoiceChip(
                  label: Text(status.label),
                  selected: _status == status,
                  onSelected: (_) => setState(() {
                    _status = status;
                    _wishlist = false;
                  }),
                ),
              ChoiceChip(
                label: const Text('Wishlist'),
                selected: _wishlist,
                onSelected: (_) => setState(() {
                  _status = null;
                  _wishlist = true;
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: BookResults(
            query: query,
            grid: _grid,
            empty: filtered
                ? const EmptyState(
                    title: 'Nothing matches',
                    message: 'Try another word or a different filter.',
                  )
                : const EmptyState(
                    title: 'No books yet',
                    message:
                        'Add one from the catalog, its barcode '
                        'or by hand.',
                  ),
          ),
        ),
      ],
    );
  }

  Widget _collections() => AsyncView(
    value: ref.watch(collectionsProvider),
    onRetry: () => ref.invalidate(collectionsProvider),
    builder: (collections) => collections.isEmpty
        ? const EmptyState(
            title: 'No collections',
            message:
                'Group books your own way: favourites, lent out, '
                'summer reading.',
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              Space.m,
              Space.m,
              Space.m,
              fabClearance,
            ),
            itemCount: collections.length,
            separatorBuilder: (_, _) => const SizedBox(height: Space.s),
            itemBuilder: (_, i) => _collection(collections[i]),
          ),
  );

  Widget _collection(BookCollection collection) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: () => context.push(
          Uri(
            path: '/books',
            queryParameters: {
              'title': collection.name,
              'collectionId': '${collection.id}',
            },
          ).toString(),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      collection.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    Text(
                      plural(collection.bookCount, 'book'),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              for (final id in collection.coverBookIds)
                Padding(
                  padding: const EdgeInsets.only(left: Space.xs),
                  child: BookCover(
                    bookId: id,
                    title: collection.name,
                    hasCover: true,
                    width: _collectionCoverWidth,
                  ),
                ),
              PopupMenuButton<Future<void> Function()>(
                tooltip: 'Collection options',
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: () => _renameCollection(collection),
                    child: const Text('Rename'),
                  ),
                  PopupMenuItem(
                    value: () => _deleteCollection(collection),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _renameCollection(BookCollection collection) async {
    final name = await promptText(
      context,
      title: 'Rename collection',
      label: 'Name',
      initial: collection.name,
    );
    if (name == null || name.isEmpty || !mounted) return;
    await runAction(
      context,
      ref,
      (api) => api.renameCollection(collection.id, name),
    );
  }

  Future<void> _deleteCollection(BookCollection collection) async {
    final sure = await confirm(
      context,
      title: 'Delete collection?',
      message: 'The books stay in your library.',
      action: 'Delete',
    );
    if (!sure || !mounted) return;
    await runAction(context, ref, (api) => api.deleteCollection(collection.id));
  }

  Widget _tags() => AsyncView(
    value: ref.watch(tagsProvider),
    onRetry: () => ref.invalidate(tagsProvider),
    builder: (tags) => tags.isEmpty
        ? const EmptyState(
            title: 'No tags',
            message: 'Tags you give a book are listed here.',
          )
        : _groups([
            for (final tag in tags)
              (
                name: '#${tag.name}',
                count: tag.bookCount,
                filter: {'tag': tag.name},
              ),
          ]),
  );

  Widget _series() => AsyncView(
    value: ref.watch(seriesProvider),
    onRetry: () => ref.invalidate(seriesProvider),
    builder: (series) => series.isEmpty
        ? const EmptyState(
            title: 'No series',
            message: 'Name a series on a book to collect its volumes.',
          )
        : _groups([
            for (final one in series)
              (
                name: one.name,
                count: one.bookCount,
                filter: {'seriesId': '${one.id}'},
              ),
          ]),
  );

  Widget _groups(
    List<({String name, int count, Map<String, String> filter})> groups,
  ) => ListView.separated(
    padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, fabClearance),
    itemCount: groups.length,
    separatorBuilder: (_, _) => const SizedBox(height: Space.s),
    itemBuilder: (context, i) {
      final group = groups[i];
      return Card(
        child: ListTile(
          title: Text(
            group.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          trailing: Text(plural(group.count, 'book')),
          onTap: () => context.push(
            Uri(
              path: '/books',
              queryParameters: {'title': group.name, ...group.filter},
            ).toString(),
          ),
        ),
      );
    },
  );
}

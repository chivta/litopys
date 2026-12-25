import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../theme/theme.dart';
import '../../widgets/format.dart';
import '../../widgets/states.dart';

const _coverWidth = 56.0;
const _coverHeight = 84.0;

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initial = ''});

  final String initial;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _text = TextEditingController(text: widget.initial);
  late String _q = widget.initial;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Search the catalog')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(Space.m),
          child: TextField(
            controller: _text,
            autofocus: widget.initial.isEmpty,
            textInputAction: TextInputAction.search,
            onSubmitted: (q) => setState(() => _q = q.trim()),
            decoration: const InputDecoration(
              hintText: 'Title, author or ISBN',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(child: _results()),
      ],
    ),
  );

  Widget _results() {
    final manual = OutlinedButton(
      onPressed: () => context.push('/add'),
      child: const Text('Type it in instead'),
    );
    if (_q.isEmpty) {
      return EmptyState(
        title: 'Find a book',
        message: 'Results come from Open Library.',
        action: manual,
      );
    }
    return AsyncView(
      value: ref.watch(searchProvider(_q)),
      onRetry: () => ref.invalidate(searchProvider(_q)),
      builder: (results) => results.isEmpty
          ? EmptyState(
              title: 'No match',
              message: 'Open Library does not know this one.',
              action: manual,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.xl),
              itemCount: results.length,
              separatorBuilder: (_, _) => const SizedBox(height: Space.s),
              itemBuilder: (_, i) => _result(results[i]),
            ),
    );
  }

  Widget _result(SearchResult result) {
    final text = Theme.of(context).textTheme;
    const blank = SizedBox(
      width: _coverWidth,
      height: _coverHeight,
      child: ColoredBox(color: Palette.line, child: Icon(Icons.book_outlined)),
    );
    return Card(
      child: InkWell(
        onTap: () => context.push('/add', extra: result),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (result.coverUrl case final url?)
                Image.network(
                  url,
                  width: _coverWidth,
                  height: _coverHeight,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => blank,
                )
              else
                blank,
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      authorsText(result.authors),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                    Text(
                      [
                        for (final part in [
                          result.publisher,
                          result.publicationDate,
                        ])
                          if (part != null && part.isNotEmpty) part,
                        if (result.totalPage case final pages?)
                          plural(pages, 'page'),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

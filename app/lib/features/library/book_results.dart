import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../api/models.dart';
import '../../api/providers.dart';
import '../../theme/theme.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_row.dart';
import '../../widgets/states.dart';

const _gridColumns = 3;
const _gridTextHeight = 56.0;

class BookResults extends ConsumerWidget {
  const BookResults({
    super.key,
    required this.query,
    required this.empty,
    this.grid = true,
  });

  final BookQuery query;
  final Widget empty;
  final bool grid;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefreshIndicator(
    onRefresh: () => ref.refresh(booksProvider(query).future),
    child: AsyncView(
      value: ref.watch(booksProvider(query)),
      onRetry: () => ref.invalidate(booksProvider(query)),
      builder: (books) => books.isEmpty
          ? empty
          : grid
          ? _Grid(books)
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                Space.m,
                Space.s,
                Space.m,
                fabClearance,
              ),
              itemCount: books.length,
              separatorBuilder: (_, _) => const SizedBox(height: Space.s),
              itemBuilder: (_, i) => BookRow(books[i]),
            ),
    ),
  );
}

class _Grid extends StatelessWidget {
  const _Grid(this.books);

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    final width =
        (MediaQuery.sizeOf(context).width - Space.m * (_gridColumns + 1)) /
        _gridColumns;
    final textHeight = MediaQuery.textScalerOf(context).scale(_gridTextHeight);
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        Space.m,
        Space.s,
        Space.m,
        fabClearance,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _gridColumns,
        crossAxisSpacing: Space.m,
        mainAxisSpacing: Space.m,
        mainAxisExtent: width / coverRatio + textHeight,
      ),
      itemCount: books.length,
      itemBuilder: (context, i) {
        final book = books[i];
        final text = Theme.of(context).textTheme;
        return InkWell(
          onTap: () => context.push('/book/${book.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover.of(book, width: width),
              const SizedBox(height: Space.s),
              if (book.status == ReadStatus.reading ||
                  book.status == ReadStatus.pause) ...[
                LinearProgressIndicator(
                  value: book.progress,
                  color: statusColor(book.status),
                  borderRadius: BorderRadius.circular(radius),
                ),
                const SizedBox(height: Space.xs),
              ],
              Expanded(
                child: Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

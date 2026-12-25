import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'book_cover.dart';
import 'format.dart';
import 'stars.dart';

const _coverWidth = 56.0;

Color statusColor(ReadStatus status) => switch (status) {
  ReadStatus.notStarted => Palette.line,
  ReadStatus.reading => Palette.apricot,
  ReadStatus.pause => Palette.slate,
  ReadStatus.done => Palette.sage,
  ReadStatus.giveUp => Palette.brick,
};

class BookRow extends StatelessWidget {
  const BookRow(this.book, {super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Card(
      child: InkWell(
        onTap: () => context.push('/book/${book.id}'),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover.of(book, width: _coverWidth),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      authorsText(l10n, book.authors),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: Space.s),
                    Row(
                      children: [
                        Container(
                          width: Space.s,
                          height: Space.s,
                          decoration: BoxDecoration(
                            color: statusColor(book.status),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                            book.status == ReadStatus.reading ||
                                    book.status == ReadStatus.pause
                                ? '${statusLabel(l10n, book.status)} · '
                                      '${percentText(book.progress)}'
                                : statusLabel(l10n, book.status),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium?.copyWith(
                              fontFeatures: tabular,
                            ),
                          ),
                        ),
                        if (book.star case final star?) Stars(value: star),
                      ],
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

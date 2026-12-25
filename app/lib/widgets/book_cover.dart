import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../api/providers.dart';
import '../theme/theme.dart';
import 'dog_ear.dart';

const coverRatio = 2 / 3;
const _titleMinWidth = 64.0;
const _coverCorner = 6.0;

const _placeholderColors = [
  Palette.aubergine,
  Color(0xFF6B3A5B),
  Color(0xFF40566B),
  Color(0xFF4F7562),
  Color(0xFF8E4536),
  Color(0xFF585C73),
];

/// The server's cover image, or a drawn one carrying the title.
class BookCover extends ConsumerWidget {
  const BookCover({
    super.key,
    required this.bookId,
    required this.title,
    required this.hasCover,
    required this.width,
  });

  BookCover.of(Book book, {super.key, required this.width})
    : bookId = book.id,
      title = book.title,
      hasCover = book.hasCover;

  final int bookId;
  final String title;
  final bool hasCover;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(apiProvider);
    final height = width / coverRatio;
    final color = _placeholderColors[bookId % _placeholderColors.length];
    final showTitle = width >= _titleMinWidth;
    final placeholder = ColoredBox(
      color: color,
      child: showTitle
          ? Padding(
              padding: EdgeInsets.fromLTRB(
                width * 0.1,
                width * 0.26,
                width * 0.08,
                width * 0.1,
              ),
              child: Text(
                title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: serif,
                  fontWeight: FontWeight.w600,
                  fontSize: (width * 0.11).clamp(10, 18),
                  height: 1.25,
                  color: Palette.paper,
                ),
              ),
            )
          : null,
    );
    return SizedBox(
      width: width,
      height: height,
      child: DogEar(
        fold: width * 0.2,
        corner: _coverCorner,
        folded: !hasCover,
        child: hasCover
            ? Image.network(
                api.coverUrl(bookId),
                headers: api.authHeaders,
                fit: BoxFit.cover,
                width: width,
                height: height,
                cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                errorBuilder: (_, _, _) => placeholder,
              )
            : placeholder,
      ),
    );
  }
}

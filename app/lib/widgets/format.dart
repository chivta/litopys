import 'package:intl/intl.dart';

import '../api/models.dart';

final dayFormat = DateFormat('d MMM yyyy');
final shortDayFormat = DateFormat('d MMM');
final monthFormat = DateFormat('MMMM yyyy');
final numberFormat = NumberFormat.decimalPattern();

String formatDuration(Duration d) {
  if (d.inMinutes < 1) return '${d.inSeconds} s';
  if (d.inHours < 1) return '${d.inMinutes} min';
  return '${d.inHours} h ${d.inMinutes % 60} min';
}

String positionText(Book book, int page) => switch (book.pageType) {
  PageType.page => 'Page $page of ${book.totalPage}',
  PageType.percent => '$page%',
  PageType.chapter => 'Chapter $page of ${book.totalPage}',
};

String percentText(double progress) => '${(progress * 100).round()}%';

String plural(int count, String word) =>
    '${numberFormat.format(count)} $word${count == 1 ? '' : 's'}';

String authorsText(List<String> authors) =>
    authors.isEmpty ? 'Unknown author' : authors.join(', ');

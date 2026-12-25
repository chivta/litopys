import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../api/api.dart';
import '../api/models.dart';
import '../l10n/l10n.dart';

String formatDuration(AppLocalizations l10n, Duration d) {
  if (d.inMinutes < 1) return l10n.seconds(d.inSeconds);
  if (d.inHours < 1) return l10n.minutes(d.inMinutes);
  return l10n.hoursMinutes(d.inHours, d.inMinutes % 60);
}

String positionText(AppLocalizations l10n, Book book, int page) =>
    switch (book.pageType) {
      PageType.page => l10n.positionPage(page, book.totalPage),
      PageType.percent => '$page%',
      PageType.chapter => l10n.positionChapter(page, book.totalPage),
    };

String percentText(double progress) => '${(progress * 100).round()}%';

String formatNumber(AppLocalizations l10n, num value) =>
    NumberFormat.decimalPattern(l10n.localeName).format(value);

/// Month and weekday names start a heading in lower case in some languages.
String capitalized(String text) =>
    '${text[0].toUpperCase()}${text.substring(1)}';

String authorsText(AppLocalizations l10n, List<String> authors) =>
    authors.isEmpty ? l10n.unknownAuthor : authors.join(', ');

String statusLabel(AppLocalizations l10n, ReadStatus status) =>
    switch (status) {
      ReadStatus.notStarted => l10n.statusNotStarted,
      ReadStatus.reading => l10n.statusReading,
      ReadStatus.pause => l10n.statusPaused,
      ReadStatus.done => l10n.statusDone,
      ReadStatus.giveUp => l10n.statusGivenUp,
    };

String bookTypeLabel(AppLocalizations l10n, BookType type) => switch (type) {
  BookType.paperBook => l10n.typePaperback,
  BookType.hardCover => l10n.typeHardcover,
  BookType.pocketBook => l10n.typePocket,
  BookType.eBook => l10n.typeEbook,
  BookType.audioBook => l10n.typeAudiobook,
};

String pageTypeLabel(AppLocalizations l10n, PageType type) => switch (type) {
  PageType.page => l10n.pageTypePage,
  PageType.percent => l10n.pageTypePercent,
  PageType.chapter => l10n.pageTypeChapter,
};

String noteTypeLabel(AppLocalizations l10n, NoteType type) => switch (type) {
  NoteType.quote => l10n.noteQuote,
  NoteType.thought => l10n.noteThought,
};

String sortLabel(AppLocalizations l10n, BookSort sort) => switch (sort) {
  BookSort.updated => l10n.sortUpdated,
  BookSort.title => l10n.sortTitle,
  BookSort.author => l10n.sortAuthor,
  BookSort.added => l10n.sortAdded,
  BookSort.star => l10n.sortRating,
};

String errorText(AppLocalizations l10n, Object error) {
  if (error case DioException(:final response?)) {
    if (response.data case {'error': final String message}) return message;
    return l10n.serverStatus('${response.statusCode}');
  }
  if (error is DioException) return l10n.serverUnreachable;
  return l10n.unknownError(error);
}

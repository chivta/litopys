typedef Json = Map<String, dynamic>;

enum ReadStatus {
  notStarted('NOT_STARTED', 'Not started'),
  reading('READING', 'Reading'),
  pause('PAUSE', 'Paused'),
  done('DONE', 'Done'),
  giveUp('GIVE_UP', 'Given up');

  const ReadStatus(this.wire, this.label);

  final String wire;
  final String label;

  bool get isFinished => this == done || this == giveUp;

  static ReadStatus parse(String wire) =>
      values.firstWhere((v) => v.wire == wire);
}

enum PageType {
  page('PAGE', 'Page', 'Pages'),
  percent('PERCENT', 'Percent', 'Percent'),
  chapter('CHAPTER', 'Chapter', 'Chapters');

  const PageType(this.wire, this.label, this.plural);

  final String wire;
  final String label;
  final String plural;

  static PageType parse(String wire) =>
      values.firstWhere((v) => v.wire == wire);
}

enum BookType {
  paperBook('Paperback'),
  hardCover('Hardcover'),
  pocketBook('Pocket book'),
  eBook('E-book'),
  audioBook('Audiobook');

  const BookType(this.label);

  final String label;

  static BookType parse(String wire) => values.byName(wire);
}

enum NoteType {
  quote('QUOTE', 'Quote'),
  thought('THOUGHT', 'Thought');

  const NoteType(this.wire, this.label);

  final String wire;
  final String label;

  static NoteType parse(String wire) =>
      values.firstWhere((v) => v.wire == wire);
}

enum GoalCondition {
  page('pages'),
  minute('minutes');

  const GoalCondition(this.unit);

  final String unit;
}

DateTime _time(num ms) => DateTime.fromMillisecondsSinceEpoch(ms.toInt());

DateTime? _timeOrNull(num? ms) => ms == null ? null : _time(ms);

Duration? _secondsOrNull(Object? seconds) =>
    seconds == null ? null : Duration(seconds: (seconds as num).toInt());

List<T> _list<T>(Object? json, T Function(Json) parse) => [
  for (final item in json as List) parse(item as Json),
];

List<String> _strings(Object? json) => (json as List).cast<String>();

List<int> _ints(Object? json) => [
  for (final item in json as List) (item as num).toInt(),
];

class Series {
  Series.fromJson(Json j)
    : id = j['id'] as int,
      name = j['name'] as String,
      number = j['number'] as num?;

  final int id;
  final String name;
  final num? number;
}

class Book {
  Book.fromJson(Json j)
    : id = j['id'] as int,
      title = j['title'] as String,
      authors = _strings(j['authors']),
      translators = _strings(j['translators']),
      publisher = j['publisher'] as String?,
      isbn = j['isbn'] as String?,
      publicationDate = j['publicationDate']?.toString(),
      language = j['language'] as String?,
      description = j['description'] as String?,
      link = j['link'] as String?,
      hasCover = j['hasCover'] as bool,
      bookType = BookType.parse(j['bookType'] as String),
      pageType = PageType.parse(j['pageType'] as String),
      totalPage = (j['totalPage'] as num?)?.toInt() ?? 0,
      realTotalPage = (j['realTotalPage'] as num?)?.toInt(),
      wishlist = j['wishlist'] as bool,
      owned = j['owned'] as bool,
      series = j['series'] == null
          ? null
          : Series.fromJson(j['series'] as Json),
      tags = _strings(j['tags']),
      collectionIds = _ints(j['collectionIds']),
      status = ReadStatus.parse(j['status'] as String),
      currentPage = (j['currentPage'] as num?)?.toInt() ?? 0,
      progress = (j['progress'] as num).toDouble(),
      star = j['star'] as num?,
      createdAt = _time(j['createdAt'] as num),
      updatedAt = _time(j['updatedAt'] as num);

  final int id;
  final String title;
  final List<String> authors;
  final List<String> translators;
  final String? publisher;
  final String? isbn;
  final String? publicationDate;
  final String? language;
  final String? description;
  final String? link;
  final bool hasCover;
  final BookType bookType;
  final PageType pageType;
  final int totalPage;
  final int? realTotalPage;
  final bool wishlist;
  final bool owned;
  final Series? series;
  final List<String> tags;
  final List<int> collectionIds;
  final ReadStatus status;
  final int currentPage;
  final double progress;
  final num? star;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// A book being read, as Home lists it.
class ReadingBook extends Book {
  ReadingBook.fromJson(super.j)
    : readingDay = j['readingDay'] as int,
      remaining = _secondsOrNull(j['remainingSec']),
      super.fromJson();

  final int readingDay;
  final Duration? remaining;
}

class PageLog {
  PageLog.fromJson(Json j)
    : id = j['id'] as int,
      page = (j['page'] as num).toInt(),
      createdAt = _time(j['createdAt'] as num);

  final int id;
  final int page;
  final DateTime createdAt;
}

class ReadingSession {
  ReadingSession.fromJson(Json j)
    : id = j['id'] as int,
      startedAt = _time(j['startedAt'] as num),
      elapsed = Duration(seconds: (j['elapsedSec'] as num).toInt());

  final int id;
  final DateTime startedAt;
  final Duration elapsed;
}

class Pause {
  Pause.fromJson(Json j)
    : id = j['id'] as int,
      start = _time(j['start'] as num),
      end = _timeOrNull(j['end'] as num?);

  final int id;
  final DateTime start;
  final DateTime? end;
}

class Read {
  Read.fromJson(Json j)
    : id = j['id'] as int,
      nth = j['nth'] as int,
      status = ReadStatus.parse(j['status'] as String),
      start = _time(j['start'] as num),
      end = _timeOrNull(j['end'] as num?),
      star = j['star'] as num?,
      comment = j['comment'] as String? ?? '',
      page = (j['page'] as num?)?.toInt() ?? 0,
      total = Duration(seconds: (j['totalSec'] as num).toInt()),
      pageLogs = _list(j['pageLogs'], PageLog.fromJson),
      sessions = _list(j['sessions'], ReadingSession.fromJson),
      pauses = _list(j['pauses'], Pause.fromJson);

  final int id;
  final int nth;
  final ReadStatus status;
  final DateTime start;
  final DateTime? end;
  final num? star;
  final String comment;
  final int page;
  final Duration total;
  final List<PageLog> pageLogs;
  final List<ReadingSession> sessions;
  final List<Pause> pauses;
}

class BookDetail extends Book {
  BookDetail.fromJson(super.j)
    : reads = _list(j['reads'], Read.fromJson),
      notes = _list(j['notes'], Note.fromJson),
      pagesPerMinute = (j['pagesPerMinute'] as num?)?.toDouble(),
      remaining = _secondsOrNull(j['remainingSec']),
      super.fromJson();

  final List<Read> reads;
  final List<Note> notes;
  final double? pagesPerMinute;
  final Duration? remaining;
}

class Note {
  Note.fromJson(Json j)
    : id = j['id'] as int,
      bookId = j['bookId'] as int,
      bookTitle = j['bookTitle'] as String,
      type = NoteType.parse(j['type'] as String),
      content = j['content'] as String,
      page = (j['page'] as num?)?.toInt(),
      liked = j['liked'] as bool,
      createdAt = _time(j['createdAt'] as num),
      updatedAt = _time(j['updatedAt'] as num);

  final int id;
  final int bookId;
  final String bookTitle;
  final NoteType type;
  final String content;
  final int? page;
  final bool liked;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class BookCollection {
  BookCollection.fromJson(Json j)
    : id = j['id'] as int,
      name = j['name'] as String,
      bookCount = j['bookCount'] as int,
      coverBookIds = _ints(j['coverBookIds']);

  final int id;
  final String name;
  final int bookCount;
  final List<int> coverBookIds;
}

class Tag {
  Tag.fromJson(Json j)
    : name = j['name'] as String,
      bookCount = j['bookCount'] as int;

  final String name;
  final int bookCount;
}

class SeriesSummary {
  SeriesSummary.fromJson(Json j)
    : id = j['id'] as int,
      name = j['name'] as String,
      bookCount = j['bookCount'] as int;

  final int id;
  final String name;
  final int bookCount;
}

class SearchResult {
  SearchResult.fromJson(Json j)
    : title = j['title'] as String,
      authors = _strings(j['authors']),
      publisher = j['publisher'] as String?,
      isbn = j['isbn'] as String?,
      publicationDate = j['publicationDate']?.toString(),
      language = j['language'] as String?,
      totalPage = (j['totalPage'] as num?)?.toInt(),
      description = j['description'] as String?,
      coverUrl = j['coverUrl'] as String?,
      link = j['link'] as String?;

  final String title;
  final List<String> authors;
  final String? publisher;
  final String? isbn;
  final String? publicationDate;
  final String? language;
  final int? totalPage;
  final String? description;
  final String? coverUrl;
  final String? link;
}

class DailyGoal {
  DailyGoal(this.condition, this.target);

  DailyGoal.fromJson(Json j)
    : condition = GoalCondition.values.byName(j['condition'] as String),
      target = (j['target'] as num).toInt();

  final GoalCondition condition;
  final int target;

  Json toJson() => {'condition': condition.name, 'target': target};
}

class YearlyGoal {
  YearlyGoal.fromJson(Json j)
    : year = j['year'] as int,
      target = (j['target'] as num).toInt();

  final int year;
  final int target;
}

class Goals {
  Goals.fromJson(Json j)
    : daily = j['daily'] == null
          ? null
          : DailyGoal.fromJson(j['daily'] as Json),
      yearly = _list(j['yearly'], YearlyGoal.fromJson);

  final DailyGoal? daily;
  final List<YearlyGoal> yearly;
}

class WeekDay {
  WeekDay.fromJson(Json j)
    : date = DateTime.parse(j['date'] as String),
      read = j['read'] as bool;

  final DateTime date;
  final bool read;
}

class Home {
  Home.fromJson(Json j)
    : reading = _list(j['reading'], ReadingBook.fromJson),
      paused = _list(j['paused'], Book.fromJson),
      givenUp = _list(j['givenUp'], Book.fromJson),
      upNext = _list(j['upNext'], Book.fromJson),
      todayPages = ((j['today'] as Json)['pages'] as num).round(),
      todayTime = Duration(
        seconds: ((j['today'] as Json)['seconds'] as num).toInt(),
      ),
      dailyGoal = j['dailyGoal'] == null
          ? null
          : DailyGoal.fromJson(j['dailyGoal'] as Json),
      streakDays = j['streakDays'] as int,
      week = _list(j['week'], WeekDay.fromJson),
      year = (j['yearGoal'] as Json)['year'] as int,
      yearTarget = ((j['yearGoal'] as Json)['target'] as num?)?.toInt(),
      yearDone = (j['yearGoal'] as Json)['done'] as int;

  final List<ReadingBook> reading;
  final List<Book> paused;
  final List<Book> givenUp;
  final List<Book> upNext;
  final int todayPages;
  final Duration todayTime;
  final DailyGoal? dailyGoal;
  final int streakDays;
  final List<WeekDay> week;
  final int year;
  final int? yearTarget;
  final int yearDone;
}

class CalendarDay {
  CalendarDay.fromJson(Json j)
    : date = DateTime.parse(j['date'] as String),
      pages = (j['pages'] as num).round(),
      time = Duration(seconds: (j['seconds'] as num).toInt()),
      bookIds = _ints(j['bookIds']),
      finishedBookIds = _ints(j['finishedBookIds']);

  final DateTime date;
  final int pages;
  final Duration time;
  final List<int> bookIds;
  final List<int> finishedBookIds;
}

class CalendarMonth {
  CalendarMonth.fromJson(Json j)
    : days = _list(j['days'], CalendarDay.fromJson),
      books = {
        for (final book in _list(j['books'], Book.fromJson)) book.id: book,
      };

  final List<CalendarDay> days;
  final Map<int, Book> books;
}

class MonthStats {
  MonthStats.fromJson(Json j)
    : month = j['month'] as int,
      finished = j['finished'] as int,
      pages = (j['pages'] as num).round(),
      time = Duration(seconds: (j['seconds'] as num).toInt());

  final int month;
  final int finished;
  final int pages;
  final Duration time;
}

typedef Count = ({String label, int count});

class Stats {
  Stats.fromJson(Json j)
    : year = j['year'] as int,
      years = _ints(j['years']),
      finished = j['finished'] as int,
      pages = (j['pages'] as num).round(),
      time = Duration(seconds: (j['seconds'] as num).toInt()),
      averageStar = (j['averageStar'] as num?)?.toDouble(),
      longestStreak = j['longestStreak'] as int,
      months = _list(j['months'], MonthStats.fromJson),
      topTags = _list(
        j['topTags'],
        (t) => (label: t['name'] as String, count: t['count'] as int),
      ),
      topAuthors = _list(
        j['topAuthors'],
        (a) => (label: a['name'] as String, count: a['count'] as int),
      ),
      stars = _list(
        j['stars'],
        (s) => (label: '${s['star']}', count: s['count'] as int),
      ),
      bookTypes = _list(
        j['bookTypes'],
        (t) => (
          label: BookType.parse(t['type'] as String).label,
          count: t['count'] as int,
        ),
      );

  final int year;
  final List<int> years;
  final int finished;
  final int pages;
  final Duration time;
  final double? averageStar;
  final int longestStreak;
  final List<MonthStats> months;
  final List<Count> topTags;
  final List<Count> topAuthors;
  final List<Count> stars;
  final List<Count> bookTypes;
}

class ImportResult {
  ImportResult.fromJson(Json j)
    : books = j['books'] as int,
      notes = j['notes'] as int,
      collections = j['collections'] as int,
      skipped = j['skipped'] as int;

  final int books;
  final int notes;
  final int collections;
  final int skipped;
}

import 'dart:convert';

import 'package:litopys/api/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

/// What the client sees after the trip over the wire.
T decoded<T>(Object json) => jsonDecode(jsonEncode(json)) as T;

void main() {
  test('parses a book with its reads and notes', () {
    final book = BookDetail.fromJson(decoded(detail));
    expect(book.title, longTitle);
    expect(book.status, ReadStatus.reading);
    expect(book.pageType, PageType.page);
    expect(book.series!.number, 2);
    expect(book.reads.first.end, isNull);
    expect(book.reads.last.star, 4.5);
    expect(book.reads.first.sessions.single.elapsed.inSeconds, 1500);
    expect(book.notes.single.type, NoteType.quote);
    expect(book.remaining, const Duration(seconds: 20400));
  });

  test('parses home, calendar and stats', () {
    final parsedHome = Home.fromJson(decoded(home));
    expect(parsedHome.dailyGoal!.condition, GoalCondition.page);
    expect(parsedHome.reading.first.readingDay, 10);
    expect(parsedHome.reading.last.remaining, isNull);
    expect(parsedHome.givenUp.single.status, ReadStatus.giveUp);
    expect(parsedHome.week, hasLength(7));
    expect(parsedHome.yearTarget, 24);

    final month = CalendarMonth.fromJson(decoded(calendar));
    expect(month.books[month.days.first.bookIds.first]!.title, 'Лісова пісня');

    final year = Stats.fromJson(decoded(stats));
    expect(year.months, hasLength(12));
    expect(year.stars.last.star, 4.5);
    expect(year.bookTypes.first.type, BookType.paperBook);
  });

  test('parses an empty home', () {
    final empty = Home.fromJson(decoded(emptyLibrary['/home']!));
    expect(empty.dailyGoal, isNull);
    expect(empty.yearTarget, isNull);
  });

  test('a daily goal goes out the way it came in', () {
    final json = {'condition': 'minute', 'target': 45};
    expect(DailyGoal.fromJson(json).toJson(), json);
  });
}

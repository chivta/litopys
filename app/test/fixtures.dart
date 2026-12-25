import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

const longTitle =
    'Дивовижні пригоди надзвичайно довгої української назви, '
    'яка ніяк не хоче вміститися в один рядок, або Оповідь про '
    'перевідновлення найвисокоповажнішого книголюбства';

final _now = DateTime.now();

int ms(DateTime time) => time.millisecondsSinceEpoch;

String day(DateTime date) => date.toIso8601String().substring(0, 10);

Map<String, dynamic> book(
  int id,
  String title, {
  String status = 'READING',
  int currentPage = 120,
  double progress = 0.3,
  num? star,
  List<String> authors = const ['Леся Українка'],
}) => {
  'id': id,
  'title': title,
  'authors': authors,
  'translators': <String>[],
  'publisher': 'А-ба-ба-га-ла-ма-га',
  'isbn': '9786175850000',
  'publicationDate': '2019',
  'language': 'Ukrainian',
  'description': 'Драма-феєрія на три дії про Мавку та Лукаша.',
  'link': '',
  'hasCover': false,
  'bookType': 'hardCover',
  'pageType': 'PAGE',
  'totalPage': 400,
  'realTotalPage': 0,
  'wishlist': false,
  'owned': true,
  'series': {'id': 1, 'name': 'Українська класика', 'number': 2},
  'tags': ['класика', 'драма'],
  'collectionIds': [1],
  'status': status,
  'currentPage': currentPage,
  'progress': progress,
  'star': star,
  'createdAt': ms(_now),
  'updatedAt': ms(_now),
};

final books = [
  book(1, longTitle, authors: ['Олександр Довженко-Підмогильний', 'Ірина']),
  book(2, 'Лісова пісня', currentPage: 300, progress: 0.75),
  book(3, 'Тіні забутих предків', status: 'PAUSE', progress: 0.5),
  book(4, 'Місто', status: 'NOT_STARTED', currentPage: 0, progress: 0),
  book(5, 'Захар Беркут', status: 'DONE', progress: 1, star: 4),
  book(6, 'Кайдашева сім’я', status: 'GIVE_UP', progress: 0.1),
];

final note = {
  'id': 1,
  'bookId': 1,
  'bookTitle': longTitle,
  'type': 'QUOTE',
  'content': 'Ні, я жива! Я буду вічно жити! Я в серці маю те, що не вмирає.',
  'page': 87,
  'liked': true,
  'createdAt': ms(_now),
  'updatedAt': ms(_now),
};

final thought = {
  ...note,
  'id': 2,
  'bookTitle': 'Місто',
  'type': 'THOUGHT',
  'content': 'Степан змінюється швидше, ніж сам це помічає.',
  'page': null,
  'liked': false,
};

final detail = {
  ...books.first,
  'reads': [
    {
      'id': 11,
      'nth': 2,
      'status': 'READING',
      'start': ms(_now.subtract(const Duration(days: 9))),
      'end': null,
      'star': null,
      'comment': '',
      'page': 120,
      'totalSec': 8100,
      'pageLogs': [
        for (var i = 1; i <= 6; i++)
          {
            'id': i,
            'page': i * 20,
            'createdAt': ms(_now.subtract(Duration(days: 7 - i))),
          },
      ],
      'sessions': [
        {
          'id': 1,
          'startedAt': ms(_now.subtract(const Duration(days: 1))),
          'elapsedSec': 1500,
        },
      ],
      'pauses': [
        {'id': 1, 'start': ms(_now), 'end': null},
      ],
    },
    {
      'id': 10,
      'nth': 1,
      'status': 'DONE',
      'start': ms(DateTime(2024, 3)),
      'end': ms(DateTime(2024, 4, 2)),
      'star': 4.5,
      'comment': 'Перечитати восени.',
      'page': 400,
      'totalSec': 36000,
      'pageLogs': <Object>[],
      'sessions': <Object>[],
      'pauses': <Object>[],
    },
  ],
  'notes': [note],
  'pagesPerMinute': 0.82,
  'remainingSec': 20400,
};

final _monday = _now.subtract(Duration(days: _now.weekday - 1));

final home = {
  'reading': [
    {...books[0], 'readingDay': 10, 'remainingSec': 20400},
    {...books[1], 'readingDay': 1, 'remainingSec': null},
  ],
  'paused': [books[2]],
  'givenUp': [books[5]],
  'upNext': [books[3], books[0], books[1], books[4]],
  'today': {'pages': 24, 'seconds': 2100},
  'dailyGoal': {'condition': 'page', 'target': 30},
  'streakDays': 12,
  'week': [
    for (var i = 0; i < 7; i++)
      {'date': day(_monday.add(Duration(days: i))), 'read': i < _now.weekday},
  ],
  'yearGoal': {'year': _now.year, 'target': 24, 'done': 17},
};

final calendar = {
  'days': [
    for (final (number, ids, finished) in [
      (2, [2], <int>[]),
      (3, [1], <int>[]),
      (4, [1, 2], <int>[]),
      (9, [5], [5]),
      (10, [3], <int>[]),
      (17, [1], <int>[]),
      (18, [4], <int>[]),
    ])
      {
        'date': day(DateTime(_now.year, _now.month, number)),
        'pages': 32,
        'seconds': 2400,
        'bookIds': ids,
        'finishedBookIds': finished,
      },
  ],
  'books': books,
};

final stats = {
  'year': _now.year,
  'years': [_now.year - 2, _now.year - 1, _now.year],
  'finished': 17,
  'pages': 6423,
  'seconds': 512000,
  'averageStar': 4.2,
  'longestStreak': 41,
  'months': [
    for (var m = 1; m <= 12; m++)
      {
        'month': m,
        'finished': m % 3,
        'pages': 200 + (m * 137) % 600,
        'seconds': 3600 * (m % 7 + 4),
      },
  ],
  'topTags': [
    {'name': 'класика', 'count': 9},
    {'name': 'дуже-довгий-тег-про-сучасну-українську-прозу', 'count': 4},
  ],
  'topAuthors': [
    {'name': 'Олександр Довженко-Підмогильний', 'count': 5},
    {'name': 'Леся Українка', 'count': 3},
  ],
  'stars': [
    {'star': 3, 'count': 2},
    {'star': 4, 'count': 8},
    {'star': 4.5, 'count': 7},
  ],
  'bookTypes': [
    {'type': 'paperBook', 'count': 11},
    {'type': 'eBook', 'count': 6},
  ],
};

final library = <String, Object>{
  '/home': home,
  '/books': books,
  '/books/1': detail,
  '/notes': [note, thought],
  '/calendar': calendar,
  '/stats': stats,
  '/goals': {'daily': null, 'yearly': <Object>[]},
  '/books/5': {
    ...detail,
    ...books[4],
    'reads': [(detail['reads']! as List).last],
    'notes': <Object>[],
  },
  '/tags': [
    {'name': 'дуже-довгий-тег-про-сучасну-українську-прозу', 'bookCount': 21},
    {'name': 'класика', 'bookCount': 2},
  ],
  '/series': [
    {'id': 1, 'name': 'Українська класика', 'bookCount': 5},
  ],
  '/search': [
    {
      'title': longTitle,
      'authors': ['Леся Українка'],
      'publisher': 'А-ба-ба-га-ла-ма-га',
      'publicationDate': '2019',
      'totalPage': 400,
    },
  ],
  '/collections': [
    {
      'id': 1,
      'name': longTitle,
      'bookCount': 3,
      'coverBookIds': [1, 2, 3, 4],
    },
  ],
};

final emptyLibrary = <String, Object>{
  '/home': {
    ...home,
    'reading': <Object>[],
    'paused': <Object>[],
    'givenUp': <Object>[],
    'upNext': <Object>[],
    'today': {'pages': 0, 'seconds': 0},
    'dailyGoal': null,
    'streakDays': 0,
    'yearGoal': {'year': _now.year, 'target': null, 'done': 0},
  },
  '/books': <Object>[],
};

/// Answers every request from a path-to-JSON map.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.routes);

  final Map<String, Object> routes;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = routes[options.path];
    return ResponseBody.fromString(
      jsonEncode(body ?? {'error': 'Not found'}),
      body == null ? 404 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

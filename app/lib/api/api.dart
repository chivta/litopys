import 'dart:convert';

import 'package:dio/dio.dart';

import 'models.dart';

const _connectTimeout = Duration(seconds: 10);
const _receiveTimeout = Duration(seconds: 30);
const _uploadField = 'file';

typedef Connection = ({String url, String token});

enum BookSort {
  updated('Recently updated'),
  title('Title'),
  author('Author'),
  added('Date added'),
  star('Rating');

  const BookSort(this.label);

  final String label;
}

typedef BookQuery = ({
  ReadStatus? status,
  String q,
  String? tag,
  int? collectionId,
  int? seriesId,
  bool? wishlist,
  BookSort sort,
});

const BookQuery allBooks = (
  status: null,
  q: '',
  tag: null,
  collectionId: null,
  seriesId: null,
  wishlist: null,
  sort: BookSort.updated,
);

typedef NoteQuery = ({String q, bool liked});

class Api {
  Api(this.connection, {HttpClientAdapter? adapter})
    : _dio = Dio(
        BaseOptions(
          baseUrl: connection.url,
          headers: _auth(connection.token),
          connectTimeout: _connectTimeout,
          receiveTimeout: _receiveTimeout,
        ),
      ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final Connection connection;
  final Dio _dio;

  static Map<String, String> _auth(String token) => {
    'Authorization': 'Bearer $token',
  };

  Map<String, String> get authHeaders => _auth(connection.token);

  String coverUrl(int bookId) => '${connection.url}/books/$bookId/cover';

  Future<T> _get<T>(String path, T Function(Json) parse, [Json? query]) async {
    final response = await _dio.get<Json>(path, queryParameters: query);
    return parse(response.data!);
  }

  Future<List<T>> _getList<T>(
    String path,
    T Function(Json) parse, [
    Json? query,
  ]) async {
    final response = await _dio.get<List<dynamic>>(
      path,
      queryParameters: query,
    );
    return [for (final item in response.data!) parse(item as Json)];
  }

  Future<BookDetail> _detail(Future<Response<Json>> request) async =>
      BookDetail.fromJson((await request).data!);

  Future<List<Book>> books(BookQuery query) =>
      _getList('/books', Book.fromJson, {
        'status': ?query.status?.wire,
        if (query.q.isNotEmpty) 'q': query.q,
        'tag': ?query.tag,
        'collectionId': ?query.collectionId,
        'seriesId': ?query.seriesId,
        'wishlist': ?query.wishlist,
        'sort': query.sort.name,
      });

  Future<BookDetail> book(int id) => _get('/books/$id', BookDetail.fromJson);

  Future<BookDetail> addBook(Json fields) =>
      _detail(_dio.post('/books', data: fields));

  Future<BookDetail> updateBook(int id, Json fields) =>
      _detail(_dio.patch('/books/$id', data: fields));

  Future<void> deleteBook(int id) => _dio.delete('/books/$id');

  Future<void> uploadCover(int id, String path) async => _dio.put(
    '/books/$id/cover',
    data: FormData.fromMap({_uploadField: await MultipartFile.fromFile(path)}),
  );

  Future<BookDetail> startRead(int bookId) =>
      _detail(_dio.post('/books/$bookId/reads', data: <String, dynamic>{}));

  Future<BookDetail> updateRead(int readId, Json fields) =>
      _detail(_dio.patch('/reads/$readId', data: fields));

  Future<BookDetail> deleteRead(int readId) =>
      _detail(_dio.delete('/reads/$readId'));

  Future<BookDetail> logProgress(int readId, int page) =>
      _detail(_dio.post('/reads/$readId/progress', data: {'page': page}));

  Future<BookDetail> logSession(
    int readId, {
    required DateTime startedAt,
    required Duration elapsed,
    int? page,
  }) => _detail(
    _dio.post(
      '/reads/$readId/sessions',
      data: {
        'startedAt': startedAt.millisecondsSinceEpoch,
        'elapsedSec': elapsed.inSeconds,
        'page': ?page,
      },
    ),
  );

  Future<List<SearchResult>> search(String q) =>
      _getList('/search', SearchResult.fromJson, {'q': q});

  Future<List<Note>> notes(NoteQuery query) => _getList(
    '/notes',
    Note.fromJson,
    {if (query.q.isNotEmpty) 'q': query.q, if (query.liked) 'liked': true},
  );

  Future<void> addNote(Json fields) => _dio.post('/notes', data: fields);

  Future<void> updateNote(int id, Json fields) =>
      _dio.patch('/notes/$id', data: fields);

  Future<void> deleteNote(int id) => _dio.delete('/notes/$id');

  Future<List<BookCollection>> collections() =>
      _getList('/collections', BookCollection.fromJson);

  Future<void> addCollection(String name) =>
      _dio.post('/collections', data: {'name': name});

  Future<void> renameCollection(int id, String name) =>
      _dio.patch('/collections/$id', data: {'name': name});

  Future<void> deleteCollection(int id) => _dio.delete('/collections/$id');

  Future<void> addToCollection(int id, int bookId) =>
      _dio.put('/collections/$id/books/$bookId');

  Future<void> removeFromCollection(int id, int bookId) =>
      _dio.delete('/collections/$id/books/$bookId');

  Future<List<Tag>> tags() => _getList('/tags', Tag.fromJson);

  Future<List<SeriesSummary>> series() =>
      _getList('/series', SeriesSummary.fromJson);

  Future<Goals> goals() => _get('/goals', Goals.fromJson);

  Future<void> setDailyGoal(DailyGoal? goal) => _dio.put(
    '/goals/daily',
    data: jsonEncode(goal),
    options: Options(contentType: Headers.jsonContentType),
  );

  Future<void> setYearlyGoal(int year, int target) =>
      _dio.put('/goals/yearly/$year', data: {'target': target});

  Future<Home> home() => _get('/home', Home.fromJson);

  Future<CalendarMonth> calendar(String month) =>
      _get('/calendar', CalendarMonth.fromJson, {'month': month});

  Future<Stats> stats(int year) =>
      _get('/stats', Stats.fromJson, {'year': year});

  Future<ImportResult> importBackup(String path) async {
    final response = await _dio.post<Json>(
      '/import',
      data: FormData.fromMap({
        _uploadField: await MultipartFile.fromFile(path),
      }),
      options: Options(receiveTimeout: Duration.zero),
    );
    return ImportResult.fromJson(response.data!);
  }
}

String errorText(Object error) {
  if (error case DioException(:final response?)) {
    if (response.data case {'error': final String message}) return message;
    return 'The server answered ${response.statusCode}.';
  }
  if (error is DioException) return "Can't reach the server.";
  return 'Something went wrong: $error';
}

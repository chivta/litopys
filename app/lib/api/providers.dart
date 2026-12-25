import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';

const _urlKey = 'serverUrl';
const _tokenKey = 'apiToken';
const _languageKey = 'language';

final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('overridden at startup'),
);

class ConnectionNotifier extends Notifier<Connection?> {
  @override
  Connection? build() {
    final prefs = ref.watch(prefsProvider);
    final url = prefs.getString(_urlKey);
    final token = prefs.getString(_tokenKey);
    return url == null || token == null ? null : (url: url, token: token);
  }

  Future<void> save(Connection connection) async {
    final prefs = ref.read(prefsProvider);
    await prefs.setString(_urlKey, connection.url);
    await prefs.setString(_tokenKey, connection.token);
    state = connection;
  }
}

final connectionProvider = NotifierProvider<ConnectionNotifier, Connection?>(
  ConnectionNotifier.new,
);

/// The chosen interface language, or null to follow the phone.
class LanguageNotifier extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = ref.watch(prefsProvider).getString(_languageKey);
    return code == null ? null : Locale(code);
  }

  Future<void> save(Locale locale) async {
    await ref.read(prefsProvider).setString(_languageKey, locale.languageCode);
    state = locale;
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, Locale?>(
  LanguageNotifier.new,
);

final appAuthProvider = Provider<FlutterAppAuth>(
  (ref) => const FlutterAppAuth(),
);

/// Null leaves Dio's own, so only tests override it.
final httpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

final apiProvider = Provider<Api>((ref) => Api(ref.watch(connectionProvider)!));

/// Bumped after every write, so each mounted screen reloads from the server.
class Revision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final revisionProvider = NotifierProvider<Revision, int>(Revision.new);

Api _watchApi(Ref ref) {
  ref.watch(revisionProvider);
  return ref.watch(apiProvider);
}

final homeProvider = FutureProvider.autoDispose<Home>(
  (ref) => _watchApi(ref).home(),
);

final booksProvider = FutureProvider.autoDispose.family<List<Book>, BookQuery>(
  (ref, query) => _watchApi(ref).books(query),
);

final bookProvider = FutureProvider.autoDispose.family<BookDetail, int>(
  (ref, id) => _watchApi(ref).book(id),
);

final searchProvider = FutureProvider.autoDispose
    .family<List<SearchResult>, String>(
      (ref, q) => ref.watch(apiProvider).search(q),
    );

final notesProvider = FutureProvider.autoDispose.family<List<Note>, NoteQuery>(
  (ref, query) => _watchApi(ref).notes(query),
);

final collectionsProvider = FutureProvider.autoDispose<List<BookCollection>>(
  (ref) => _watchApi(ref).collections(),
);

final tagsProvider = FutureProvider.autoDispose<List<Tag>>(
  (ref) => _watchApi(ref).tags(),
);

final seriesProvider = FutureProvider.autoDispose<List<SeriesSummary>>(
  (ref) => _watchApi(ref).series(),
);

final goalsProvider = FutureProvider.autoDispose<Goals>(
  (ref) => _watchApi(ref).goals(),
);

final calendarProvider = FutureProvider.autoDispose
    .family<CalendarMonth, String>(
      (ref, month) => _watchApi(ref).calendar(month),
    );

final statsProvider = FutureProvider.autoDispose.family<Stats, int>(
  (ref, year) => _watchApi(ref).stats(year),
);

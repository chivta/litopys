import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'api/models.dart';
import 'api/providers.dart';
import 'features/add/scan_screen.dart';
import 'features/add/search_screen.dart';
import 'features/book/book_form_screen.dart';
import 'features/book/book_screen.dart';
import 'features/calendar/calendar_screen.dart';
import 'features/home/home_screen.dart';
import 'features/library/filtered_screen.dart';
import 'features/library/library_screen.dart';
import 'features/notes/note_editor_screen.dart';
import 'features/notes/notes_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/setup/setup_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/timer/timer_screen.dart';
import 'shell.dart';

const _tabs = [
  ('/home', HomeScreen()),
  ('/library', LibraryScreen()),
  ('/calendar', CalendarScreen()),
  ('/notes', NotesScreen()),
  ('/stats', StatsScreen()),
];

final routerProvider = Provider<GoRouter>((ref) {
  int id(GoRouterState state) => int.parse(state.pathParameters['id']!);
  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) =>
        ref.read(connectionProvider) == null ? '/setup' : null,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => Shell(shell),
        branches: [
          for (final (path, screen) in _tabs)
            StatefulShellBranch(
              routes: [GoRoute(path: path, builder: (_, _) => screen)],
            ),
        ],
      ),
      GoRoute(path: '/setup', builder: (_, _) => const SetupScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/book/:id',
        builder: (_, state) => BookScreen(id(state)),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) => EditBookScreen(id(state)),
          ),
        ],
      ),
      GoRoute(
        path: '/books',
        builder: (_, state) => FilteredScreen(state.uri.queryParameters),
      ),
      GoRoute(
        path: '/search',
        builder: (_, state) =>
            SearchScreen(initial: state.uri.queryParameters['q'] ?? ''),
      ),
      GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),
      GoRoute(
        path: '/add',
        builder: (_, state) =>
            BookFormScreen(found: state.extra as SearchResult?),
      ),
      GoRoute(
        path: '/note',
        builder: (_, state) => switch (state.extra) {
          final Note note => NoteEditorScreen(note: note),
          final bookId => NoteEditorScreen(bookId: bookId! as int),
        },
      ),
      GoRoute(
        path: '/timer',
        pageBuilder: (_, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: const TimerScreen(),
        ),
      ),
    ],
  );
});

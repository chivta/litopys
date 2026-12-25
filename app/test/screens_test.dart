import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:litopys/api/providers.dart';
import 'package:litopys/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_harness.dart';
import 'fixtures.dart';
import 'screen_walk.dart';

/// Scrolls the page down until [finder] is built and on screen.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

const _signInRoutes = {
  '/auth': {'issuer': 'https://id.test/litopys/', 'clientId': 'litopys'},
  '/auth/token': {'token': 'exchanged'},
};

class FakeAppAuth extends Fake implements FlutterAppAuth {
  FakeAppAuth({this.cancelled = false});

  final bool cancelled;

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) async {
    if (cancelled) {
      throw FlutterAppAuthUserCancelledException(
        code: 'cancelled',
        platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
      );
    }
    return AuthorizationTokenResponse(
      'access',
      null,
      null,
      null,
      null,
      null,
      null,
      null,
    );
  }
}

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).first, 'litopys.test');
  await tester.tap(find.text('Sign in with Google'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  testWidgets('Signing in with Google needs only the server address', (
    tester,
  ) async {
    await openApp(
      tester,
      '/setup',
      connected: false,
      routes: {...library, ..._signInRoutes},
      appAuth: FakeAppAuth(),
    );
    await signIn(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('serverUrl'), 'http://litopys.test');
    expect(prefs.getString('apiToken'), 'exchanged');
    expect(find.text('12-day streak'), findsOneWidget);
  });

  testWidgets('Closing the sign-in tab returns to setup quietly', (
    tester,
  ) async {
    await openApp(
      tester,
      '/setup',
      connected: false,
      routes: _signInRoutes,
      appAuth: FakeAppAuth(cancelled: true),
    );
    await signIn(tester);
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.textContaining('Sign-in failed'), findsNothing);
    expect(find.textContaining('Something went wrong'), findsNothing);
    expect(find.text('Required'), findsNothing);
  });

  testWidgets('A server without sign-in asks for the token', (tester) async {
    await openApp(tester, '/setup', connected: false, routes: {});
    await signIn(tester);
    expect(
      find.text("This server doesn't offer Google sign-in. Use the API token."),
      findsOneWidget,
    );
  });

  for (final language in ['en', 'uk']) {
    testWidgets('Every screen fits a phone in $language', (tester) async {
      await walkScreens(tester, language);
    });
  }

  test('Ukrainian counts take the right plural form', () {
    final uk = lookupAppLocalizations(const Locale('uk'));
    expect([1, 2, 5, 11, 21].map(uk.bookCount), [
      '1 книга',
      '2 книги',
      '5 книг',
      '11 книг',
      '21 книга',
    ]);
    expect([1, 2, 5, 11, 21].map(uk.pageCount), [
      '1 сторінка',
      '2 сторінки',
      '5 сторінок',
      '11 сторінок',
      '21 сторінка',
    ]);
    expect([1, 2, 5, 11, 21].map(uk.dayCount), [
      '1 день',
      '2 дні',
      '5 днів',
      '11 днів',
      '21 день',
    ]);
  });

  testWidgets('Switching the language changes the text and is remembered', (
    tester,
  ) async {
    await openApp(tester, '/settings');
    expect(find.text('Server'), findsOneWidget);
    await tester.tap(find.text('Українська'));
    await tester.pumpAndSettle();
    expect(find.text('Server'), findsNothing);
    expect(find.text('Сервер'), findsOneWidget);

    final restarted = ProviderContainer.test(
      overrides: [
        prefsProvider.overrideWithValue(await SharedPreferences.getInstance()),
      ],
    );
    expect(restarted.read(languageProvider), const Locale('uk'));
  });

  testWidgets('Home shows the goal, the streak and the shelves', (
    tester,
  ) async {
    await openApp(tester, '/home');
    expect(find.text('12-day streak'), findsOneWidget);
    expect(find.text('of 30 pages'), findsOneWidget);
    expect(find.text('Day 10 · about 5 h 40 min left'), findsOneWidget);
    expect(find.text('Start timer'), findsWidgets);
    expect(find.text('Add note'), findsWidgets);
    await scrollTo(tester, find.text('Paused'));
    await scrollTo(tester, find.text('Given up'));
    await scrollTo(tester, find.text('of 24 books in ${DateTime.now().year}'));
  });

  testWidgets('Home opens a new note for the book being read', (tester) async {
    await openApp(tester, '/home');
    await tester.tap(find.text('Add note').first);
    await tester.pumpAndSettle();
    expect(find.text('New note'), findsOneWidget);
  });

  testWidgets('Library shows the books as a grid and as a list', (
    tester,
  ) async {
    await openApp(tester, '/library');
    expect(find.text('Лісова пісня'), findsWidgets);
    await tester.tap(find.byTooltip('Show as list'));
    await tester.pumpAndSettle();
    expect(find.text(longTitle), findsWidgets);
    await tester.tap(find.text('Collections'));
    await tester.pumpAndSettle();
    expect(find.text('3 books'), findsOneWidget);
  });

  testWidgets('Book shows progress, reads and details', (tester) async {
    await openApp(tester, '/book/1');
    expect(find.text('30%'), findsOneWidget);
    expect(find.text('About 5 h 40 min left'), findsOneWidget);
    await scrollTo(tester, find.text('Publisher'));
  });

  testWidgets('Calendar opens a day with its books', (tester) async {
    await openApp(tester, '/calendar');
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    expect(find.text('on the timer'), findsOneWidget);
    expect(find.text('Захар Беркут'), findsWidgets);
  });

  testWidgets('Notes lists quotes and thoughts', (tester) async {
    await openApp(tester, '/notes');
    expect(find.textContaining('Я буду вічно жити'), findsOneWidget);
    expect(find.textContaining('Степан'), findsOneWidget);
  });

  testWidgets('Stats shows totals and rankings', (tester) async {
    await openApp(tester, '/stats');
    expect(find.text('6,423'), findsOneWidget);
    await scrollTo(tester, find.text('Formats'));
  });

  testWidgets('An empty library invites adding a book', (tester) async {
    await openApp(tester, '/home', routes: emptyLibrary);
    expect(find.text('Your shelf is empty'), findsOneWidget);
    await openApp(tester, '/library', routes: emptyLibrary);
    expect(find.text('No books yet'), findsOneWidget);
  });

  testWidgets('A failed request offers a retry', (tester) async {
    await openApp(tester, '/notes', routes: {});
    expect(find.text('Not found'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

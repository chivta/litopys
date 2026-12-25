import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fixtures.dart';

/// Scrolls the page down until [finder] is built and on screen.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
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

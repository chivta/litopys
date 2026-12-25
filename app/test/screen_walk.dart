import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:litopys/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'fixtures.dart';

/// Goes through every screen, sheet and dialog of the app in [language],
/// scrolling each to its end. An overflow on the way fails the test.
Future<void> walkScreens(
  WidgetTester tester,
  String language, {
  Future<void> Function(String screen)? visit,
}) async {
  final l10n = lookupAppLocalizations(Locale(language));
  _withoutCamera(tester);

  Future<void> open(
    String location, {
    Map<String, Object>? routes,
    Map<String, Object> saved = const {},
  }) => openApp(
    tester,
    location,
    language: language,
    routes: routes,
    saved: saved,
  );

  Future<void> see(String screen) async => visit?.call(screen);

  Future<void> scrollThrough(String screen) async {
    final page = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await see(screen);
    if (page.evaluate().isEmpty) return;
    final position = tester.state<ScrollableState>(page.first).position;
    for (var i = 2; position.pixels < position.maxScrollExtent; i++) {
      position.jumpTo(
        (position.pixels + position.viewportDimension * 0.9).clamp(
          0,
          position.maxScrollExtent,
        ),
      );
      await tester.pumpAndSettle();
      await see('$screen-$i');
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Opens a sheet, dialog or menu with [finder] and closes it again.
  Future<void> peek(Finder finder, String screen) async {
    await tap(finder);
    await see(screen);
    // Every one of them closes on a tap beside it.
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
  }

  await open('/setup');
  await tap(find.text(l10n.connect));
  await scrollThrough('setup');

  await open('/home');
  await scrollThrough('home');
  await open('/home');
  await peek(find.text(l10n.today), 'daily-goal-dialog');
  await tester.scrollUntilVisible(
    find.text(l10n.ofBooksInYear(24, DateTime.now().year)),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await peek(
    find.text(l10n.ofBooksInYear(24, DateTime.now().year)),
    'yearly-goal-dialog',
  );
  await open('/home', routes: emptyLibrary);
  await scrollThrough('home-empty');
  await tester.scrollUntilVisible(
    find.text(l10n.addABook),
    -200,
    scrollable: find.byType(Scrollable).first,
  );
  await peek(find.text(l10n.addABook), 'add-sheet');

  await open('/library');
  await see('library-grid');
  await tap(find.byTooltip(l10n.showList));
  await scrollThrough('library-list');
  await peek(find.byTooltip(l10n.sort), 'library-sort');
  await tap(find.widgetWithText(Tab, l10n.collections));
  await see('library-collections');
  await peek(find.byTooltip(l10n.collectionOptions), 'collection-menu');
  await peek(find.byType(FloatingActionButton), 'collection-new-dialog');
  await tap(find.widgetWithText(Tab, l10n.tags));
  await see('library-tags');
  await tap(find.widgetWithText(Tab, l10n.seriesTab));
  await see('library-series');
  await open('/library', routes: emptyLibrary);
  await see('library-empty');

  await open('/books?title=x&tag=x', routes: emptyLibrary);
  await see('filtered-empty');

  await open('/book/1');
  await scrollThrough('book');
  await open('/book/1');
  await peek(find.byType(PopupMenuButton<VoidCallback>).first, 'book-menu');
  await tester.scrollUntilVisible(
    find.text(l10n.updateProgress),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await peek(find.byTooltip(l10n.changeStatus), 'book-status-menu');
  await peek(find.text(l10n.updateProgress), 'book-progress-dialog');
  await tester.scrollUntilVisible(
    find.byTooltip(l10n.readOptions).first,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await peek(find.byTooltip(l10n.readOptions).first, 'book-read-menu');
  await tap(find.byTooltip(l10n.readOptions).first);
  await tap(find.text(l10n.changeStartDate));
  await see('book-date-picker');
  await open('/book/5');
  await scrollThrough('book-finished');

  await open('/book/1/edit');
  await scrollThrough('book-edit');
  await open('/add');
  await tap(find.text(l10n.save));
  await scrollThrough('book-new');

  await open('/search');
  await see('search');
  await open('/search?q=x');
  await see('search-results');
  await open('/scan');
  await see('scan');

  await open('/calendar');
  await see('calendar');
  await tap(find.text('9'));
  await see('calendar-day');

  await open('/notes');
  await scrollThrough('notes');
  await tap(find.textContaining('Степан'));
  await see('note-edit');
  await tap(find.byTooltip(l10n.delete));
  await see('note-delete-dialog');
  await open('/notes', routes: {'/notes': <Object>[]});
  await see('notes-empty');
  await open('/notes', routes: {});
  await see('load-failed');
  await open('/home');
  await tap(find.text(l10n.addNote).first);
  await see('note-new');

  await open('/stats');
  await scrollThrough('stats');

  await open('/settings');
  await scrollThrough('settings');

  final timer = {
    'timer': jsonEncode({
      'readId': 11,
      'bookId': 1,
      'title': longTitle,
      'startedAt': ms(DateTime.now()),
      'pausedAt': null,
      'pausedMs': 0,
    }),
  };
  await open('/home', saved: timer);
  await see('shell-timer');
  await open('/timer', saved: timer);
  await see('timer');
  await peek(find.text(l10n.discard), 'timer-discard-dialog');
  await tap(find.text(l10n.finish));
  await see('timer-finish-dialog');
}

/// Answers the scanner plugin as a phone that refuses the camera.
void _withoutCamera(WidgetTester tester) {
  const scanner = 'dev.steenbakker.mobile_scanner/scanner';
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('$scanner/method'),
    (_) async => null,
  );
  for (final events in ['event', 'deviceOrientation']) {
    messenger.setMockStreamHandler(
      EventChannel('$scanner/$events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
  }
}

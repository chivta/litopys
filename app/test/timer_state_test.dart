import 'dart:convert';

import 'package:litopys/api/models.dart';
import 'package:litopys/features/timer/timer_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 25, 20);
  DateTime at(int minutes) => start.add(Duration(minutes: minutes));
  final running = TimerState(
    readId: 1,
    bookId: 2,
    title: 'Місто',
    startedAt: start,
  );

  test('counts the time since the start', () {
    expect(running.elapsed(at(25)), const Duration(minutes: 25));
  });

  test('stands still while paused', () {
    expect(running.pause(at(10)).elapsed(at(60)), const Duration(minutes: 10));
  });

  test('leaves every pause out', () {
    final timer = running
        .pause(at(10))
        .resume(at(15))
        .pause(at(20))
        .resume(at(30));
    expect(timer.elapsed(at(40)), const Duration(minutes: 25));
  });

  test('pausing twice or resuming while running changes nothing', () {
    expect(
      running.pause(at(10)).pause(at(20)).elapsed(at(30)),
      const Duration(minutes: 10),
    );
    expect(running.resume(at(10)).elapsed(at(30)), const Duration(minutes: 30));
  });

  test('keeps counting after being saved and restored', () {
    final saved = jsonEncode(
      running.pause(at(10)).resume(at(15)).pause(at(20)),
    );
    final restored = TimerState.fromJson(jsonDecode(saved) as Json);
    expect(restored.paused, isTrue);
    expect(restored.elapsed(at(90)), const Duration(minutes: 15));
    expect(
      restored.resume(at(90)).elapsed(at(100)),
      const Duration(minutes: 25),
    );
  });
}

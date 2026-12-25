import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/models.dart';
import '../../api/providers.dart';

const _timerKey = 'timer';

/// A running timer. Elapsed time is derived from wall-clock instants, so it
/// stays right while the app is not running.
class TimerState {
  const TimerState({
    required this.readId,
    required this.bookId,
    required this.title,
    required this.startedAt,
    this.pausedAt,
    this.pausedFor = Duration.zero,
  });

  TimerState.fromJson(Json j)
    : readId = j['readId'] as int,
      bookId = j['bookId'] as int,
      title = j['title'] as String,
      startedAt = DateTime.fromMillisecondsSinceEpoch(j['startedAt'] as int),
      pausedAt = j['pausedAt'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(j['pausedAt'] as int),
      pausedFor = Duration(milliseconds: j['pausedMs'] as int);

  final int readId;
  final int bookId;
  final String title;
  final DateTime startedAt;
  final DateTime? pausedAt;
  final Duration pausedFor;

  bool get paused => pausedAt != null;

  Duration elapsed(DateTime now) =>
      (pausedAt ?? now).difference(startedAt) - pausedFor;

  TimerState pause(DateTime now) => paused ? this : _with(now, pausedFor);

  TimerState resume(DateTime now) =>
      paused ? _with(null, pausedFor + now.difference(pausedAt!)) : this;

  TimerState _with(DateTime? pausedAt, Duration pausedFor) => TimerState(
    readId: readId,
    bookId: bookId,
    title: title,
    startedAt: startedAt,
    pausedAt: pausedAt,
    pausedFor: pausedFor,
  );

  Json toJson() => {
    'readId': readId,
    'bookId': bookId,
    'title': title,
    'startedAt': startedAt.millisecondsSinceEpoch,
    'pausedAt': pausedAt?.millisecondsSinceEpoch,
    'pausedMs': pausedFor.inMilliseconds,
  };
}

class TimerNotifier extends Notifier<TimerState?> {
  @override
  TimerState? build() {
    final saved = ref.watch(prefsProvider).getString(_timerKey);
    return saved == null
        ? null
        : TimerState.fromJson(jsonDecode(saved) as Json);
  }

  Future<void> set(TimerState? timer) async {
    state = timer;
    final prefs = ref.read(prefsProvider);
    if (timer == null) {
      await prefs.remove(_timerKey);
    } else {
      await prefs.setString(_timerKey, jsonEncode(timer));
    }
  }
}

final timerProvider = NotifierProvider<TimerNotifier, TimerState?>(
  TimerNotifier.new,
);

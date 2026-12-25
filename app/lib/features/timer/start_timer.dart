import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../widgets/actions.dart';
import 'timer_state.dart';

/// Opens the running timer, or starts one on the book's open read.
Future<void> startTimer(BuildContext context, WidgetRef ref, Book book) async {
  if (ref.read(timerProvider) == null) {
    late BookDetail detail;
    final ready = await runAction(context, ref, (api) async {
      detail = await api.book(book.id);
      if (detail.reads.isEmpty || detail.status.isFinished) {
        detail = await api.startRead(book.id);
      } else if (detail.status == ReadStatus.pause) {
        detail = await api.updateRead(detail.reads.first.id, {
          'status': ReadStatus.reading.wire,
        });
      }
    });
    if (!ready) return;
    await ref
        .read(timerProvider.notifier)
        .set(
          TimerState(
            readId: detail.reads.first.id,
            bookId: book.id,
            title: book.title,
            startedAt: DateTime.now(),
          ),
        );
  }
  if (context.mounted) await context.push('/timer');
}

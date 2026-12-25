import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'actions.dart';
import 'dog_ear.dart';

const _quoteBar = 3.0;
const _previewLines = 8;

class NoteCard extends ConsumerWidget {
  const NoteCard(this.note, {super.key, this.showBook = true});

  final Note note;
  final bool showBook;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final quote = note.type == NoteType.quote;
    return DogEar(
      folded: note.liked,
      child: Material(
        color: Palette.card,
        child: InkWell(
          onTap: () => context.push('/note', extra: note),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.m,
              Space.m,
              Space.s,
              Space.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: quote
                      ? const EdgeInsets.only(left: Space.m - _quoteBar)
                      : null,
                  margin: const EdgeInsets.only(right: Space.s),
                  decoration: quote
                      ? const BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: Palette.apricot,
                              width: _quoteBar,
                            ),
                          ),
                        )
                      : null,
                  child: Text(
                    note.content,
                    maxLines: _previewLines,
                    overflow: TextOverflow.ellipsis,
                    style: quote
                        ? text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                          )
                        : text.bodyLarge,
                  ),
                ),
                const SizedBox(height: Space.s),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          if (showBook) note.bookTitle,
                          if (note.page case final page?)
                            context.l10n.pageShort(page),
                          context.l10n.day(note.createdAt),
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                    ),
                    IconButton(
                      tooltip: note.liked
                          ? context.l10n.unlike
                          : context.l10n.like,
                      onPressed: () => runAction(
                        context,
                        ref,
                        (api) =>
                            api.updateNote(note.id, {'liked': !note.liked}),
                      ),
                      icon: Icon(
                        note.liked ? Icons.favorite : Icons.favorite_border,
                        color: note.liked ? Palette.brick : Palette.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

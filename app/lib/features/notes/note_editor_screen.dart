import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../theme/theme.dart';
import '../../widgets/actions.dart';

/// Edits [note], or writes a new one for [bookId].
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.note, this.bookId});

  final Note? note;
  final int? bookId;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final _content = TextEditingController(text: widget.note?.content);
  late final _page = TextEditingController(text: widget.note?.page?.toString());
  late NoteType _type = widget.note?.type ?? NoteType.quote;
  bool _saving = false;

  @override
  void dispose() {
    _content.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final content = _content.text.trim();
    if (content.isEmpty) return;
    setState(() => _saving = true);
    final note = widget.note;
    final fields = {
      'type': _type.wire,
      'content': content,
      'page': int.tryParse(_page.text),
    };
    final ok = await runAction(
      context,
      ref,
      (api) => note == null
          ? api.addNote({'bookId': widget.bookId, ...fields})
          : api.updateNote(note.id, fields),
    );
    if (!mounted) return;
    if (ok) {
      context.pop();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _delete(Note note) async {
    final sure = await confirm(
      context,
      title: 'Delete note?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!sure || !mounted) return;
    final ok = await runAction(context, ref, (api) => api.deleteNote(note.id));
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    return Scaffold(
      appBar: AppBar(
        title: Text(note == null ? 'New note' : 'Note'),
        actions: [
          if (note != null)
            IconButton(
              tooltip: 'Delete',
              onPressed: () => _delete(note),
              icon: const Icon(Icons.delete_outline),
            ),
          Padding(
            padding: const EdgeInsets.only(right: Space.s),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Space.m),
        children: [
          if (note != null) ...[
            Text(
              note.bookTitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: Space.m),
          ],
          SegmentedButton<NoteType>(
            segments: [
              for (final type in NoteType.values)
                ButtonSegment(value: type, label: Text(type.label)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: Space.m),
          TextField(
            controller: _content,
            autofocus: note == null,
            minLines: 6,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: _type == NoteType.quote
                  ? 'The line worth keeping'
                  : 'What you are thinking',
            ),
          ),
          const SizedBox(height: Space.m),
          TextField(
            controller: _page,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Page (optional)'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/providers.dart';
import '../../theme/theme.dart';
import '../../widgets/note_card.dart';
import '../../widgets/states.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _search = TextEditingController();
  bool _liked = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = (q: _search.text.trim(), liked: _liked);
    final filtered = query.liked || query.q.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search quotes and thoughts',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: Space.s),
                IconButton(
                  tooltip: _liked ? 'Show all notes' : 'Show liked only',
                  isSelected: _liked,
                  onPressed: () => setState(() => _liked = !_liked),
                  icon: const Icon(Icons.favorite_border),
                  selectedIcon: const Icon(
                    Icons.favorite,
                    color: Palette.brick,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.s),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(notesProvider(query).future),
              child: AsyncView(
                value: ref.watch(notesProvider(query)),
                onRetry: () => ref.invalidate(notesProvider(query)),
                builder: (notes) => notes.isEmpty
                    ? EmptyState(
                        title: filtered ? 'Nothing matches' : 'No notes yet',
                        message: filtered
                            ? 'Try another word, or show all notes.'
                            : 'Open a book and keep a quote or a thought.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          Space.m,
                          Space.s,
                          Space.m,
                          Space.xl,
                        ),
                        itemCount: notes.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: Space.s),
                        itemBuilder: (_, i) => NoteCard(notes[i]),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

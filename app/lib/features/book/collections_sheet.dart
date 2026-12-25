import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/providers.dart';
import '../../widgets/actions.dart';
import '../../widgets/states.dart';

class CollectionsSheet extends ConsumerWidget {
  const CollectionsSheet(this.bookId, {super.key});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(bookProvider(bookId)).value?.collectionIds ?? [];
    return AsyncView(
      value: ref.watch(collectionsProvider),
      onRetry: () => ref.invalidate(collectionsProvider),
      builder: (collections) => collections.isEmpty
          ? const EmptyState(
              title: 'No collections',
              message: 'Create one in the Library first.',
            )
          : ListView(
              shrinkWrap: true,
              children: [
                for (final collection in collections)
                  CheckboxListTile(
                    title: Text(collection.name),
                    value: member.contains(collection.id),
                    onChanged: (add) => runAction(
                      context,
                      ref,
                      (api) => add!
                          ? api.addToCollection(collection.id, bookId)
                          : api.removeFromCollection(collection.id, bookId),
                    ),
                  ),
              ],
            ),
    );
  }
}

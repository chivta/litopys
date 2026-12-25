import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../widgets/states.dart';
import 'book_results.dart';

/// The books of one collection, tag or series.
class FilteredScreen extends StatelessWidget {
  const FilteredScreen(this.params, {super.key});

  final Map<String, String> params;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(params['title']!, overflow: TextOverflow.ellipsis),
    ),
    body: BookResults(
      grid: false,
      query: (
        status: null,
        q: '',
        tag: params['tag'],
        collectionId: int.tryParse(params['collectionId'] ?? ''),
        seriesId: int.tryParse(params['seriesId'] ?? ''),
        wishlist: null,
        sort: BookSort.title,
      ),
      empty: const EmptyState(
        title: 'Nothing here yet',
        message: 'Open a book to add it.',
      ),
    ),
  );
}

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

Future<void> showAddSheet(BuildContext context) async {
  final route = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, label, route) in [
            (Icons.travel_explore, context.l10n.searchCatalog, '/search'),
            (Icons.qr_code_scanner, context.l10n.scanBarcode, '/scan'),
            (Icons.edit_note, context.l10n.typeIn, '/add'),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.pop(context, route),
            ),
        ],
      ),
    ),
  );
  if (route != null && context.mounted) await context.push(route);
}

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showAddSheet(BuildContext context) async {
  final route = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, label, route) in const [
            (Icons.travel_explore, 'Search the catalog', '/search'),
            (Icons.qr_code_scanner, 'Scan a barcode', '/scan'),
            (Icons.edit_note, 'Type it in', '/add'),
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

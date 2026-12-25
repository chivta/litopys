import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api.dart';
import '../api/providers.dart';
import '../l10n/l10n.dart';
import 'format.dart';

/// Runs a write against the server, reloads the screens and reports failure.
Future<bool> runAction(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(Api api) action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final api = ref.read(apiProvider);
  final revision = ref.read(revisionProvider.notifier);
  try {
    await action(api);
    revision.bump();
    return true;
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(errorText(l10n, error))));
    return false;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Returns the trimmed text, or null when the dialog is cancelled.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String label = '',
  String initial = '',
  TextInputType? keyboard,
  int maxLines = 1,
}) => showDialog<String>(
  context: context,
  builder: (context) => _PromptDialog(
    title: title,
    label: label,
    initial: initial,
    keyboard: keyboard,
    maxLines: maxLines,
  ),
);

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.label,
    required this.initial,
    required this.keyboard,
    required this.maxLines,
  });

  final String title;
  final String label;
  final String initial;
  final TextInputType? keyboard;
  final int maxLines;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final _text = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _text.text.trim());

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _text,
      autofocus: true,
      keyboardType: widget.keyboard,
      minLines: 1,
      maxLines: widget.maxLines,
      decoration: InputDecoration(labelText: widget.label),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      FilledButton(onPressed: _submit, child: Text(context.l10n.save)),
    ],
  );
}

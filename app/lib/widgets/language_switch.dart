import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/providers.dart';
import '../l10n/l10n.dart';

class LanguageSwitch extends ConsumerWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SegmentedButton<String>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
        ButtonSegment(value: 'uk', label: Text(l10n.languageUkrainian)),
      ],
      selected: {l10n.localeName},
      onSelectionChanged: (s) =>
          ref.read(languageProvider.notifier).save(Locale(s.first)),
    );
  }
}

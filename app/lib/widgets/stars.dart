import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';

const maxStars = 5;

class Stars extends StatelessWidget {
  const Stars({super.key, required this.value, this.onChanged, this.size = 16});

  final num value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.starsSemantics(value, maxStars),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= maxStars; i++)
          _star(
            context,
            i,
            Icon(
              value >= i
                  ? Icons.star_rounded
                  : value >= i - 0.5
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: Palette.apricot,
            ),
          ),
      ],
    ),
  );

  Widget _star(BuildContext context, int star, Widget icon) => onChanged == null
      ? icon
      : IconButton(
          tooltip: context.l10n.rateStar(star),
          onPressed: () => onChanged!(star),
          icon: icon,
        );
}

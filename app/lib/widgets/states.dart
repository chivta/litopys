import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/theme.dart';
import 'dog_ear.dart';
import 'format.dart';

/// Loading, error with retry, and data, the same way on every screen.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
    this.skeleton = const SkeletonList(),
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final Widget skeleton;

  @override
  Widget build(BuildContext context) => value.when(
    skipLoadingOnReload: true,
    data: builder,
    loading: () => skeleton,
    error: (error, _) => EmptyState(
      title: context.l10n.loadFailed,
      message: errorText(context.l10n, error),
      action: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: Text(context.l10n.tryAgain),
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CustomPaint(size: Size(120, 96), painter: _ShelfPainter()),
            const SizedBox(height: Space.l),
            Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: Space.s),
            Text(
              message,
              style: text.bodyMedium?.copyWith(color: Palette.muted),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: Space.l), action!],
          ],
        ),
      ),
    );
  }
}

/// Two leaning books beside a dog-eared page.
class _ShelfPainter extends CustomPainter {
  const _ShelfPainter();

  @override
  void paint(Canvas canvas, Size size) {
    Paint fill(Color color) => Paint()..color = color;
    RRect block(double l, double t, double w, double h) =>
        RRect.fromLTRBR(l, t, l + w, t + h, const Radius.circular(4));

    canvas.drawRRect(block(10, 22, 18, 68), fill(Palette.aubergine));
    canvas.drawRRect(block(31, 34, 14, 56), fill(Palette.sage));
    final page = Path()
      ..moveTo(54, 8)
      ..lineTo(88, 8)
      ..lineTo(108, 28)
      ..lineTo(108, 90)
      ..lineTo(54, 90)
      ..close();
    canvas.drawPath(page, fill(Palette.card));
    canvas.drawPath(
      page,
      Paint()
        ..color = Palette.aubergine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final flap = Path()
      ..moveTo(88, 8)
      ..lineTo(88, 28)
      ..lineTo(108, 28)
      ..close();
    canvas.drawPath(flap, fill(Palette.apricot));
    for (var y = 44.0; y <= 72; y += 14) {
      canvas.drawRRect(block(64, y, y == 72 ? 20 : 34, 4), fill(Palette.line));
    }
    canvas.drawRRect(block(0, 90, 120, 4), fill(Palette.ink));
  }

  @override
  bool shouldRepaint(_ShelfPainter old) => false;
}

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, required this.height});

  final double? width;
  final double height;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _pulse,
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: Palette.line,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key});

  static const _rows = 6;

  @override
  Widget build(BuildContext context) => ListView.separated(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(Space.m),
    itemCount: _rows,
    separatorBuilder: (_, _) => const SizedBox(height: Space.m),
    itemBuilder: (_, _) => const Row(
      children: [
        DogEar(child: Skeleton(width: 56, height: 84)),
        SizedBox(width: Space.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(height: 20),
              SizedBox(height: Space.s),
              Skeleton(width: 120, height: 16),
            ],
          ),
        ),
      ],
    ),
  );
}

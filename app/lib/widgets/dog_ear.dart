import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// A page whose top-right corner is folded down: the folded-corner motif.
class DogEar extends StatelessWidget {
  const DogEar({
    super.key,
    required this.child,
    this.fold = 16,
    this.corner = radius,
    this.flap = Palette.apricot,
    this.folded = true,
  });

  final Widget child;
  final double fold;
  final double corner;
  final Color flap;
  final bool folded;

  @override
  Widget build(BuildContext context) {
    if (!folded) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(corner),
        child: child,
      );
    }
    return CustomPaint(
      foregroundPainter: _FlapPainter(fold, flap),
      child: ClipPath(clipper: _PageClipper(fold, corner), child: child),
    );
  }
}

class _PageClipper extends CustomClipper<Path> {
  const _PageClipper(this.fold, this.corner);

  final double fold;
  final double corner;

  @override
  Path getClip(Size size) {
    final page = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(corner)),
      );
    final cut = Path()
      ..moveTo(size.width - fold, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, fold)
      ..close();
    return Path.combine(PathOperation.difference, page, cut);
  }

  @override
  bool shouldReclip(_PageClipper old) =>
      old.fold != fold || old.corner != corner;
}

class _FlapPainter extends CustomPainter {
  const _FlapPainter(this.fold, this.color);

  final double fold;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final left = size.width - fold;
    final flap = Path()
      ..moveTo(left, 0)
      ..lineTo(size.width, fold)
      ..lineTo(left + fold * 0.2, fold)
      ..quadraticBezierTo(left, fold, left, fold * 0.8)
      ..close();
    canvas.drawShadow(flap, Palette.ink, 2, false);
    canvas.drawPath(flap, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FlapPainter old) =>
      old.fold != fold || old.color != color;
}

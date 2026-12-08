import 'package:flutter/material.dart';
import 'golden_menu.dart' show baloo, kBaloo;

// Art-menu kit: the owner's approved screen art ships as full-screen
// backgrounds; labels are drawn in code on the baked button shapes and
// invisible tap zones sit exactly on the baked buttons. Design space is
// 1376x768 (the baked art size), contain-scaled like GoldenBackdrop.

/// Stroked Baloo2 label matching the baked look (white fill, dark outline).
class ArtLabel extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  final Color strokeColor;
  final double strokeWidth;
  final TextAlign align;

  const ArtLabel(
    this.text, {
    super.key,
    this.size = 40,
    this.color = Colors.white,
    this.strokeColor = const Color(0xFF18202C),
    this.strokeWidth = 2.5,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Stack(
          children: [
            Text(
              text,
              textAlign: align,
              style: TextStyle(
                fontFamily: kBaloo,
                fontWeight: FontWeight.w800,
                fontSize: size,
                letterSpacing: 1.5,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = strokeWidth
                  ..color = strokeColor,
              ),
            ),
            Text(
              text,
              textAlign: align,
              style: baloo(size, color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Invisible tap zone placed over a baked button.
class ArtTap extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget? child;

  const ArtTap({super.key, this.onTap, this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: Colors.transparent,
        child: child,
      ),
    );
  }
}

/// One baked-art button: invisible tap zone + stroked label centered on it.
Widget artButton({
  required String label,
  required VoidCallback? onTap,
  double size = 40,
  Color color = Colors.white,
}) {
  return ArtTap(onTap: onTap, child: ArtLabel(label, size: size, color: color));
}

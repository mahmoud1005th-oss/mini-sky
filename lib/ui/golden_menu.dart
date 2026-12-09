import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// Golden menu UI kit - implements the owner's approved design spec.
// His screen art ships as full-screen backgrounds; native opaque widgets
// sit exactly on his placeholder positions.

const String kBaloo = 'Baloo2';
const Color kAmber = Color(0xFFFFC107);
const Color kAmberDark = Color(0xFFB8860B);
const Color kNavy = Color(0xFF14223A);
const Color kNavyDeep = Color(0xFF0D1626);
const Color kEdgeBlue = Color(0xFF4A6B9C);
const Color kPanelFill = Color(0xE0101A2C);

TextStyle baloo(double size, Color color, {double spacing = 1.5}) => TextStyle(
      fontFamily: kBaloo,
      fontWeight: FontWeight.w800,
      fontSize: size,
      color: color,
      letterSpacing: spacing,
    );

/// Full-bleed background art, cover-fitted.
class GoldenBackdrop extends StatelessWidget {
  final String asset;
  const GoldenBackdrop(this.asset, {super.key});

  @override
  Widget build(BuildContext context) {
    // His approved composition stays whole (contain, so no button is ever
    // cropped on a wide phone), while a blurred, darkened copy of the same
    // art fills the rest of the window so the screen never shows empty bars.
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Image.asset(asset, fit: BoxFit.cover),
          ),
          const ColoredBox(color: Color(0x99000000)),
          Image.asset(asset, fit: BoxFit.contain),
        ],
      ),
    );
  }
}

/// Scales a fixed design canvas (e.g. 1280x714) to the screen with a
/// cover transform, so design pixel coordinates land where the art has them.
class DesignCanvas extends StatelessWidget {
  final double designW;
  final double designH;
  final List<DPos> children;
  const DesignCanvas({
    super.key,
    required this.designW,
    required this.designH,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: LayoutBuilder(builder: (context, c) {
      final scale = _coverScale(c.maxWidth, c.maxHeight);
      final ox = (c.maxWidth - designW * scale) / 2;
      final oy = (c.maxHeight - designH * scale) / 2;
      return Stack(
        children: [
          for (final child in children)
            Positioned(
              left: ox + child.x * scale,
              top: oy + child.y * scale,
              width: child.w * scale,
              height: child.h * scale,
              child: child.child,
            ),
        ],
      );
      }),
    );
  }

  double _coverScale(double w, double h) {
    final s = w / designW;
    final t = h / designH;
    return s < t ? s : t; // contain, matches GoldenBackdrop
  }
}

/// One positioned child on the design canvas.
class DPos extends StatelessWidget {
  final double x, y, w, h;
  final Widget child;
  const DPos(this.x, this.y, this.w, this.h, {super.key, required this.child});

  @override
  Widget build(BuildContext context) => child;
}

/// Chamfered-corner button from his spec: dark navy with blue edge,
/// or solid amber for primary actions (JOIN / HOST / DONE).
class ChamferButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final double fontSize;
  const ChamferButton({
    super.key,
    required this.label,
    this.onTap,
    this.primary = false,
    this.fontSize = 26,
  });

  @override
  State<ChamferButton> createState() => _ChamferButtonState();
}

class _ChamferButtonState extends State<ChamferButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: widget.onTap,
      child: Opacity(
        opacity: enabled ? (_down ? 0.82 : 1.0) : 0.45,
        child: CustomPaint(
          painter: _ChamferPainter(primary: widget.primary),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  widget.label,
                  style: baloo(
                    widget.fontSize,
                    widget.primary ? kNavyDeep : kAmber,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChamferPainter extends CustomPainter {
  final bool primary;
  _ChamferPainter({required this.primary});

  @override
  void paint(Canvas canvas, Size size) {
    const cut = 14.0;
    final path = Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width - cut, 0)
      ..lineTo(size.width, cut)
      ..lineTo(size.width, size.height - cut)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(cut, size.height)
      ..lineTo(0, size.height - cut)
      ..lineTo(0, cut)
      ..close();
    final fill = Paint()
      ..color = primary ? kAmber : const Color(0xF2142238)
      ..style = PaintingStyle.fill;
    final edge = Paint()
      ..color = primary ? kAmberDark : kEdgeBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawPath(path, fill);
    canvas.drawPath(path, edge);
  }

  @override
  bool shouldRepaint(_ChamferPainter old) => old.primary != primary;
}

/// Octagonal amber arrow button (map / setting selectors).
class OctoArrow extends StatefulWidget {
  final bool pointsRight;
  final VoidCallback onTap;
  const OctoArrow({super.key, this.pointsRight = true, required this.onTap});

  @override
  State<OctoArrow> createState() => _OctoArrowState();
}

class _OctoArrowState extends State<OctoArrow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: Opacity(
        opacity: _down ? 0.75 : 1.0,
        child: CustomPaint(painter: _OctoPainter(pointsRight: widget.pointsRight)),
      ),
    );
  }
}

class _OctoPainter extends CustomPainter {
  final bool pointsRight;
  _OctoPainter({required this.pointsRight});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cut = w * 0.28;
    final oct = Path()
      ..moveTo(cut, 0)
      ..lineTo(w - cut, 0)
      ..lineTo(w, h / 2)
      ..lineTo(w - cut, h)
      ..lineTo(cut, h)
      ..lineTo(0, h / 2)
      ..close();
    canvas.drawPath(oct, Paint()..color = const Color(0xD9142238));
    canvas.drawPath(
      oct,
      Paint()
        ..color = kAmber
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final cx = w / 2, cy = h / 2, s = w * 0.22;
    final tri = Path();
    if (pointsRight) {
      tri
        ..moveTo(cx - s * 0.6, cy - s)
        ..lineTo(cx + s, cy)
        ..lineTo(cx - s * 0.6, cy + s)
        ..close();
    } else {
      tri
        ..moveTo(cx + s * 0.6, cy - s)
        ..lineTo(cx - s, cy)
        ..lineTo(cx + s * 0.6, cy + s)
        ..close();
    }
    canvas.drawPath(tri, Paint()..color = kAmber);
  }

  @override
  bool shouldRepaint(_OctoPainter old) => old.pointsRight != pointsRight;
}

/// Translucent navy panel with the blue edge from his spec.
class PanelBox extends StatelessWidget {
  final Widget child;
  const PanelBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kPanelFill,
        border: Border.all(color: kEdgeBlue, width: 2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: child,
    );
  }
}

/// Player identity card: golden bust + name + rank stars. Tappable.
class PlayerCard extends StatelessWidget {
  final String name;
  final VoidCallback? onTap;
  const PlayerCard({super.key, required this.name, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: PanelBox(
        child: Column(
          children: [
            Expanded(
              flex: 7,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Image.asset('assets/images/bust.png', fit: BoxFit.contain),
              ),
            ),
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name.toUpperCase(), style: baloo(20, kAmber)),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.star, color: kAmber, size: 18),
                      Icon(Icons.star, color: kAmber, size: 18),
                      Icon(Icons.star, color: kAmber, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: kNavy,
      content: Text('COMING SOON', style: baloo(16, kAmber)),
      duration: const Duration(seconds: 1),
    ),
  );
}

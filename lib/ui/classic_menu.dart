import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'golden_menu.dart' show baloo;

// Classic 2016-style menu kit - approved mockup D language: slanted glossy
// royal-blue buttons over dark-navy night or sunset-jungle backdrops.
// Everything drawn in code; our own original art throughout.

const Color kRoyalTop = Color(0xFF4676D6);
const Color kRoyalBottom = Color(0xFF284692);
const Color kRoyalFaceTop = Color(0xFF709EE0);
const Color kRoyalFaceBottom = Color(0xFF4870C0);
const Color kEdgeLight = Color(0xFFA5C4F6);
const Color kEdgeDark = Color(0xFF1C3068);
const Color kSlabDark = Color(0xFF0E1A3E);

/// Slanted glossy royal-blue button (hexagon, right side slightly higher,
/// lighter top face, 3D bottom slab, soft blue halo).
class SlantButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final double fontSize;
  const SlantButton({
    super.key,
    required this.label,
    this.onTap,
    this.fontSize = 26,
  });

  @override
  State<SlantButton> createState() => _SlantButtonState();
}

class _SlantButtonState extends State<SlantButton> {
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
        opacity: enabled ? (_down ? 0.8 : 1.0) : 0.45,
        child: CustomPaint(
          painter: const _SlantPainter(),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  widget.label,
                  style: baloo(widget.fontSize, Colors.white, spacing: 3).copyWith(
                    shadows: const [Shadow(offset: Offset(2, 2), color: Color(0xFF122048))],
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

class _SlantPainter extends CustomPainter {
  const _SlantPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rise = h * 0.07;
    final cham = math.min(22.0, h * 0.3);
    final pts = <Offset>[
      Offset(cham, rise),
      Offset(w - cham, 0),
      Offset(w, (h - rise) / 2),
      Offset(w - cham, h - rise),
      Offset(cham, h),
      Offset(0, (h + rise) / 2),
    ];
    final path = Path()..addPolygon(pts, true);
    // Halo glow.
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF3C6ED7).withOpacity(0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // 3D bottom slab.
    canvas.save();
    canvas.translate(0, 6);
    canvas.drawPath(path, Paint()..color = kSlabDark);
    canvas.restore();
    // Main face gradient.
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kRoyalTop, kRoyalBottom],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    // Lighter top-face strip.
    canvas.save();
    canvas.clipPath(path);
    final strip = Path()
      ..moveTo(cham + 6, 4)
      ..lineTo(w - cham - 6, 4)
      ..lineTo(w - 8, h * 0.34)
      ..lineTo(8, h * 0.34)
      ..close();
    canvas.drawPath(
      strip,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kRoyalFaceTop, kRoyalFaceBottom],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.4)),
    );
    canvas.restore();
    // Edges: bright top, dark bottom.
    final topEdge = Path()
      ..moveTo(pts[5].dx, pts[5].dy)
      ..lineTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy);
    canvas.drawPath(
      topEdge,
      Paint()
        ..color = kEdgeLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final bottomEdge = Path()
      ..moveTo(pts[2].dx, pts[2].dy)
      ..lineTo(pts[3].dx, pts[3].dy)
      ..lineTo(pts[4].dx, pts[4].dy)
      ..lineTo(pts[5].dx, pts[5].dy);
    canvas.drawPath(
      bottomEdge,
      Paint()
        ..color = kEdgeDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SlantPainter oldDelegate) => false;
}

/// Full-bleed classic backdrop. night=true: dark navy night with stars and a
/// giant faint watermark. night=false: sunset jungle with palms and a faint
/// crossed-rifles emblem behind the center.
class ClassicBackdrop extends StatelessWidget {
  final bool night;
  final String watermark;
  const ClassicBackdrop({super.key, this.night = false, this.watermark = ''});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(
        painter: night ? _NightPainter(watermark) : _SunsetPainter(),
      ),
    );
  }
}

class _NightPainter extends CustomPainter {
  final String watermark;
  _NightPainter(this.watermark);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF060916), Color(0xFF0B1736)],
        ).createShader(Offset.zero & size),
    );
    // Center glow.
    canvas.drawCircle(
      Offset(w * 0.47, h * 0.52),
      w * 0.34,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFF1E326E).withOpacity(0.55), const Color(0x001E326E)],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.47, h * 0.52), radius: w * 0.34)),
    );
    // Stars (deterministic).
    final rng = math.Random(7);
    final star = Paint()..color = Colors.white.withOpacity(0.5);
    for (var i = 0; i < 90; i++) {
      final x = rng.nextDouble() * w;
      final y = rng.nextDouble() * h * 0.42;
      final r = rng.nextBool() ? 0.8 : 1.4;
      canvas.drawCircle(Offset(x, y), r, star..color = Colors.white.withOpacity(0.25 + rng.nextDouble() * 0.4));
    }
    // Giant faint watermark along the bottom.
    if (watermark.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(text: watermark, style: baloo(84, const Color(0xFF0C142E), spacing: 8)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((w - tp.width) / 2, h - tp.height - 14));
    }
  }

  @override
  bool shouldRepaint(_NightPainter oldDelegate) => oldDelegate.watermark != watermark;
}

class _SunsetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Dusk gradient.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA05230), Color(0xFF4A2A1C)],
        ).createShader(Offset.zero & size),
    );
    // Sun glow behind center.
    canvas.drawCircle(
      Offset(w / 2, h * 0.48),
      w * 0.18,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFFEB963C).withOpacity(0.55), const Color(0x00EB963C)],
        ).createShader(Rect.fromCircle(center: Offset(w / 2, h * 0.48), radius: w * 0.18)),
    );
    // Faint emblem watermark: crossed rifles + banner.
    final ink = Paint()
      ..color = const Color(0xFF341810)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(w * 0.28, h * 0.66), Offset(w * 0.58, h * 0.38), ink);
    canvas.drawLine(Offset(w * 0.72, h * 0.66), Offset(w * 0.42, h * 0.38), ink);
    final banner = Path()
      ..moveTo(w * 0.34, h * 0.42)
      ..lineTo(w * 0.66, h * 0.42)
      ..lineTo(w * 0.62, h * 0.54)
      ..lineTo(w * 0.38, h * 0.54)
      ..close();
    canvas.drawPath(banner, Paint()..color = const Color(0xFF341810));
    // Ground strip.
    canvas.drawRect(Rect.fromLTWH(0, h * 0.925, w, h * 0.075), Paint()..color = const Color(0xFF101C10));
    // Palms.
    _palm(canvas, w * 0.07, h * 0.98, h * 0.30);
    _palm(canvas, w * 0.19, h * 1.0, h * 0.21);
    _palm(canvas, w * 0.92, h * 0.98, h * 0.28);
    _palm(canvas, w * 0.81, h * 1.0, h * 0.20);
    // Leaf clusters from the top corners.
    _leafCluster(canvas, w * 0.03, -10, h * 0.22, 1);
    _leafCluster(canvas, w * 0.16, -20, h * 0.17, 1);
    _leafCluster(canvas, w * 0.97, -8, h * 0.22, -1);
    _leafCluster(canvas, w * 0.84, -22, h * 0.16, -1);
  }

  void _palm(Canvas canvas, double cx, double cy, double s) {
    final col = Paint()..color = const Color(0xFF14220F);
    canvas.drawLine(Offset(cx, cy), Offset(cx + s * 0.1, cy - s * 1.6), col..strokeWidth = s * 0.14);
    final tx = cx + s * 0.1;
    final ty = cy - s * 1.6;
    for (var i = 0; i < 6; i++) {
      final ang = (200 + i * 28) * math.pi / 180;
      final L = s * (0.8 + 0.2 * ((i * 31) % 7) / 7);
      final ex = tx + math.cos(ang) * L;
      final ey = ty + math.sin(ang) * L * 0.55;
      final mx = tx + math.cos(ang) * L * 0.5;
      final my = ty + math.sin(ang) * L * 0.28 - s * 0.12;
      final wdt = s * 0.09;
      final px = math.cos(ang + math.pi / 2) * wdt;
      final py = math.sin(ang + math.pi / 2) * wdt;
      final leaf = Path()
        ..moveTo(tx, ty)
        ..lineTo(mx + px, my + py)
        ..lineTo(ex, ey)
        ..lineTo(mx - px, my - py)
        ..close();
      canvas.drawPath(leaf, Paint()..color = const Color(0xFF14220F));
    }
  }

  void _leafCluster(Canvas canvas, double cx, double cy, double scale, int flip) {
    for (var i = 0; i < 7; i++) {
      final ang = (-90 + (i - 3) * 26 * flip) * math.pi / 180;
      final L = scale * (0.7 + 0.3 * ((i * 37) % 10) / 10);
      final ex = cx + math.cos(ang) * L;
      final ey = cy + math.sin(ang) * L;
      final mx = cx + math.cos(ang) * L * 0.55;
      final my = cy + math.sin(ang) * L * 0.55;
      final wdt = scale * 0.16;
      final px = math.cos(ang + math.pi / 2) * wdt;
      final py = math.sin(ang + math.pi / 2) * wdt;
      final leaf = Path()
        ..moveTo(cx, cy)
        ..lineTo(mx + px, my + py)
        ..lineTo(ex, ey)
        ..lineTo(mx - px, my - py)
        ..close();
      canvas.drawPath(leaf, Paint()..color = const Color(0xFF14220F));
    }
  }

  @override
  bool shouldRepaint(_SunsetPainter oldDelegate) => false;
}

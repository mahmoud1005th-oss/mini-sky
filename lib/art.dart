import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'game.dart';

// Cartoon outline style shared by everything.
const Color kOutline = Color(0xFF20303C);
const double kStroke = 3.5;

Paint _fill(Color c) => Paint()..color = c;
Paint _line([Color c = kOutline, double w = kStroke]) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Color shade(Color c, double f) =>
    HSVColor.fromColor(c).withValue((HSVColor.fromColor(c).value * f).clamp(0.0, 1.0)).toColor();

void outlinedCircle(Canvas c, Offset p, double r, Color col,
    {double w = kStroke}) {
  c.drawCircle(p, r, _fill(col));
  c.drawCircle(p, r, _line(kOutline, w));
}

void outlinedRRect(Canvas c, Rect r, double rad, Color col,
    {double w = kStroke}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(rad));
  c.drawRRect(rr, _fill(col));
  c.drawRRect(rr, _line(kOutline, w));
}

// ---------------- Background ----------------
void drawBackground(Canvas canvas, Size size, Offset cam, List<Offset> clouds) {
  final sky = Paint()
    ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3E9BE0), Color(0xFF9FD4F5), Color(0xFFE8F6FF)])
        .createShader(Rect.fromLTWH(0, 0, size.width, size.height));
  canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), sky);

  // sun with rays
  final sun = Offset(2600 - cam.dx * 0.1, 150 - cam.dy * 0.1);
  final ray = Paint()
    ..color = const Color(0xFFFFF176)
    ..strokeWidth = 5
    ..strokeCap = StrokeCap.round;
  for (int i = 0; i < 8; i++) {
    final a = i * math.pi / 4 + 0.3;
    canvas.drawLine(sun + Offset(math.cos(a), math.sin(a)) * 62,
        sun + Offset(math.cos(a), math.sin(a)) * 82, ray);
  }
  outlinedCircle(canvas, sun, 52, const Color(0xFFFFEE58));

  // puffy outlined clouds
  for (final cl in clouds) {
    final pos = Offset(cl.dx - cam.dx * 0.3, cl.dy - cam.dy * 0.3);
    _cloud(canvas, pos, 1.0);
  }

  // far hills
  final far = Paint()..color = const Color(0xFF7CBF8E);
  for (int i = -1; i < 7; i++) {
    final hx = i * 700.0 - (cam.dx * 0.5 % 700);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(hx + 350, kMapH - 240 - cam.dy * 0.5),
            width: 800,
            height: 460),
        far);
  }
  // near hills
  final near = Paint()..color = const Color(0xFF5FAE77);
  for (int i = -1; i < 8; i++) {
    final hx = i * 550.0 - (cam.dx * 0.68 % 550);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(hx + 275, kMapH - 150 - cam.dy * 0.68),
            width: 620,
            height: 340),
        near);
  }
}

void _cloud(Canvas c, Offset pos, double s) {
  final puffs = [
    const Offset(-58, 6), const Offset(0, -14), const Offset(58, 4),
    const Offset(-20, 10), const Offset(28, 12),
  ];
  final radii = [30.0, 40.0, 32.0, 30.0, 28.0];
  // outline pass (bigger dark circles behind)
  for (int i = 0; i < puffs.length; i++) {
    c.drawCircle(pos + puffs[i] * s, radii[i] * s + 3, _fill(kOutline));
  }
  for (int i = 0; i < puffs.length; i++) {
    c.drawCircle(pos + puffs[i] * s, radii[i] * s, _fill(Colors.white));
  }
}

// ---------------- Platforms ----------------
void drawPlatforms(Canvas canvas, List<Rect> platforms) {
  for (final r in platforms) {
    final isGround = r.height > 100 && r.width > 300;
    final isWall = r.width <= 40;
    if (isWall) {
      outlinedRRect(canvas, r, 4, const Color(0xFF8D9AA5));
      _bricks(canvas, r);
      continue;
    }
    // dirt body
    outlinedRRect(canvas, r, isGround ? 4 : 10, const Color(0xFF9C6B4F));
    // dirt speckles (deterministic, no flicker)
    final rnd = math.Random(r.left.toInt() * 31 + r.top.toInt() * 7 + r.width.toInt());
    final n = (r.width * r.height / 2600).round().clamp(4, 90);
    for (int i = 0; i < n; i++) {
      final dx = r.left + 10 + rnd.nextDouble() * (r.width - 20);
      final dy = r.top + 18 + rnd.nextDouble() * (r.height - 26);
      final rr = 2.0 + rnd.nextDouble() * 3.5;
      canvas.drawCircle(
          Offset(dx, dy),
          rr,
          _fill(rnd.nextBool()
              ? const Color(0xFF8A5A40)
              : const Color(0xFFAD7B5C)));
    }
    // grass cap
    final grass = Rect.fromLTWH(r.left - 2, r.top - 6, r.width + 4, 18);
    outlinedRRect(canvas, grass, 8, const Color(0xFF58B368));
    // grass blades
    final blade = Paint()
      ..color = const Color(0xFF469A55)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (double x = r.left + 12; x < r.right - 8; x += 26) {
      canvas.drawLine(Offset(x, r.top + 2), Offset(x - 3, r.top - 7), blade);
      canvas.drawLine(Offset(x + 7, r.top + 2), Offset(x + 10, r.top - 6), blade);
    }
  }
}

void _bricks(Canvas c, Rect r) {
  final p = Paint()
    ..color = const Color(0xFF7A8894)
    ..strokeWidth = 2;
  for (double y = r.top + 26; y < r.bottom; y += 30) {
    c.drawLine(Offset(r.left + 3, y), Offset(r.right - 3, y), p);
  }
}

// jungle trees behind the action (world coords, drawn before platforms)
void drawTrees(Canvas canvas, List<Offset> trees, Offset cam) {
  for (final t in trees) {
    final pos = t;
    // trunk
    outlinedRRect(
        canvas, Rect.fromLTWH(pos.dx - 9, pos.dy - 90, 18, 90), 6,
        const Color(0xFF8D5A3B));
    // canopy: three outlined circles
    outlinedCircle(canvas, pos + const Offset(-28, -105), 34, const Color(0xFF3E8E51));
    outlinedCircle(canvas, pos + const Offset(28, -105), 34, const Color(0xFF3E8E51));
    outlinedCircle(canvas, pos + const Offset(0, -135), 40, const Color(0xFF4CA55F));
    // fruit dots
    canvas.drawCircle(pos + const Offset(-18, -120), 5, _fill(const Color(0xFFFF5252)));
    canvas.drawCircle(pos + const Offset(20, -132), 5, _fill(const Color(0xFFFF5252)));
  }
}

// ---------------- Fighter (cartoon, thick outlines, face) ----------------
void drawFighter(Canvas c, Offset pos, int facing, double aim, bool thrusting,
    double walk, Color suit, double flash, double timeSec) {
  final suitDark = shade(suit, 0.72);
  final suitLight = shade(suit, 1.18);
  const skin = Color(0xFFFFCC90);
  const skinDark = Color(0xFFE8A96B);

  c.save();
  c.translate(pos.dx, pos.dy);

  // ---- jetpack (behind everything) ----
  final jpX = facing > 0 ? -30.0 : 6.0;
  outlinedRRect(c, Rect.fromLTWH(jpX, -20, 24, 40), 7, const Color(0xFF78909C));
  // tank stripe
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(jpX + 5, -14, 14, 12),
          const Radius.circular(4)),
      _fill(const Color(0xFF4FC3F7)));
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(jpX + 5, -14, 14, 12),
          const Radius.circular(4)),
      _line(kOutline, 2.5));
  // nozzle
  outlinedRRect(c, Rect.fromLTWH(jpX + 6, 20, 12, 8), 3, const Color(0xFF546E7A),
      w: 2.5);
  // flame when thrusting
  if (thrusting) {
    final flick = math.sin(timeSec * 40) * 4;
    final fx = jpX + 12;
    final flame = Path()
      ..moveTo(fx - 7, 28)
      ..quadraticBezierTo(fx - 12, 44 + flick, fx, 58 + flick)
      ..quadraticBezierTo(fx + 12, 44 + flick, fx + 7, 28)
      ..close();
    c.drawPath(flame, _fill(const Color(0xFFFF7043)));
    c.drawPath(flame, _line(kOutline, 2.5));
    final inner = Path()
      ..moveTo(fx - 4, 28)
      ..quadraticBezierTo(fx - 7, 40 + flick, fx, 48 + flick)
      ..quadraticBezierTo(fx + 7, 40 + flick, fx + 4, 28)
      ..close();
    c.drawPath(inner, _fill(const Color(0xFFFFEE58)));
  }

  // ---- legs + boots ----
  final swing = math.sin(walk) * 9;
  final airTuck = thrusting ? 6.0 : 0.0;
  for (final side in [-1, 1]) {
    final lx = side * 8.0 + (side < 0 ? swing : -swing) * 0.5;
    final ly = 14.0 + (side < 0 ? -swing : swing).abs() * 0.3 - airTuck;
    outlinedRRect(c, Rect.fromLTWH(lx - 6, ly, 12, 16), 5, suitDark, w: 3);
    // boot
    outlinedRRect(c, Rect.fromLTWH(lx - 7, ly + 14, 15, 9), 4,
        const Color(0xFF4E342E), w: 3);
  }

  // ---- far arm (behind body) ----
  final a = Offset(math.cos(aim), math.sin(aim));
  final shoulder = Offset(6.0 * facing, -8);
  final hand = shoulder + a * 30;
  c.drawLine(
      Offset(-6.0 * facing, -8),
      hand - a * 12,
      Paint()
        ..color = suitDark
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round);

  // ---- body: vest + belt ----
  outlinedRRect(c, Rect.fromLTWH(-17, -16, 34, 34), 11, suit);
  // vest shading
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-17, -16, 14, 34),
          const Radius.circular(11)),
      _fill(suitLight.withOpacity(0.55)));
  // belt
  outlinedRRect(c, Rect.fromLTWH(-17, 8, 34, 8), 4, const Color(0xFF37474F),
      w: 2.5);
  c.drawRect(Rect.fromLTWH(-4, 9, 8, 6), _fill(const Color(0xFFFFD54F)));
  c.drawRect(Rect.fromLTWH(-4, 9, 8, 6), _line(kOutline, 2));

  // ---- head + face ----
  const headC = Offset(0, -30);
  outlinedCircle(c, headC, 16, skin);
  // eyes (look toward aim)
  final lookX = (a.dx * 2.2).clamp(-2.5, 2.5);
  final lookY = (a.dy * 1.6).clamp(-2.0, 2.0);
  for (final ex in [-6.0, 6.0]) {
    outlinedCircle(c, headC + Offset(ex, -2), 4.6, Colors.white, w: 2.2);
    c.drawCircle(headC + Offset(ex + lookX, -2 + lookY), 2.2,
        _fill(const Color(0xFF263238)));
  }
  // eyebrows
  final brow = Paint()
    ..color = const Color(0xFF4E342E)
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round;
  c.drawLine(headC + Offset(-9, -9.5), headC + Offset(-3, -10.5), brow);
  c.drawLine(headC + Offset(3, -10.5), headC + Offset(9, -9.5), brow);
  // smile
  final mouth = Path()
    ..moveTo(headC.dx - 4, headC.dy + 6)
    ..quadraticBezierTo(
        headC.dx + 1, headC.dy + 10, headC.dx + 6, headC.dy + 5);
  c.drawPath(
      mouth,
      Paint()
        ..color = const Color(0xFF8D4A2B)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke);
  // cheek blush
  c.drawCircle(headC + Offset(-10, 3), 2.6, _fill(skinDark.withOpacity(0.8)));
  // helmet cap over the top of the head
  final helmet = Path()
    ..moveTo(headC.dx - 16.5, headC.dy - 2)
    ..arcTo(Rect.fromCircle(center: headC, radius: 16.5), math.pi, math.pi, false)
    ..close();
  c.drawPath(helmet, _fill(suitDark));
  c.drawPath(helmet, _line(kOutline, 3));
  // helmet brim
  outlinedRRect(
      c,
      Rect.fromLTWH(headC.dx - 18, headC.dy - 5, 36, 6),
      3,
      suitDark,
      w: 2.5);
  // helmet badge
  c.drawCircle(headC + Offset(0, -12), 3, _fill(const Color(0xFFFFD54F)));
  c.drawCircle(headC + Offset(0, -12), 3, _line(kOutline, 2));

  // ---- near arm + gun ----
  c.drawLine(
      shoulder,
      hand,
      Paint()
        ..color = suit
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round);
  outlinedCircle(c, hand, 6, skin, w: 2.5);
  // gun along aim
  final grip = hand - a * 4;
  final muzzle = hand + a * 22;
  c.drawLine(
      grip,
      muzzle,
      Paint()
        ..color = kOutline
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round);
  c.drawLine(
      grip,
      muzzle - a * 3,
      Paint()
        ..color = const Color(0xFF546E7A)
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round);
  // muzzle ring
  c.drawCircle(muzzle, 4, _fill(kOutline));

  if (flash > 0) {
    c.drawCircle(
        Offset.zero,
        42,
        Paint()
          ..color = Colors.red.withOpacity((flash / 0.15) * 0.55)
          ..blendMode = BlendMode.srcATop);
  }
  c.restore();
}

void drawKillZone(Canvas canvas) {
  final kz = Paint()
    ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.red.withOpacity(0.0), Colors.red.withOpacity(0.5)])
        .createShader(Rect.fromLTWH(0, kMapH - 130, kMapW, 200));
  canvas.drawRect(Rect.fromLTWH(0, kMapH - 130, kMapW, 200), kz);
  // spikes
  final spike = Path();
  for (double x = 0; x < kMapW; x += 60) {
    spike.moveTo(x, kMapH);
    spike.lineTo(x + 30, kMapH - 46);
    spike.lineTo(x + 60, kMapH);
  }
  canvas.drawPath(spike, _fill(const Color(0xFFB71C1C)));
  canvas.drawPath(spike, _line(kOutline, 2.5));
}

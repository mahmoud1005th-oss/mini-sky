import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'game.dart';
import 'art.dart';

class GamePainter extends CustomPainter {
  final Game g;
  GamePainter(this.g, Listenable repaint) : super(repaint: repaint);

  void _text(Canvas c, String s, Offset at, double size, Color col,
      {bool bold = false, bool rtl = false}) {
    final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                color: col,
                fontSize: size,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                shadows: const [Shadow(color: Colors.black45, blurRadius: 3)])),
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr)
      ..layout();
    tp.paint(c, at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cam = Offset(g.camX, g.camY);

    drawBackground(canvas, size, cam, g.clouds);

    canvas.save();
    canvas.translate(-cam.dx, -cam.dy);

    drawTrees(canvas, g.trees, cam);
    drawKillZone(canvas);
    drawPlatforms(canvas, g.platforms);

    // bot (orange suit)
    if (!g.bot.dead) {
      final bFacing = g.bot.dir > 0 ? 1 : -1;
      drawFighter(canvas, g.bot.pos, bFacing, bFacing > 0 ? 0.0 : math.pi,
          false, g.bot.pos.dx * 0.06, const Color(0xFFFF7043), g.bot.flash,
          g.time);
    }

    // player (teal suit)
    final p = g.player;
    if (!p.dead) {
      drawFighter(canvas, p.pos, p.facing, p.aim, p.thrusting, p.walkPhase,
          const Color(0xFF26A69A), 0, g.time);
      if (p.muzzle > 0) {
        final tip = g.gunTip();
        canvas.drawCircle(
            tip, 15, Paint()..color = const Color(0xFFFFF176).withOpacity(0.9));
        canvas.drawCircle(
            tip, 8, Paint()..color = Colors.white.withOpacity(0.9));
      }
      // aim dashed line
      if (g.rActive && g.rVal.distance > 0.25) {
        final tip = g.gunTip();
        final dir = Offset(math.cos(p.aim), math.sin(p.aim));
        final dashPaint = Paint()
          ..color = Colors.red.withOpacity(0.75)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        for (double d = 24; d < 280; d += 26) {
          canvas.drawLine(tip + dir * d, tip + dir * (d + 13), dashPaint);
        }
      }
    }

    // bullets
    final bp = Paint()
      ..color = const Color(0xFFFFEB3B)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final bpOut = Paint()
      ..color = kOutline
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    for (final b in g.bullets) {
      canvas.drawLine(b.p - b.v * 0.012, b.p, bpOut);
      canvas.drawLine(b.p - b.v * 0.012, b.p, bp);
    }

    // particles
    for (final pt in g.particles) {
      final a = (pt.life / pt.max).clamp(0.0, 1.0);
      canvas.drawCircle(pt.p, pt.size * a, Paint()..color = pt.c.withOpacity(a));
    }

    // damage numbers
    for (final t in g.texts) {
      _text(canvas, t.t, t.p, 22, Colors.white, bold: true);
    }

    canvas.restore();

    _drawHud(canvas, size);
    _drawControls(canvas, size);
  }

  void _drawHud(Canvas c, Size s) {
    final p = g.player;
    // health bar
    _text(c, 'الصحة', Offset(s.width - 60, 12), 15, Colors.white, rtl: true);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s.width - 220, 12, 140, 14), const Radius.circular(7)),
        Paint()..color = Colors.black38);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s.width - 220, 12, 140, 14), const Radius.circular(7)),
        Paint()..color = const Color(0xFF66BB6A));
    // fuel bar (blue)
    _text(c, 'الوقود', Offset(s.width - 60, 34), 15, Colors.white, rtl: true);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s.width - 220, 34, 140, 14), const Radius.circular(7)),
        Paint()..color = Colors.black38);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s.width - 220, 34, 140 * (p.fuel / kFuelMax), 14),
            const Radius.circular(7)),
        Paint()..color = const Color(0xFF29B6F6));

    // timer top center
    final t = g.time.toInt();
    final mm = (t ~/ 60).toString().padLeft(2, '0');
    final ss = (t % 60).toString().padLeft(2, '0');
    _text(c, '$mm:$ss', Offset(s.width / 2 - 26, 10), 22, Colors.white,
        bold: true);

    // kills + weapon + infinite ammo
    _text(c, 'القتل: ${g.kills}', const Offset(16, 12), 20,
        const Color(0xFF69F0AE),
        bold: true, rtl: true);
    c.save();
    c.translate(24, 56);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 26, 8), const Radius.circular(3)),
        Paint()..color = const Color(0xFF263238));
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 6, 8, 12), const Radius.circular(2)),
        Paint()..color = const Color(0xFF263238));
    c.restore();
    _text(c, '∞', const Offset(58, 48), 26, Colors.white, bold: true);

    // fps
    _text(c, '${g.fps.round()} fps', Offset(s.width / 2 - 20, s.height - 18),
        12, Colors.white54);

    if (g.hintTimer > 0) {
      _text(
          c,
          'العصا الشمال: حركة وطيران (لفوق)  •  العصا اليمين: تصويب  •  الزر الأحمر: نار',
          Offset(s.width / 2 - 330, s.height - 52),
          17,
          Colors.white,
          rtl: true);
    }

    if (g.soonMsg > 0) {
      final r = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(s.width / 2, s.height * 0.3),
              width: 260,
              height: 52),
          const Radius.circular(12));
      c.drawRRect(r, Paint()..color = Colors.black87);
      _text(c, 'قريباً في المرحلة ٢',
          Offset(s.width / 2 - 95, s.height * 0.3 - 14), 19, Colors.white,
          rtl: true);
    }

    if (p.dead) {
      c.drawRect(Rect.fromLTWH(0, 0, s.width, s.height),
          Paint()..color = Colors.black.withOpacity(0.55));
      _text(c, 'سقطت خارج الخريطة!',
          Offset(s.width / 2 - 130, s.height * 0.35), 30, Colors.white,
          bold: true, rtl: true);
      final n = p.respawn.ceil().clamp(1, 3);
      _text(c, 'رجوع خلال $n...', Offset(s.width / 2 - 70, s.height * 0.35 + 48),
          22, const Color(0xFFFFCC80), rtl: true);
    }
  }

  void _drawControls(Canvas c, Size s) {
    final lBase = Offset(120, s.height - 120);
    final rBase = Offset(s.width - 120, s.height - 120);
    final fireC = Offset(s.width - 250, s.height - 150);
    final grenC = Offset(s.width - 235, s.height - 260);
    final melC = Offset(s.width - 130, s.height - 265);
    g.lBase = lBase;
    g.rBase = rBase;
    g.fireBtn = fireC;
    g.grenBtn = grenC;
    g.melBtn = melC;

    void stick(Offset base, Offset val, bool active, Color col) {
      c.drawCircle(base, 72, Paint()..color = Colors.black26);
      c.drawCircle(
          base,
          72,
          Paint()
            ..color = Colors.white24
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      final knob = base + val * 44;
      outlinedCircle(c, knob, 32, col.withOpacity(active ? 0.95 : 0.6), w: 2.5);
    }

    stick(lBase, g.lVal, g.lActive, const Color(0xFF26A69A));
    stick(rBase, g.rVal, g.rActive, const Color(0xFFEF5350));

    // fire button
    outlinedCircle(c, fireC, 42, Colors.red.withOpacity(0.9), w: 3);
    c.drawCircle(fireC, 13, Paint()..color = Colors.white);
    c.drawCircle(
        fireC,
        13,
        Paint()
          ..color = kOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);

    // greyed grenade + melee
    outlinedCircle(c, grenC, 30, Colors.blueGrey.withOpacity(0.55), w: 2.5);
    _text(c, 'ق', grenC + const Offset(-8, -14), 20, Colors.white70, rtl: true);
    outlinedCircle(c, melC, 30, Colors.blueGrey.withOpacity(0.55), w: 2.5);
    _text(c, 'يد', melC + const Offset(-12, -12), 17, Colors.white70,
        rtl: true);
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

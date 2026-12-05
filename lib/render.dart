import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'game.dart';

class GamePainter extends CustomPainter {
  final Game g;
  GamePainter(this.g, Listenable repaint) : super(repaint: repaint);

  void _text(Canvas c, String s, Offset at, double size, Color col,
      {bool bold = false, bool rtl = false, TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                color: col,
                fontSize: size,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        textAlign: align)
      ..layout();
    tp.paint(c, at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cam = Offset(g.camX, g.camY);

    // --- sky ---
    final sky = Paint()
      ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF7EC8F7), Color(0xFFD9F0FF)])
          .createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), sky);

    // sun (parallax 0.1)
    final sun = Offset(2600 - cam.dx * 0.1, 160 - cam.dy * 0.1);
    canvas.drawCircle(sun, 70, Paint()..color = const Color(0xFFFFF59D));
    canvas.drawCircle(
        sun,
        55,
        Paint()
          ..color = const Color(0xFFFFEE58)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));

    // clouds (parallax 0.3)
    final cp = Paint()..color = Colors.white.withOpacity(0.9);
    for (final cl in g.clouds) {
      final pos = Offset(cl.dx - cam.dx * 0.3, cl.dy - cam.dy * 0.3);
      canvas.drawOval(Rect.fromCenter(center: pos, width: 220, height: 60), cp);
      canvas.drawOval(
          Rect.fromCenter(center: pos + const Offset(60, -20), width: 140, height: 55),
          cp);
      canvas.drawOval(
          Rect.fromCenter(center: pos + const Offset(-70, -10), width: 120, height: 45),
          cp);
    }

    // distant hills (parallax 0.55)
    final hp = Paint()..color = const Color(0xFFA5D6A7);
    for (int i = 0; i < 6; i++) {
      final hx = i * 700.0 - cam.dx * 0.55 % 700;
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(hx + 350, kMapH - 260 - cam.dy * 0.55),
              width: 800,
              height: 500),
          hp);
    }

    canvas.save();
    canvas.translate(-cam.dx, -cam.dy);

    // kill zone glow
    final kz = Paint()
      ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.red.withOpacity(0.0),
                Colors.red.withOpacity(0.45)
              ])
          .createShader(Rect.fromLTWH(0, kMapH - 120, kMapW, 200));
    canvas.drawRect(Rect.fromLTWH(0, kMapH - 120, kMapW, 200), kz);

    // platforms
    for (final r in g.platforms) {
      final isGround = r.height > 100 && r.width > 300;
      final body = Paint()
        ..color = isGround ? const Color(0xFF8D6E63) : const Color(0xFF90A4AE);
      final rr = RRect.fromRectAndRadius(r, Radius.circular(isGround ? 0 : 10));
      canvas.drawRRect(rr, body);
      final top = Paint()
        ..color = isGround ? const Color(0xFF66BB6A) : const Color(0xFFCFD8DC);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(r.left, r.top, r.width, 12),
              Radius.circular(isGround ? 0 : 8)),
          top);
    }

    // bot
    if (!g.bot.dead) {
      _drawFighter(canvas, g.bot.pos, 1, 0, false, 0,
          const Color(0xFFFF7043), g.bot.flash);
    }

    // player
    final p = g.player;
    if (!p.dead) {
      _drawFighter(canvas, p.pos, p.facing, p.aim, p.thrusting, p.walkPhase,
          const Color(0xFF26A69A), 0);
      // muzzle flash
      if (p.muzzle > 0) {
        canvas.drawCircle(g.gunTip(), 14,
            Paint()..color = const Color(0xFFFFF176).withOpacity(0.9));
      }
      // aim dashed line
      if (g.rActive && g.rVal.distance > 0.25) {
        final tip = g.gunTip();
        final dir = Offset(math.cos(p.aim), math.sin(p.aim));
        final dashPaint = Paint()
          ..color = Colors.red.withOpacity(0.7)
          ..strokeWidth = 3;
        for (double d = 20; d < 260; d += 26) {
          canvas.drawLine(tip + dir * d, tip + dir * (d + 12), dashPaint);
        }
      }
    }

    // bullets
    final bp = Paint()
      ..color = const Color(0xFFFFEB3B)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final b in g.bullets) {
      canvas.drawLine(b.p - b.v * 0.012, b.p, bp);
    }

    // particles
    for (final pt in g.particles) {
      final a = (pt.life / pt.max).clamp(0.0, 1.0);
      canvas.drawCircle(
          pt.p, pt.size * a, Paint()..color = pt.c.withOpacity(a));
    }

    // damage numbers
    for (final t in g.texts) {
      _text(canvas, t.t, t.p, 22, Colors.white, bold: true);
    }

    canvas.restore();

    _drawHud(canvas, size);
    _drawControls(canvas, size);
  }

  // Faceless fighter: helmet with visor stripe, body, hands, legs, jetpack.
  void _drawFighter(Canvas c, Offset pos, int facing, double aim,
      bool thrusting, double walk, Color suit, double flash) {
    c.save();
    c.translate(pos.dx, pos.dy);

    // jetpack (behind body)
    final jpPaint = Paint()..color = const Color(0xFF546E7A);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(facing > 0 ? -26 : 8, -16, 18, 34),
            const Radius.circular(5)),
        jpPaint);
    c.drawRect(
        Rect.fromLTWH(facing > 0 ? -23 : 11, 18, 12, 6),
        Paint()..color = const Color(0xFF37474F));

    // legs
    final legSwing = math.sin(walk) * 10;
    final legPaint = Paint()..color = const Color(0xFF37474F);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(-12 + legSwing * 0.4, 16, 10, 16),
            const Radius.circular(4)),
        legPaint);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(2 - legSwing * 0.4, 16, 10, 16),
            const Radius.circular(4)),
        legPaint);

    // body
    final bodyPaint = Paint()..color = suit;
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-16, -14, 32, 34),
            const Radius.circular(10)),
        bodyPaint);

    // head: helmet + visor stripe, no face
    c.drawCircle(const Offset(0, -26), 14, Paint()..color = suit);
    c.drawArc(Rect.fromCircle(center: const Offset(0, -26), radius: 14),
        math.pi, math.pi, true, Paint()..color = const Color(0xFF455A64));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(facing > 0 ? 2 : -12, -30, 10, 7),
            const Radius.circular(3)),
        Paint()..color = const Color(0xFFB3E5FC));

    // arms + gun toward aim
    final a = Offset(math.cos(aim), math.sin(aim));
    final shoulder = Offset(10.0 * facing, -10);
    final hand = shoulder + a * 26;
    c.drawLine(
        shoulder,
        hand,
        Paint()
          ..color = suit
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round);
    c.drawLine(
        hand - a * 6,
        hand + a * 16,
        Paint()
          ..color = const Color(0xFF263238)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round);
    c.drawCircle(hand, 6, Paint()..color = const Color(0xFFFFCC80));

    if (flash > 0) {
      c.drawCircle(
          Offset.zero,
          40,
          Paint()
            ..color = Colors.red.withOpacity((flash / 0.15) * 0.6)
            ..blendMode = BlendMode.srcATop);
    }
    c.restore();
  }

  void _drawHud(Canvas c, Size s) {
    final p = g.player;
    // health bar
    _text(c, 'الصحة', Offset(s.width - 60, 12), 15, Colors.white, rtl: true);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(s.width - 220, 12, 140, 14),
            const Radius.circular(7)),
        Paint()..color = Colors.black38);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(s.width - 220, 12, 140, 14),
            const Radius.circular(7)),
        Paint()..color = const Color(0xFF66BB6A));
    // fuel bar (blue)
    _text(c, 'الوقود', Offset(s.width - 60, 34), 15, Colors.white, rtl: true);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(s.width - 220, 34, 140, 14),
            const Radius.circular(7)),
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

    // kills top left (green) + weapon + infinite ammo
    _text(c, 'القتل: ${g.kills}', const Offset(16, 12), 20,
        const Color(0xFF69F0AE),
        bold: true, rtl: true);
    // pistol icon
    c.save();
    c.translate(24, 56);
    c.drawRect(const Rect.fromLTWH(0, 0, 26, 8),
        Paint()..color = const Color(0xFF263238));
    c.drawRect(const Rect.fromLTWH(4, 6, 8, 12),
        Paint()..color = const Color(0xFF263238));
    c.restore();
    _text(c, '∞', const Offset(58, 48), 26, Colors.white, bold: true);

    // fps (small, bottom center)
    _text(c, '${g.fps.round()} fps', Offset(s.width / 2 - 20, s.height - 18),
        12, Colors.white54);

    // hint at start
    if (g.hintTimer > 0) {
      _text(
          c,
          'العصا الشمال: حركة وطيران (لفوق)  •  العصا اليمين: تصويب  •  الزر الأحمر: نار',
          Offset(s.width / 2 - 330, s.height - 52),
          17,
          Colors.white,
          rtl: true);
    }

    // "soon" popup for greyed buttons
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

    // death overlay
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
      c.drawCircle(knob, 32, Paint()..color = col.withOpacity(active ? 0.95 : 0.55));
    }

    stick(lBase, g.lVal, g.lActive, const Color(0xFF26A69A));
    stick(rBase, g.rVal, g.rActive, const Color(0xFFEF5350));

    // fire button
    c.drawCircle(fireC, 42, Paint()..color = Colors.red.withOpacity(0.85));
    c.drawCircle(
        fireC,
        42,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    c.drawCircle(fireC, 12, Paint()..color = Colors.white);

    // greyed grenade + melee
    c.drawCircle(grenC, 30, Paint()..color = Colors.blueGrey.withOpacity(0.5));
    _text(c, 'ق', grenC + const Offset(-8, -14), 20, Colors.white70, rtl: true);
    c.drawCircle(melC, 30, Paint()..color = Colors.blueGrey.withOpacity(0.5));
    _text(c, 'يد', melC + const Offset(-12, -12), 17, Colors.white70,
        rtl: true);
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

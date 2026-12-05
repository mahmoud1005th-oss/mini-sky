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

    drawBackground(canvas, size, cam, g.cloudsBg);

    canvas.save();
    canvas.translate(-cam.dx, -cam.dy);

    drawTrees(canvas, g.trees, cam);
    drawKillZone(canvas);
    drawPlatforms(canvas, g.platforms);

    // pickups
    for (final pk in g.pickups) {
      if (pk.taken) continue;
      _drawPickup(canvas, pk);
    }

    // gas clouds (under fighters)
    for (final gc in g.clouds) {
      final fade = (gc.life / 4.0).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = const Color(0xFF29B6F6).withOpacity(0.30 * fade + 0.12);
      for (int i = 0; i < 5; i++) {
        final a = i * 1.256 + gc.life;
        canvas.drawCircle(
            gc.p +
                Offset(math.cos(a) * gc.r * 0.45, math.sin(a) * gc.r * 0.3),
            gc.r * 0.55,
            paint);
      }
      canvas.drawCircle(
          gc.p,
          gc.r,
          Paint()
            ..color = const Color(0xFF0288D1).withOpacity(0.10 * fade + 0.05));
    }

    // grenades
    for (final gr in g.grenades) {
      if (gr.kind == GrenadeKind.gas) {
        outlinedCircle(canvas, gr.p, 9, const Color(0xFF29B6F6), w: 2.5);
        canvas.drawCircle(
            gr.p + const Offset(-2, -2), 3, Paint()..color = Colors.white70);
      } else {
        outlinedCircle(canvas, gr.p, 9, const Color(0xFF455A64), w: 2.5);
        // spark
        canvas.drawCircle(gr.p + const Offset(4, -8), 3.5,
            Paint()..color = const Color(0xFFFFD54F));
      }
    }

    // bot (orange suit)
    if (!g.bot.dead) {
      final bFacing = math.cos(g.bot.aimAng) >= 0 ? 1 : -1;
      drawFighter(canvas, g.bot.pos, bFacing, g.bot.aimAng, false,
          g.bot.pos.dx * 0.06, const Color(0xFFFF7043), g.bot.flash, g.time);
    }

    // player (teal suit)
    final p = g.player;
    if (!p.dead) {
      drawFighter(canvas, p.pos, p.facing, p.aim, p.thrusting, p.walkPhase,
          const Color(0xFF26A69A), p.flash, g.time);
      // melee swing arc
      if (g.meleeTimer > 0) {
        final prog = 1 - g.meleeTimer / 0.18;
        final a0 = p.aim - 1.1 + prog * 1.6;
        final arcP = Paint()
          ..color = Colors.white.withOpacity(0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(Rect.fromCircle(center: p.pos, radius: 62), a0, 0.9,
            false, arcP);
      }
      if (p.muzzle > 0) {
        final tip = g.gunTip();
        canvas.drawCircle(
            tip, 15, Paint()..color = const Color(0xFFFFF176).withOpacity(0.9));
        canvas.drawCircle(
            tip, 8, Paint()..color = Colors.white.withOpacity(0.9));
      }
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
    for (final b in g.bullets) {
      if (!b.active) continue;
      final out = Paint()
        ..color = kOutline
        ..strokeWidth = b.width + 3
        ..strokeCap = StrokeCap.round;
      final core = Paint()
        ..color = b.color
        ..strokeWidth = b.width
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(b.p - b.v * 0.012, b.p, out);
      canvas.drawLine(b.p - b.v * 0.012, b.p, core);
    }

    // particles
    for (final pt in g.particles) {
      if (!pt.active) continue;
      final a = (pt.life / pt.max).clamp(0.0, 1.0);
      canvas.drawCircle(pt.p, pt.size * a, Paint()..color = pt.c.withOpacity(a));
    }

    for (final t in g.texts) {
      _text(canvas, t.t, t.p, 22, Colors.white, bold: true);
    }

    canvas.restore();

    _drawHud(canvas, size);
    _drawControls(canvas, size);
  }

  void _drawPickup(Canvas c, Pickup pk) {
    final bob = math.sin(g.time * 3 + pk.pos.dx) * 6;
    final pos = pk.pos + Offset(0, bob - 20);
    final def = kWeapons[pk.kind]!;
    // glow
    c.drawCircle(
        pos,
        26 + math.sin(g.time * 3) * 3,
        Paint()
          ..color = def.color.withOpacity(0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    outlinedCircle(c, pos, 20, const Color(0xFF37474F), w: 3);
    // weapon glyph: colored gun shape
    c.save();
    c.translate(pos.dx, pos.dy);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-11, -4, 22, 7), const Radius.circular(3)),
        Paint()..color = def.color);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-11, -4, 22, 7), const Radius.circular(3)),
        Paint()
          ..color = kOutline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-6, 2, 7, 8), const Radius.circular(2)),
        Paint()..color = def.color);
    c.restore();
    _text(c, def.nameAr, pos + const Offset(-18, 24), 13, Colors.white,
        bold: true, rtl: true);
  }

  void _bar(Canvas c, Rect r, double frac, Color col) {
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(7)),
        Paint()..color = Colors.black38);
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(r.left, r.top, r.width * frac.clamp(0.0, 1.0),
                r.height),
            const Radius.circular(7)),
        Paint()..color = col);
    c.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(7)),
        Paint()
          ..color = kOutline.withOpacity(0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
  }

  void _drawHud(Canvas c, Size s) {
    final p = g.player;
    // health bar (top right)
    _text(c, 'الصحة', Offset(s.width - 60, 12), 15, Colors.white, rtl: true);
    _bar(c, Rect.fromLTWH(s.width - 220, 12, 140, 14), p.hp / 100,
        p.hp > 35 ? const Color(0xFF66BB6A) : const Color(0xFFEF5350));
    // fuel bar
    _text(c, 'الوقود', Offset(s.width - 60, 34), 15, Colors.white, rtl: true);
    _bar(c, Rect.fromLTWH(s.width - 220, 34, 140, 14), p.fuel / kFuelMax,
        const Color(0xFF29B6F6));

    // timer
    final t = g.time.toInt();
    final mm = (t ~/ 60).toString().padLeft(2, '0');
    final ss = (t % 60).toString().padLeft(2, '0');
    _text(c, '$mm:$ss', Offset(s.width / 2 - 26, 10), 22, Colors.white,
        bold: true);

    // kills + current weapon
    _text(c, 'القتل: ${g.kills}', const Offset(16, 12), 20,
        const Color(0xFF69F0AE),
        bold: true, rtl: true);
    final w = g.currentWeapon;
    final ammoTxt =
        (p.special != null && w.ammo >= 0) ? '${p.specialAmmo}' : '∞';
    c.save();
    c.translate(24, 56);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 26, 8), const Radius.circular(3)),
        Paint()..color = w.color);
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 6, 8, 12), const Radius.circular(2)),
        Paint()..color = w.color);
    c.restore();
    _text(c, '$ammoTxt  ${w.nameAr}', const Offset(58, 48), 18, Colors.white,
        bold: true, rtl: true);

    // kill feed
    for (int i = 0; i < g.feed.length && i < 4; i++) {
      _text(c, g.feed[i].t, Offset(16, 84 + i * 22.0), 15,
          const Color(0xFFFFCC80),
          rtl: true);
    }

    // fps
    _text(c, '${g.fps.round()} fps', Offset(s.width / 2 - 20, s.height - 18),
        12, Colors.white54);

    if (g.hintTimer > 0) {
      _text(
          c,
          'العصا الشمال: حركة وطيران  •  اليمين: تصويب  •  الأحمر: نار  •  غ: غاز  •  ل: قنبلة لمس  •  يد: ضربة',
          Offset(s.width / 2 - 390, s.height - 52),
          16,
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
      _text(c, 'قريباً', Offset(s.width / 2 - 40, s.height * 0.3 - 14), 19,
          Colors.white,
          rtl: true);
    }

    if (p.dead) {
      c.drawRect(Rect.fromLTWH(0, 0, s.width, s.height),
          Paint()..color = Colors.black.withOpacity(0.55));
      _text(c, 'مت!', Offset(s.width / 2 - 30, s.height * 0.35), 34,
          Colors.white,
          bold: true, rtl: true);
      final n = p.respawn.ceil().clamp(1, 3);
      _text(c, 'رجوع خلال $n...', Offset(s.width / 2 - 70, s.height * 0.35 + 52),
          22, const Color(0xFFFFCC80), rtl: true);
    }
  }

  void _drawControls(Canvas c, Size s) {
    final lBase = Offset(120, s.height - 120);
    final rBase = Offset(s.width - 120, s.height - 120);
    final fireC = Offset(s.width - 260, s.height - 150);
    final gasC = Offset(s.width - 250, s.height - 262);
    final conC = Offset(s.width - 145, s.height - 272);
    final melC = Offset(s.width - 350, s.height - 252);
    g.lBase = lBase;
    g.rBase = rBase;
    g.fireBtn = fireC;
    g.gasBtn = gasC;
    g.conBtn = conC;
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

    // gas grenade (blue, always available - infinite per his spec)
    final gasReady = g.gasCooldown <= 0;
    outlinedCircle(c, gasC, 27,
        const Color(0xFF29B6F6).withOpacity(gasReady ? 0.95 : 0.4), w: 2.5);
    _text(c, 'غ', gasC + const Offset(-8, -13), 19, Colors.white, rtl: true);
    // contact grenade
    final conReady = g.contactCooldown <= 0;
    outlinedCircle(c, conC, 27,
        const Color(0xFF607D8B).withOpacity(conReady ? 0.95 : 0.4), w: 2.5);
    _text(c, 'ل', conC + const Offset(-7, -13), 19, Colors.white, rtl: true);
    // melee
    final melReady = g.meleeCooldown <= 0;
    outlinedCircle(c, melC, 26,
        const Color(0xFF8D6E63).withOpacity(melReady ? 0.95 : 0.4), w: 2.5);
    _text(c, 'يد', melC + const Offset(-12, -11), 16, Colors.white, rtl: true);
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}

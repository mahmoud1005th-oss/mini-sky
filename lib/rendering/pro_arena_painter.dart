import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import 'arena_entities.dart';

class ProArenaPainter extends CustomPainter {
  final Offset camOffset;
  final List<Rect> walls;
  final List<Fighter> fighters;
  final List<Projectile> projectiles;
  final List<Explosion> explosions;
  final double screenShake; // اهتزاز الشاشة وقت الانفجارات

  // إعادة استخدام أدوات الرسم لمنع استهلاك الرامات (60+ FPS)
  static final Paint _outlinePaint = Paint()
    ..color = const Color(0xFF111827)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..isAntiAlias = true;

  static final Paint _glowPaint = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
    ..isAntiAlias = true;

  ProArenaPainter({
    required this.camOffset,
    required this.walls,
    required this.fighters,
    required this.projectiles,
    required this.explosions,
    this.screenShake = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random();
    final shakeOffset = screenShake > 0
        ? Offset((rng.nextDouble() - 0.5) * screenShake, (rng.nextDouble() - 0.5) * screenShake)
        : Offset.zero;

    // 1. خلفية سماء متدرجة (Gradient Sky)
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E3A5F), Color(0xFF6BA3BE), Color(0xFFA7D3A6)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, skyPaint);

    // 2. جبال خلفية بعمق Parallax (تتحرك بـ 25% من سرعة الكاميرا)
    _drawParallaxMountains(canvas, size, camOffset * 0.25);

    canvas.save();
    canvas.translate(-camOffset.dx + shakeOffset.dx, -camOffset.dy + shakeOffset.dy);

    // 3. رسم الحيطان بظل وحواف عشبية وحدود سوداء (Cel-Shaded)
    for (final w in walls) {
      // ظل تحت الحيط
      canvas.drawRect(w.shift(const Offset(4, 6)), Paint()..color = Colors.black26);

      // جسم الصخرة/الحيط بتدرج لوني
      final wallPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7A634E), Color(0xFF4A3B2C)],
        ).createShader(w);
      canvas.drawRRect(RRect.fromRectAndRadius(w, const Radius.circular(4)), wallPaint);

      // طبقة عشب خضراء فوق المنصات الأفقية
      if (w.width > w.height && w.top > 40) {
        final grassRect = Rect.fromLTWH(w.left, w.top, w.width, 7);
        canvas.drawRect(grassRect, Paint()..color = const Color(0xFF4ADE80));
      }

      // إطار أسود كرتوني حاد
      canvas.drawRRect(RRect.fromRectAndRadius(w, const Radius.circular(4)), _outlinePaint);
    }

    // 4. رسم الشخصيات بتفاصيل (ظل + حقيبة طيران + خوذة + سلاح + توهج نار)
    for (final f in fighters) {
      if (!f.isAlive) continue;

      // شعلة الـ Jetpack المتوهجة
      if (f.isFlying) {
        final flamePos = f.pos + Offset(-cos(f.aimAngle) * 4, f.height / 2 + 8);
        _glowPaint.color = Colors.orangeAccent.withOpacity(0.8);
        canvas.drawCircle(flamePos, 11, _glowPaint);
        canvas.drawCircle(flamePos, 6, Paint()..color = Colors.yellowAccent);
      }

      // حقيبة الطيران ورا الضهر
      final packRect = Rect.fromCenter(center: f.pos + const Offset(-10, 0), width: 10, height: 22);
      canvas.drawRRect(RRect.fromRectAndRadius(packRect, const Radius.circular(4)), Paint()..color = Colors.blueGrey);
      canvas.drawRRect(RRect.fromRectAndRadius(packRect, const Radius.circular(4)), _outlinePaint);

      // جسم اللاعب + تحديد أسود
      final bodyRRect = RRect.fromRectAndRadius(f.rect, const Radius.circular(7));
      canvas.drawRRect(bodyRRect, Paint()..color = f.suitColor);
      canvas.drawRRect(bodyRRect, _outlinePaint);

      // الخوذة والفيزر
      final helmetRect = Rect.fromCenter(center: f.pos - Offset(0, f.height * 0.28), width: 24, height: 15);
      canvas.drawRRect(RRect.fromRectAndRadius(helmetRect, const Radius.circular(6)), Paint()..color = const Color(0xFF374151));
      canvas.drawRRect(RRect.fromRectAndRadius(helmetRect, const Radius.circular(6)), _outlinePaint);

      // السلاح بيلف 360 درجة + ليزر متوهج
      canvas.save();
      canvas.translate(f.pos.dx, f.pos.dy);
      canvas.rotate(f.aimAngle);
      final gunRect = const Rect.fromLTWH(4, -3, 22, 6);
      canvas.drawRRect(RRect.fromRectAndRadius(gunRect, const Radius.circular(2)), Paint()..color = const Color(0xFF1F2937));
      if (f.isPlayer) {
        _glowPaint.color = Colors.redAccent.withOpacity(0.5);
        canvas.drawLine(const Offset(26, 0), const Offset(250, 0), _glowPaint..strokeWidth = 3);
        canvas.drawLine(const Offset(26, 0), const Offset(250, 0), Paint()..color = Colors.red..strokeWidth = 1);
      }
      canvas.restore();
    }

    // 5. الرصاص بتوهج وذيل حركة (Tracers)
    for (final p in projectiles) {
      _glowPaint.color = p.color.withOpacity(0.7);
      canvas.drawCircle(p.pos, p.isRocket ? 8 : 5, _glowPaint);
      canvas.drawLine(p.pos, p.pos - p.vel * 0.02, Paint()..color = Colors.white..strokeWidth = 2.5);
    }

    // 6. الانفجارات المتوهجة
    for (final e in explosions) {
      final prog = 1 - (e.life / 0.35);
      _glowPaint.color = Colors.deepOrange.withOpacity((1 - prog) * 0.8);
      canvas.drawCircle(e.pos, e.maxRadius * prog, _glowPaint);
      canvas.drawCircle(e.pos, e.maxRadius * prog * 0.55, Paint()..color = Colors.yellow.withOpacity(1 - prog));
    }

    canvas.restore();
  }

  void _drawParallaxMountains(Canvas canvas, Size size, Offset pOffset) {
    final path = ui.Path()..moveTo(0, size.height);
    for (double x = -100; x <= size.width + 200; x += 180) {
      final peakX = x - (pOffset.dx % 180);
      path.lineTo(peakX, size.height * 0.52);
      path.lineTo(peakX + 90, size.height * 0.72);
    }
    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF2D4A53).withOpacity(0.6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

import 'dart:math' as math;
import 'package:flutter/material.dart';

// ---------- World constants ----------
const double kMapW = 3200;
const double kMapH = 1600;
const double kKillY = 1660;
const double kGravity = 2400;
const double kRunMax = 320;
const double kRunAccelGround = 3600;
const double kRunAccelAir = 2200;
const double kFriction = 3200;
const double kThrustAccel = 4300;
const double kRiseMax = 460;
const double kFallMax = 1000;
const double kFuelMax = 5.0; // seconds of flight per tank
const double kFuelRegen = 2.0; // seconds of fuel restored per second
const double kFuelRegenDelay = 0.35;
const double kHalfW = 20;
const double kHalfH = 30;
const double kBulletSpeed = 1500;

class Bullet {
  Offset p, v;
  double life;
  Bullet(this.p, this.v, this.life);
}

class Particle {
  Offset p, v;
  double life, max, size;
  Color c;
  bool grav;
  Particle(this.p, this.v, this.life, this.c, this.size,
      {this.grav = false})
      : max = life;
}

class DmgText {
  Offset p;
  double life;
  final String t;
  DmgText(this.p, this.life, this.t);
}

class Bot {
  Offset pos;
  double dir = 1;
  double hp = 100;
  double flash = 0;
  bool dead = false;
  double respawn = 0;
  final Rect home;
  Bot(this.pos, this.home);
}

class Player {
  Offset pos;
  Offset vel = Offset.zero;
  double fuel = kFuelMax;
  double fuelDelay = 0;
  double aim = 0; // radians
  int facing = 1;
  bool onGround = false;
  bool thrusting = false;
  double walkPhase = 0;
  bool dead = false;
  double respawn = 0;
  double muzzle = 0;
  Player(this.pos);
}

class Game {
  final math.Random rng = math.Random();
  Player player = Player(const Offset(240, 1400));
  Bot bot = Bot(const Offset(1150, 1020),
      const Rect.fromLTWH(1000, 1050, 420, 40));
  List<Bullet> bullets = [];
  List<Particle> particles = [];
  List<DmgText> texts = [];
  double time = 0;
  int kills = 0;
  double soonMsg = 0;
  double hintTimer = 7.0;
  double camX = 0, camY = 0;
  Size view = const Size(800, 400);

  // control positions (set by the painter, used by the input handler)
  Offset lBase = const Offset(120, 300);
  Offset rBase = const Offset(600, 300);
  Offset fireBtn = const Offset(550, 200);
  Offset grenBtn = const Offset(500, 100);
  Offset melBtn = const Offset(620, 100);

  // input
  bool lActive = false, rActive = false;
  Offset lVal = Offset.zero, rVal = Offset.zero;
  bool fireHeld = false;

  // pistol burst state
  int burstLeft = 0;
  double burstTimer = 0;
  double fireCooldown = 0;

  // fps meter
  double fps = 60;
  double _fpsAccum = 0;
  int _fpsFrames = 0;

  final List<Rect> platforms = [
    const Rect.fromLTWH(0, 1450, 900, 150), // ground left
    const Rect.fromLTWH(1200, 1450, 800, 150), // ground mid
    const Rect.fromLTWH(2300, 1450, 900, 150), // ground right
    const Rect.fromLTWH(300, 1200, 500, 40),
    const Rect.fromLTWH(1000, 1050, 420, 40),
    const Rect.fromLTWH(1700, 1200, 500, 40),
    const Rect.fromLTWH(2400, 1000, 450, 40),
    const Rect.fromLTWH(600, 800, 350, 40),
    const Rect.fromLTWH(1300, 700, 400, 40),
    const Rect.fromLTWH(2100, 750, 380, 40),
    const Rect.fromLTWH(0, 0, 40, 1600), // left wall
    const Rect.fromLTWH(3160, 0, 40, 1600), // right wall
    const Rect.fromLTWH(1500, 1300, 200, 150), // block
  ];

  final List<Offset> trees = [
    const Offset(150, 1450), const Offset(620, 1450), const Offset(1380, 1450),
    const Offset(1830, 1450), const Offset(2450, 1450), const Offset(2980, 1450),
    const Offset(420, 1200), const Offset(2580, 1000), const Offset(1420, 700),
  ];

  final List<Offset> clouds = [
    const Offset(200, 150), const Offset(900, 90), const Offset(1600, 200),
    const Offset(2300, 120), const Offset(2900, 220), const Offset(500, 350),
    const Offset(1400, 400), const Offset(2600, 380),
  ];

  Rect playerRect() => Rect.fromCenter(
      center: player.pos, width: kHalfW * 2, height: kHalfH * 2);

  Offset gunTip() {
    final shoulder = player.pos + Offset(10.0 * player.facing, -10);
    return shoulder + Offset(math.cos(player.aim), math.sin(player.aim)) * 38;
  }

  void pressFire() {
    if (player.dead) return;
    if (fireCooldown <= 0 && burstLeft == 0) {
      burstLeft = 2;
      burstTimer = 0;
      fireCooldown = 0.45;
    }
  }

  void tapSoon() {
    soonMsg = 1.6;
  }

  void explode(Offset at, Color c, int n, double speed) {
    for (int i = 0; i < n; i++) {
      final a = rng.nextDouble() * math.pi * 2;
      final s = speed * (0.3 + rng.nextDouble() * 0.7);
      particles.add(Particle(
          at,
          Offset(math.cos(a) * s, math.sin(a) * s - 120),
          0.5 + rng.nextDouble() * 0.5,
          c,
          4 + rng.nextDouble() * 6,
          grav: true));
    }
  }

  void update(double dt) {
    dt = dt.clamp(0.0, 0.05);
    time += dt;
    if (hintTimer > 0) hintTimer -= dt;
    if (soonMsg > 0) soonMsg -= dt;
    if (fireCooldown > 0) fireCooldown -= dt;
    _fpsAccum += dt;
    _fpsFrames++;
    if (_fpsAccum >= 0.5) {
      fps = _fpsFrames / _fpsAccum;
      _fpsAccum = 0;
      _fpsFrames = 0;
    }

    final p = player;
    if (p.dead) {
      p.respawn -= dt;
      if (p.respawn <= 0) {
        p.dead = false;
        p.pos = const Offset(240, 1400);
        p.vel = Offset.zero;
        p.fuel = kFuelMax;
      }
    } else {
      // --- horizontal movement ---
      double ix = 0;
      if (lActive && lVal.distance > 0.18) ix = lVal.dx;
      final accel = p.onGround ? kRunAccelGround : kRunAccelAir;
      if (ix.abs() > 0.01) {
        p.vel = Offset(
            (p.vel.dx + ix * accel * dt).clamp(-kRunMax, kRunMax), p.vel.dy);
      } else if (p.onGround) {
        final f = kFriction * dt;
        final nv = p.vel.dx.abs() <= f ? 0.0 : p.vel.dx - f * p.vel.dx.sign;
        p.vel = Offset(nv, p.vel.dy);
      }

      // --- jetpack ---
      final wantThrust = lActive && lVal.dy < -0.45;
      p.thrusting = wantThrust && p.fuel > 0;
      p.vel = Offset(p.vel.dx, p.vel.dy + kGravity * dt);
      if (p.thrusting) {
        p.vel = Offset(p.vel.dx, p.vel.dy - kThrustAccel * dt);
        if (p.vel.dy < -kRiseMax) p.vel = Offset(p.vel.dx, -kRiseMax);
        p.fuel = (p.fuel - dt).clamp(0.0, kFuelMax);
        p.fuelDelay = kFuelRegenDelay;
        // flame particles
        final jp = p.pos + Offset(-14.0 * p.facing, 6);
        for (int i = 0; i < 2; i++) {
          particles.add(Particle(
              jp + Offset(rng.nextDouble() * 8 - 4, 14),
              Offset((rng.nextDouble() - 0.5) * 60,
                  240 + rng.nextDouble() * 160),
              0.25 + rng.nextDouble() * 0.2,
              rng.nextBool()
                  ? const Color(0xFFFFB300)
                  : const Color(0xFFFF5722),
              5 + rng.nextDouble() * 5));
        }
      } else {
        if (p.fuelDelay > 0) {
          p.fuelDelay -= dt;
        } else if (p.fuel < kFuelMax) {
          p.fuel = (p.fuel + kFuelRegen * dt).clamp(0.0, kFuelMax);
        }
      }
      if (p.vel.dy > kFallMax) p.vel = Offset(p.vel.dx, kFallMax);

      // --- aim ---
      if (rActive && rVal.distance > 0.25) {
        p.aim = math.atan2(rVal.dy, rVal.dx);
        p.facing = math.cos(p.aim) >= 0 ? 1 : -1;
      } else if (ix.abs() > 0.01) {
        p.facing = ix > 0 ? 1 : -1;
        p.aim = p.facing > 0 ? 0 : math.pi;
      }

      if (p.onGround && p.vel.dx.abs() > 20) {
        p.walkPhase += p.vel.dx.abs() * dt * 0.045;
      }
      if (p.muzzle > 0) p.muzzle -= dt;

      _moveAndCollide(dt);

      // out of bounds
      if (p.pos.dy > kKillY) {
        p.dead = true;
        p.respawn = 3.0;
        explode(Offset(p.pos.dx, kMapH - 40), const Color(0xFFEF5350), 26, 500);
      }

      // --- pistol burst ---
      if (burstLeft > 0) {
        burstTimer -= dt;
        if (burstTimer <= 0) {
          burstLeft--;
          burstTimer = 0.09;
          p.muzzle = 0.06;
          final spread = (rng.nextDouble() - 0.5) * 0.04;
          final a = p.aim + spread;
          bullets.add(Bullet(
              gunTip(),
              Offset(math.cos(a), math.sin(a)) * kBulletSpeed,
              0.9));
          final tip = gunTip();
          for (int i = 0; i < 4; i++) {
            final fa = a + math.pi + (rng.nextDouble() - 0.5) * 1.2;
            particles.add(Particle(
                tip,
                Offset(math.cos(fa) * 120 * rng.nextDouble(),
                    math.sin(fa) * 120 * rng.nextDouble()),
                0.15,
                const Color(0xFFFFF176),
                3));
          }
        }
      }
    }

    // --- bullets ---
    final deadBullets = <Bullet>[];
    for (final b in bullets) {
      b.p += b.v * dt;
      b.life -= dt;
      bool hit = false;
      for (final r in platforms) {
        if (r.contains(b.p)) {
          hit = true;
          break;
        }
      }
      if (!hit && !bot.dead) {
        final br = Rect.fromCenter(center: bot.pos, width: 46, height: 62);
        if (br.contains(b.p)) {
          hit = true;
          bot.hp -= 34;
          bot.flash = 0.15;
          texts.add(DmgText(bot.pos + const Offset(0, -50), 0.7, '34'));
          explode(b.p, const Color(0xFFFF8A65), 6, 220);
          if (bot.hp <= 0) {
            bot.dead = true;
            bot.respawn = 3.0;
            kills++;
            explode(bot.pos, const Color(0xFFEF5350), 34, 620);
            explode(bot.pos, const Color(0xFFFFCA28), 18, 420);
          }
        }
      }
      if (hit || b.life <= 0) {
        if (hit && b.life > 0) {
          explode(b.p, const Color(0xFFB0BEC5), 4, 160);
        }
        deadBullets.add(b);
      }
    }
    bullets.removeWhere(deadBullets.contains);

    // --- bot patrol ---
    if (!bot.dead) {
      bot.pos += Offset(bot.dir * 70 * dt, 0);
      if (bot.pos.dx > bot.home.right - 40) bot.dir = -1;
      if (bot.pos.dx < bot.home.left + 40) bot.dir = 1;
      if (bot.flash > 0) bot.flash -= dt;
    } else {
      bot.respawn -= dt;
      if (bot.respawn <= 0) {
        bot.dead = false;
        bot.hp = 100;
        bot.pos = Offset(bot.home.center.dx, bot.home.top - 31);
      }
    }

    // --- particles / texts ---
    for (final pt in particles) {
      pt.life -= dt;
      if (pt.grav) pt.v += const Offset(0, 900) * dt;
      pt.p += pt.v * dt;
    }
    particles.removeWhere((e) => e.life <= 0);
    for (final t in texts) {
      t.life -= dt;
      t.p += const Offset(0, -70) * dt;
    }
    texts.removeWhere((e) => e.life <= 0);

    // --- camera ---
    final tx = (p.pos.dx - view.width / 2).clamp(0.0, kMapW - view.width);
    final ty = (p.pos.dy - view.height / 2).clamp(0.0, kMapH - view.height);
    camX += (tx - camX) * (1 - math.pow(0.001, dt));
    camY += (ty - camY) * (1 - math.pow(0.001, dt));
  }

  void _moveAndCollide(double dt) {
    final p = player;
    p.pos += Offset(p.vel.dx * dt, 0);
    var pr = playerRect();
    for (final r in platforms) {
      if (pr.overlaps(r)) {
        if (p.vel.dx > 0) {
          p.pos = Offset(r.left - kHalfW - 0.01, p.pos.dy);
        } else if (p.vel.dx < 0) {
          p.pos = Offset(r.right + kHalfW + 0.01, p.pos.dy);
        }
        p.vel = Offset(0, p.vel.dy);
        pr = playerRect();
      }
    }
    p.onGround = false;
    p.pos += Offset(0, p.vel.dy * dt);
    pr = playerRect();
    for (final r in platforms) {
      if (pr.overlaps(r)) {
        if (p.vel.dy > 0) {
          p.pos = Offset(p.pos.dx, r.top - kHalfH - 0.01);
          p.onGround = true;
        } else if (p.vel.dy < 0) {
          p.pos = Offset(p.pos.dx, r.bottom + kHalfH + 0.01);
        }
        p.vel = Offset(p.vel.dx, 0);
        pr = playerRect();
      }
    }
  }
}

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
const double kFuelRegen = 2.0;
const double kFuelRegenDelay = 0.35;
const double kHalfW = 20;
const double kHalfH = 30;

enum WeaponKind { pistol, laser, smg, sniper }

class WeaponDef {
  final String nameAr;
  final int damage;
  final double speed;
  final int burst;
  final double gap;
  final double cooldown;
  final int ammo; // -1 = infinite
  final Color color;
  final double width;
  const WeaponDef(this.nameAr, this.damage, this.speed, this.burst, this.gap,
      this.cooldown, this.ammo, this.color, this.width);
}

const Map<WeaponKind, WeaponDef> kWeapons = {
  WeaponKind.pistol:
      WeaponDef('مسدس', 34, 1500, 2, 0.09, 0.45, -1, Color(0xFFFFEB3B), 6),
  WeaponKind.laser:
      WeaponDef('ليزر', 25, 2400, 2, 0.07, 0.30, 20, Color(0xFF40C4FF), 5),
  WeaponKind.smg:
      WeaponDef('رشاش', 12, 1700, 4, 0.06, 0.40, 40, Color(0xFFFFAB40), 5),
  WeaponKind.sniper:
      WeaponDef('قناصة', 90, 3000, 1, 0.0, 0.90, -1, Color(0xFFEA80FC), 8),
};

enum GrenadeKind { gas, contact }

class Bullet {
  late Offset p, v;
  late double life;
  late int dmg;
  late bool fromPlayer;
  late Color color;
  late double width;
  bool active = false;
}

class Particle {
  late Offset p, v;
  late double life, max, size;
  late Color c;
  late bool grav;
  bool active = false;
  void reset(Offset p, Offset v, double life, Color c, double size, bool grav) {
    this.p = p;
    this.v = v;
    this.life = life;
    max = life;
    this.c = c;
    this.size = size;
    this.grav = grav;
    active = true;
  }
}

class DmgText {
  Offset p;
  double life;
  String t;
  DmgText(this.p, this.life, this.t);
}

class Grenade {
  Offset p, v;
  GrenadeKind kind;
  double fuse;
  Grenade(this.p, this.v, this.kind, this.fuse);
}

class GasCloud {
  Offset p;
  double r, life;
  bool fromPlayer;
  GasCloud(this.p, this.r, this.life, this.fromPlayer);
}

class Pickup {
  final WeaponKind kind;
  final Offset pos;
  bool taken = false;
  double respawn = 0;
  Pickup(this.kind, this.pos);
}

class FeedItem {
  String t;
  double life;
  FeedItem(this.t, this.life);
}

class Bot {
  Offset pos;
  double dir = 1;
  double hp = 100;
  double flash = 0;
  bool dead = false;
  double respawn = 0;
  double shootTimer = 2.0;
  double aimAng = 0;
  final Rect home;
  Bot(this.pos, this.home);
}

class Player {
  Offset pos;
  Offset vel = Offset.zero;
  double hp = 100;
  double flash = 0;
  double fuel = kFuelMax;
  double fuelDelay = 0;
  double aim = 0;
  int facing = 1;
  bool onGround = false;
  bool thrusting = false;
  double walkPhase = 0;
  bool dead = false;
  double respawn = 0;
  double muzzle = 0;
  WeaponKind? special;
  int specialAmmo = 0;
  Player(this.pos);
}

class Game {
  final math.Random rng = math.Random();
  Player player = Player(const Offset(240, 1400));
  Bot bot = Bot(const Offset(1150, 1019),
      const Rect.fromLTWH(1000, 1050, 420, 40));
  List<Bullet> bullets = [];
  List<Particle> particles = [];
  List<DmgText> texts = [];
  List<Grenade> grenades = [];
  List<GasCloud> clouds = [];
  List<FeedItem> feed = [];
  List<Pickup> pickups = [
    Pickup(WeaponKind.laser, const Offset(760, 760)),
    Pickup(WeaponKind.smg, const Offset(1500, 660)),
    Pickup(WeaponKind.sniper, const Offset(2620, 960)),
    Pickup(WeaponKind.smg, const Offset(1880, 1160)),
  ];
  double time = 0;
  int kills = 0;
  int deaths = 0;
  double soonMsg = 0;
  double hintTimer = 7.0;
  double camX = 0, camY = 0;
  double shakeT = 0, shakeMag = 0;
  Size view = const Size(800, 400);

  // input
  bool lActive = false, rActive = false;
  Offset lVal = Offset.zero, rVal = Offset.zero;

  // fire state
  int burstLeft = 0;
  double burstTimer = 0;
  double fireCooldown = 0;
  double meleeTimer = 0;
  double meleeCooldown = 0;
  double gasCooldown = 0;
  double contactCooldown = 0;

  // fps meter
  double fps = 60;
  double _fpsAccum = 0;
  int _fpsFrames = 0;

  // control positions (set by the painter, used by the input handler)
  Offset lBase = const Offset(120, 300);
  Offset rBase = const Offset(600, 300);
  Offset fireBtn = const Offset(550, 200);
  Offset gasBtn = const Offset(500, 100);
  Offset conBtn = const Offset(620, 100);
  Offset melBtn = const Offset(430, 100);

  final List<Rect> platforms = [
    const Rect.fromLTWH(0, 1450, 900, 150),
    const Rect.fromLTWH(1200, 1450, 800, 150),
    const Rect.fromLTWH(2300, 1450, 900, 150),
    const Rect.fromLTWH(300, 1200, 500, 40),
    const Rect.fromLTWH(1000, 1050, 420, 40),
    const Rect.fromLTWH(1700, 1200, 500, 40),
    const Rect.fromLTWH(2400, 1000, 450, 40),
    const Rect.fromLTWH(600, 800, 350, 40),
    const Rect.fromLTWH(1300, 700, 400, 40),
    const Rect.fromLTWH(2100, 750, 380, 40),
    const Rect.fromLTWH(0, 0, 40, 1600),
    const Rect.fromLTWH(3160, 0, 40, 1600),
    const Rect.fromLTWH(1500, 1300, 200, 150),
  ];

  final List<Offset> trees = [
    const Offset(150, 1450), const Offset(620, 1450), const Offset(1380, 1450),
    const Offset(1830, 1450), const Offset(2450, 1450), const Offset(2980, 1450),
    const Offset(420, 1200), const Offset(2580, 1000), const Offset(1420, 700),
  ];

  final List<Offset> cloudsBg = [
    const Offset(200, 150), const Offset(900, 90), const Offset(1600, 200),
    const Offset(2300, 120), const Offset(2900, 220), const Offset(500, 350),
    const Offset(1400, 400), const Offset(2600, 380),
  ];

  Rect playerRect() => Rect.fromCenter(
      center: player.pos, width: kHalfW * 2, height: kHalfH * 2);
  Rect botRect() =>
      Rect.fromCenter(center: bot.pos, width: 46, height: 62);

  WeaponDef get currentWeapon =>
      player.special != null ? kWeapons[player.special]! : kWeapons[WeaponKind.pistol]!;

  Offset gunTip() {
    final shoulder = player.pos + Offset(10.0 * player.facing, -10);
    return shoulder + Offset(math.cos(player.aim), math.sin(player.aim)) * 38;
  }

  // ---------- actions ----------
  void pressFire() {
    if (player.dead || fireCooldown > 0 || burstLeft > 0) return;
    final w = currentWeapon;
    if (player.special != null && player.specialAmmo <= 0) {
      _loseSpecial();
      return;
    }
    burstLeft = w.burst;
    burstTimer = 0;
    fireCooldown = w.cooldown;
  }

  void pressGrenade(GrenadeKind kind) {
    if (player.dead) return;
    if (kind == GrenadeKind.gas) {
      if (gasCooldown > 0) return;
      gasCooldown = 2.5;
    } else {
      if (contactCooldown > 0) return;
      contactCooldown = 3.0;
    }
    final a = player.aim;
    final throwV = Offset(math.cos(a), math.sin(a)) * 620 + const Offset(0, -160);
    grenades.add(Grenade(gunTip(), throwV, kind, kind == GrenadeKind.gas ? 1.2 : 2.5));
  }

  void pressMelee() {
    if (player.dead || meleeCooldown > 0) return;
    meleeCooldown = 0.6;
    meleeTimer = 0.18;
    if (!bot.dead) {
      final reach = Offset(math.cos(player.aim), math.sin(player.aim)) * 70 + player.pos;
      if ((bot.pos - reach).distance < 60) {
        _damageBot(40, Offset(math.cos(player.aim) * 500, -260));
      }
    }
  }

  void tapSoon() {
    soonMsg = 1.6;
  }

  void _loseSpecial() {
    player.special = null;
    player.specialAmmo = 0;
  }

  // ---------- effects ----------
  Particle _newParticle() {
    for (final pt in particles) {
      if (!pt.active) return pt;
    }
    final pt = Particle();
    particles.add(pt);
    return pt;
  }

  void spawnParticle(Offset p, Offset v, double life, Color c, double size,
      {bool grav = false}) {
    if (particles.length > 400) return;
    _newParticle().reset(p, v, life, c, size, grav);
  }

  Bullet _newBullet() {
    for (final b in bullets) {
      if (!b.active) return b;
    }
    final b = Bullet();
    bullets.add(b);
    return b;
  }

  void fireBullet(Offset from, double ang, WeaponDef w, bool fromPlayer) {
    final b = _newBullet();
    b
      ..p = from
      ..v = Offset(math.cos(ang), math.sin(ang)) * w.speed
      ..life = 0.9
      ..dmg = w.damage
      ..fromPlayer = fromPlayer
      ..color = w.color
      ..width = w.width
      ..active = true;
  }

  void explode(Offset at, Color c, int n, double speed) {
    for (int i = 0; i < n; i++) {
      final a = rng.nextDouble() * math.pi * 2;
      final s = speed * (0.3 + rng.nextDouble() * 0.7);
      spawnParticle(at, Offset(math.cos(a) * s, math.sin(a) * s - 120),
          0.5 + rng.nextDouble() * 0.5, c, 4 + rng.nextDouble() * 6,
          grav: true);
    }
  }

  void explosionDamage(Offset at, double radius, int dmg, bool fromPlayer) {
    explode(at, const Color(0xFFEF5350), 30, 640);
    explode(at, const Color(0xFFFFCA28), 16, 430);
    final dp = (player.pos - at).distance;
    if (!player.dead && dp < radius) {
      _damagePlayer((dmg * (1 - dp / radius)).round() + 10,
          Offset((player.pos.dx - at.dx).sign * 420, -320));
    }
    final db = (bot.pos - at).distance;
    if (!bot.dead && db < radius) {
      _damageBot((dmg * (1 - db / radius)).round() + 10,
          Offset((bot.pos.dx - at.dx).sign * 420, -320));
    }
    final pd = (player.pos - at).distance;
    final dist = math.min(pd, (bot.pos - at).distance);
    shakeMag = (12 - dist / 60).clamp(0, 12).toDouble();
    shakeT = 0.35;
  }

  void _damagePlayer(int dmg, Offset kb) {
    if (player.dead) return;
    player.hp -= dmg;
    player.flash = 0.15;
    player.vel += kb;
    texts.add(DmgText(player.pos + const Offset(0, -52), 0.7, '$dmg'));
    if (player.hp <= 0) {
      _killPlayer('العدو أرداك');
    }
  }

  void _damageBot(int dmg, Offset kb) {
    if (bot.dead) return;
    bot.hp -= dmg;
    bot.flash = 0.15;
    texts.add(DmgText(bot.pos + const Offset(0, -52), 0.7, '$dmg'));
    if (bot.hp <= 0) {
      bot.dead = true;
      bot.respawn = 3.0;
      kills++;
      feed.add(FeedItem('أنت أرديت العدو', 4));
      explode(bot.pos, const Color(0xFFEF5350), 34, 620);
      explode(bot.pos, const Color(0xFFFFCA28), 18, 420);
    }
  }

  void _killPlayer(String why) {
    player.dead = true;
    player.respawn = 3.0;
    deaths++;
    feed.add(FeedItem(why, 4));
    _loseSpecial(); // his rule: respawn with only the basic loadout
    explode(player.pos, const Color(0xFFEF5350), 34, 620);
    explode(player.pos, const Color(0xFFFFCA28), 18, 420);
  }

  // ---------- update ----------
  void update(double dt) {
    dt = dt.clamp(0.0, 0.05);
    time += dt;
    if (hintTimer > 0) hintTimer -= dt;
    if (soonMsg > 0) soonMsg -= dt;
    if (fireCooldown > 0) fireCooldown -= dt;
    if (meleeCooldown > 0) meleeCooldown -= dt;
    if (meleeTimer > 0) meleeTimer -= dt;
    if (gasCooldown > 0) gasCooldown -= dt;
    if (contactCooldown > 0) contactCooldown -= dt;
    if (player.flash > 0) player.flash -= dt;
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
        p.hp = 100;
        p.pos = const Offset(240, 1400);
        p.vel = Offset.zero;
        p.fuel = kFuelMax;
      }
    } else {
      _updatePlayer(dt);
    }
    _updateBullets(dt);
    _updateBot(dt);
    _updateGrenades(dt);
    _updateGas(dt);
    _updatePickups(dt);

    for (final pt in particles) {
      if (!pt.active) continue;
      pt.life -= dt;
      if (pt.grav) pt.v += const Offset(0, 900) * dt;
      pt.p += pt.v * dt;
      if (pt.life <= 0) pt.active = false;
    }
    for (final t in texts) {
      t.life -= dt;
      t.p += const Offset(0, -70) * dt;
    }
    texts.removeWhere((e) => e.life <= 0);
    for (final f in feed) {
      f.life -= dt;
    }
    feed.removeWhere((e) => e.life <= 0);

    // camera with aim look-ahead
    final look = Offset(math.cos(p.aim), math.sin(p.aim)) * 70;
    final tx = (p.pos.dx + look.dx - view.width / 2)
        .clamp(0.0, kMapW - view.width);
    final ty = (p.pos.dy + look.dy - view.height / 2)
        .clamp(0.0, kMapH - view.height);
    camX += (tx - camX) * (1 - math.pow(0.001, dt));
    camY += (ty - camY) * (1 - math.pow(0.001, dt));
    if (shakeT > 0) {
      shakeT -= dt;
      camX += (rng.nextDouble() - 0.5) * shakeMag;
      camY += (rng.nextDouble() - 0.5) * shakeMag;
    }
  }

  void _updatePlayer(double dt) {
    final p = player;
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

    final wantThrust = lActive && lVal.dy < -0.45;
    p.thrusting = wantThrust && p.fuel > 0;
    p.vel = Offset(p.vel.dx, p.vel.dy + kGravity * dt);
    if (p.thrusting) {
      p.vel = Offset(p.vel.dx, p.vel.dy - kThrustAccel * dt);
      if (p.vel.dy < -kRiseMax) p.vel = Offset(p.vel.dx, -kRiseMax);
      p.fuel = (p.fuel - dt).clamp(0.0, kFuelMax);
      p.fuelDelay = kFuelRegenDelay;
      final jp = p.pos + Offset(-14.0 * p.facing, 6);
      for (int i = 0; i < 2; i++) {
        spawnParticle(
            jp + Offset(rng.nextDouble() * 8 - 4, 14),
            Offset((rng.nextDouble() - 0.5) * 60, 240 + rng.nextDouble() * 160),
            0.25 + rng.nextDouble() * 0.2,
            rng.nextBool() ? const Color(0xFFFFB300) : const Color(0xFFFF5722),
            5 + rng.nextDouble() * 5);
      }
    } else {
      if (p.fuelDelay > 0) {
        p.fuelDelay -= dt;
      } else if (p.fuel < kFuelMax) {
        p.fuel = (p.fuel + kFuelRegen * dt).clamp(0.0, kFuelMax);
      }
    }
    if (p.vel.dy > kFallMax) p.vel = Offset(p.vel.dx, kFallMax);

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

    if (p.pos.dy > kKillY) {
      _killPlayer('سقطت خارج الخريطة');
      return;
    }

    // burst firing
    if (burstLeft > 0) {
      burstTimer -= dt;
      if (burstTimer <= 0) {
        burstLeft--;
        final w = currentWeapon;
        burstTimer = w.gap;
        p.muzzle = 0.06;
        if (p.special != null) {
          p.specialAmmo--;
          if (p.specialAmmo <= 0) {
            burstLeft = 0;
          }
        }
        final spread = (rng.nextDouble() - 0.5) * 0.04;
        fireBullet(gunTip(), p.aim + spread, w, true);
        final tip = gunTip();
        for (int i = 0; i < 4; i++) {
          final fa = p.aim + math.pi + (rng.nextDouble() - 0.5) * 1.2;
          spawnParticle(
              tip,
              Offset(math.cos(fa) * 120 * rng.nextDouble(),
                  math.sin(fa) * 120 * rng.nextDouble()),
              0.15,
              const Color(0xFFFFF176),
              3);
        }
      }
    }
  }

  void _updateBullets(double dt) {
    for (final b in bullets) {
      if (!b.active) continue;
      b.p += b.v * dt;
      b.life -= dt;
      var hit = false;
      for (final r in platforms) {
        if (r.contains(b.p)) {
          hit = true;
          break;
        }
      }
      if (!hit && b.fromPlayer && !bot.dead && botRect().contains(b.p)) {
        hit = true;
        _damageBot(b.dmg, b.v * 0.12);
      }
      if (!hit && !b.fromPlayer && !player.dead && playerRect().contains(b.p)) {
        hit = true;
        _damagePlayer(b.dmg, b.v * 0.12);
      }
      if (hit || b.life <= 0) {
        b.active = false;
        if (hit && b.life > 0) {
          explode(b.p, const Color(0xFFB0BEC5), 4, 160);
        }
      }
    }
  }

  void _updateBot(double dt) {
    final b = bot;
    if (b.dead) {
      b.respawn -= dt;
      if (b.respawn <= 0) {
        b.dead = false;
        b.hp = 100;
        b.pos = Offset(b.home.center.dx, b.home.top - 31);
      }
      return;
    }
    if (b.flash > 0) b.flash -= dt;
    final toPlayer = player.pos - b.pos;
    final dist = toPlayer.distance;
    final seesPlayer =
        !player.dead && dist < 560 && toPlayer.dy.abs() < 340;
    if (seesPlayer) {
      b.aimAng = math.atan2(toPlayer.dy, toPlayer.dx);
      b.dir = toPlayer.dx >= 0 ? 1 : -1;
      b.shootTimer -= dt;
      if (b.shootTimer <= 0) {
        b.shootTimer = 1.4 + rng.nextDouble();
        // 2-round burst with spread
        for (int i = 0; i < 2; i++) {
          final a = b.aimAng + (rng.nextDouble() - 0.5) * 0.14;
          final from = b.pos + Offset(math.cos(a), math.sin(a)) * 36;
          fireBullet(from, a, kWeapons[WeaponKind.pistol]!, false);
        }
      }
    } else {
      b.pos += Offset(b.dir * 70 * dt, 0);
      if (b.pos.dx > b.home.right - 40) b.dir = -1;
      if (b.pos.dx < b.home.left + 40) b.dir = 1;
      b.aimAng = b.dir > 0 ? 0 : math.pi;
    }
  }

  void _updateGrenades(double dt) {
    final done = <Grenade>[];
    for (final gr in grenades) {
      gr.fuse -= dt;
      gr.v += const Offset(0, 1600) * dt;
      // X
      gr.p += Offset(gr.v.dx * dt, 0);
      for (final r in platforms) {
        if (r.contains(gr.p)) {
          gr.p = Offset(gr.v.dx > 0 ? r.left - 4 : r.right + 4, gr.p.dy);
          gr.v = Offset(-gr.v.dx * 0.45, gr.v.dy);
        }
      }
      // Y
      gr.p += Offset(0, gr.v.dy * dt);
      var landed = false;
      for (final r in platforms) {
        if (r.contains(gr.p)) {
          gr.p = Offset(gr.p.dx, gr.v.dy > 0 ? r.top - 4 : r.bottom + 4);
          gr.v = Offset(gr.v.dx * 0.6, -gr.v.dy * 0.45);
          if (gr.v.dy.abs() < 90) {
            gr.v = Offset(gr.v.dx, 0);
            landed = true;
          }
        }
      }
      // fighter contact
      final hitPlayer = !player.dead && (player.pos - gr.p).distance < 34;
      final hitBot = !bot.dead && (bot.pos - gr.p).distance < 36;
      if (gr.kind == GrenadeKind.contact && (hitPlayer || hitBot)) {
        explosionDamage(gr.p, 130, 70, true);
        done.add(gr);
        continue;
      }
      if (gr.kind == GrenadeKind.gas &&
          (landed || hitPlayer || hitBot || gr.fuse <= 0)) {
        clouds.add(GasCloud(gr.p, 95, 4.0, true));
        for (int i = 0; i < 14; i++) {
          final a = rng.nextDouble() * math.pi * 2;
          spawnParticle(
              gr.p,
              Offset(math.cos(a) * 90, math.sin(a) * 90 - 60),
              0.8 + rng.nextDouble() * 0.8,
              const Color(0xFF29B6F6),
              8 + rng.nextDouble() * 10);
        }
        done.add(gr);
        continue;
      }
      if (gr.fuse <= 0) {
        explosionDamage(gr.p, 130, 70, true);
        done.add(gr);
      }
    }
    grenades.removeWhere(done.contains);
  }

  void _updateGas(double dt) {
    final done = <GasCloud>[];
    for (final gc in clouds) {
      gc.life -= dt;
      if (gc.life <= 0) {
        done.add(gc);
        continue;
      }
      // slow drift upward particles
      if (rng.nextDouble() < 0.5) {
        final a = rng.nextDouble() * math.pi * 2;
        final rr = rng.nextDouble() * gc.r;
        spawnParticle(
            gc.p + Offset(math.cos(a) * rr, math.sin(a) * rr * 0.6),
            const Offset(0, -30),
            0.7,
            const Color(0xFF29B6F6).withOpacity(0.5),
            9);
      }
      // damage over time, fast drain per his spec
      if (!player.dead && (player.pos - gc.p).distance < gc.r) {
        _damagePlayer((28 * dt).ceil().clamp(1, 100), Offset.zero);
      }
      if (!bot.dead && (bot.pos - gc.p).distance < gc.r) {
        _damageBot((28 * dt).ceil().clamp(1, 100), Offset.zero);
      }
    }
    clouds.removeWhere(done.contains);
  }

  void _updatePickups(double dt) {
    for (final pk in pickups) {
      if (pk.taken) {
        pk.respawn -= dt;
        if (pk.respawn <= 0) pk.taken = false;
        continue;
      }
      if (!player.dead && (player.pos - pk.pos).distance < 40) {
        pk.taken = true;
        pk.respawn = 20;
        player.special = pk.kind;
        player.specialAmmo = kWeapons[pk.kind]!.ammo;
        feed.add(FeedItem('التقطت: ${kWeapons[pk.kind]!.nameAr}', 3));
      }
    }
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

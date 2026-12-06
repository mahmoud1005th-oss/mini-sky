import 'package:flutter/material.dart';

enum WeaponType { uzi, mp5, ak47, spas12, sniper, rpg }

class RoomModifiers {
  final bool infiniteFuel;
  final bool infiniteAmmo;
  final double fireRateScale;
  final double knockbackScale;
  final bool oneShotKill;

  const RoomModifiers({
    this.infiniteFuel = false,
    this.infiniteAmmo = false,
    this.fireRateScale = 1.0,
    this.knockbackScale = 1.0,
    this.oneShotKill = false,
  });
}

class WeaponSpec {
  final String name;
  final double damage;
  final double fireCooldown;
  final int magSize;
  final double reloadTime;
  final double speed;
  final int pellets;
  final double spread;
  final double splashRadius;
  final double knockback;
  final Color color;

  const WeaponSpec({
    required this.name,
    required this.damage,
    required this.fireCooldown,
    required this.magSize,
    required this.reloadTime,
    required this.speed,
    this.pellets = 1,
    this.spread = 0.0,
    this.splashRadius = 0.0,
    this.knockback = 40.0,
    this.color = Colors.amber,
  });
}

const Map<WeaponType, WeaponSpec> weaponsCatalog = {
  WeaponType.uzi: WeaponSpec(
    name: 'UZI', damage: 10, fireCooldown: 0.09, magSize: 32,
    reloadTime: 1.4, speed: 780, spread: 0.14, knockback: 20, color: Colors.amber,
  ),
  WeaponType.mp5: WeaponSpec(
    name: 'MP5', damage: 15, fireCooldown: 0.10, magSize: 40,
    reloadTime: 1.6, speed: 820, spread: 0.09, knockback: 30, color: Colors.yellowAccent,
  ),
  WeaponType.ak47: WeaponSpec(
    name: 'AK-47', damage: 23, fireCooldown: 0.13, magSize: 30,
    reloadTime: 1.8, speed: 880, spread: 0.11, knockback: 55, color: Colors.orange,
  ),
  WeaponType.spas12: WeaponSpec(
    name: 'SPAS-12', damage: 15, fireCooldown: 0.75, magSize: 8,
    reloadTime: 2.2, speed: 700, pellets: 7, spread: 0.34, knockback: 160, color: Colors.orangeAccent,
  ),
  WeaponType.sniper: WeaponSpec(
    name: 'M93BA', damage: 85, fireCooldown: 1.25, magSize: 5,
    reloadTime: 2.6, speed: 1450, spread: 0.0, knockback: 180, color: Colors.cyanAccent,
  ),
  WeaponType.rpg: WeaponSpec(
    name: 'RPG', damage: 100, fireCooldown: 1.6, magSize: 3,
    reloadTime: 3.0, speed: 440, splashRadius: 105, knockback: 320, color: Colors.redAccent,
  ),
};

// ==========================================
// 2. شاشة اللوبي (غرفة الانتظار والقوانين)
// ==========================================

class Fighter {
  final String name;
  Offset pos;
  Offset vel = Offset.zero;
  double hp = 100;
  double fuel = 100;
  double aimAngle = 0;
  bool isFlying = false;
  bool isCrouching = false;
  bool isPlayer;
  WeaponType weapon;
  int ammoInMag;
  double reloadTimer = 0;
  double fireTimer = 0;
  double meleeCooldown = 0;
  double respawnTimer = 0;
  int kills = 0;
  int deaths = 0;
  int grenades = 3;
  Color suitColor;

  static const double width = 26;
  double get height => isCrouching ? 24 : 38;

  Fighter({
    required this.name,
    required this.pos,
    required this.isPlayer,
    required this.suitColor,
    this.weapon = WeaponType.mp5,
  }) : ammoInMag = weaponsCatalog[weapon]!.magSize;

  bool get isAlive => hp > 0 && respawnTimer <= 0;
  Rect get rect => Rect.fromCenter(center: pos, width: width, height: height);
}

class Projectile {
  Offset pos;
  Offset vel;
  double damage;
  double splashRadius;
  double knockback;
  Fighter owner;
  Color color;
  double life = 2.5;
  bool isRocket;

  Projectile({
    required this.pos,
    required this.vel,
    required this.damage,
    required this.knockback,
    required this.owner,
    required this.color,
    this.splashRadius = 0,
    this.isRocket = false,
  });
}

class Grenade {
  Offset pos;
  Offset vel;
  double fuse = 2.3;
  Fighter owner;
  Grenade({required this.pos, required this.vel, required this.owner});
}

class LootDrop {
  Offset pos;
  WeaponType? weapon;
  bool isMedkit;
  double life = 18.0;
  LootDrop({required this.pos, this.weapon, this.isMedkit = false});
}

class Explosion {
  Offset pos;
  double maxRadius;
  double life = 0.35;
  Explosion({required this.pos, required this.maxRadius});
}

import 'package:flame_audio/flame_audio.dart';

class SoundService {
  static AudioPool? _uziPool;
  static AudioPool? _whizPool;
  static AudioPlayer? _jetpackPlayer;
  static bool _jetpackActive = false;

  static bool _themePlaying = false;

  /// His chosen opening song: starts on the splash and keeps looping
  /// through the menus until a match begins.
  static Future<void> startThemeMusic() async {
    if (_themePlaying) return;
    _themePlaying = true;
    try {
      await FlameAudio.bgm.play('music/theme_song.mp3', volume: 0.5);
    } catch (_) {
      _themePlaying = false;
    }
  }

  static Future<void> stopThemeMusic() async {
    if (!_themePlaying) return;
    _themePlaying = false;
    try {
      await FlameAudio.bgm.stop();
    } catch (_) {}
  }

  static Future<void> init() async {
    await FlameAudio.audioCache.loadAll([
      'sfx/uzi.wav',
      'sfx/mp5.wav',
      'sfx/ak47.wav',
      'sfx/spas12.wav',
      'sfx/sniper.wav',
      'sfx/rpg_fire.wav',
      'sfx/saw_gun.wav',
      'sfx/emp.wav',
      'sfx/flamethrower.wav',
      'sfx/jetpack_loop.wav',
      'sfx/explosion.wav',
      'sfx/bullet_whiz.wav',
      'sfx/reload.wav',
    ]);

    _uziPool = await FlameAudio.createPool('sfx/uzi.wav', maxPlayers: 6);
    _whizPool = await FlameAudio.createPool('sfx/bullet_whiz.wav', maxPlayers: 4);
  }

  static void playWeaponFire(String weaponId) {
    switch (weaponId) {
      case 'uzi':
        _uziPool?.start(volume: 0.6);
        break;
      case 'mp5':
        FlameAudio.play('sfx/mp5.wav', volume: 0.65);
        break;
      case 'ak47':
        FlameAudio.play('sfx/ak47.wav', volume: 0.75);
        break;
      case 'spas12':
        FlameAudio.play('sfx/spas12.wav', volume: 0.85);
        break;
      case 'sniper':
        FlameAudio.play('sfx/sniper.wav', volume: 0.95);
        break;
      case 'rpg':
        FlameAudio.play('sfx/rpg_fire.wav', volume: 0.9);
        break;
      case 'saw_gun':
        FlameAudio.play('sfx/saw_gun.wav', volume: 0.85);
        break;
      case 'emp':
        FlameAudio.play('sfx/emp.wav', volume: 0.8);
        break;
      case 'flamethrower':
        FlameAudio.play('sfx/flamethrower.wav', volume: 0.7);
        break;
    }
  }

  static void playExplosion() => FlameAudio.play('sfx/explosion.wav', volume: 1.0);
  static void playReload() => FlameAudio.play('sfx/reload.wav', volume: 0.75);
  static void playBulletWhiz() => _whizPool?.start(volume: 0.5);

  static Future<void> setJetpackSound(bool active) async {
    if (active == _jetpackActive) return;
    _jetpackActive = active;
    if (active) {
      _jetpackPlayer = await FlameAudio.loop('sfx/jetpack_loop.wav', volume: 0.45);
    } else {
      await _jetpackPlayer?.stop();
      _jetpackPlayer = null;
    }
  }
}

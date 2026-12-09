import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/scheduler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/sound_service.dart';
import 'end_match_screen.dart';

class _ServerPlayer {
  final String id;
  String name;
  Offset pos;
  Offset vel = Offset.zero;
  double aimAngle = 0;
  double hp = 100;
  double fuel = 100;
  bool isFlying = false;
  int kills = 0;
  int deaths = 0;
  double fireTimer = 0;
  double respawnTimer = 0;
  double inputMoveX = 0;
  double inputStickY = 0;
  bool inputShoot = false;
  int grenades = 3;
  int empGrenades = 2;
  double empTimer = 0;
  double throwTimer = 0;
  double meleeTimer = 0;
  String weapon = 'rifle';

  _ServerPlayer({required this.id, required this.name, required this.pos});
  bool get isAlive => hp > 0 && respawnTimer <= 0;
  Rect get rect => Rect.fromCenter(center: pos, width: 26, height: 38);
}

class _ServerBullet {
  Offset pos;
  Offset vel;
  String ownerId;
  double life = 2.0;
  _ServerBullet({required this.pos, required this.vel, required this.ownerId});
}

// One scattered body piece from the disassembly death effect (no explosion).
class _BodyPart {
  Offset pos;
  Offset vel;
  double angle;
  double spin;
  double life;
  final bool round;
  final double size;
  final Color color;
  /// Index into the designer's six dismemberment parts.
  final int part;
  _BodyPart({
    this.part = 0,
    required this.pos,
    required this.vel,
    required this.angle,
    required this.spin,
    required this.life,
    required this.round,
    required this.size,
    required this.color,
  });
}

class _Grenade {
  Offset pos;
  Offset vel;
  double fuse;
  final bool emp;
  final String ownerId;
  _Grenade({required this.pos, required this.vel, required this.fuse, required this.emp, required this.ownerId});
}

class _ExplosionFx {
  Offset pos;
  double life;
  final double maxLife;
  final double maxR;
  final Color color;
  _ExplosionFx({required this.pos, required this.life, required this.maxLife, required this.maxR, required this.color});
}

class _RenderFighter {
  final String id;
  final String name;
  final Offset pos;
  final double aim;
  final double hp;
  final bool isFlying;
  final bool isLocal;
  final bool emp;
  final bool isShooting;
  final bool moving;

  _RenderFighter({
    required this.id,
    required this.name,
    required this.pos,
    required this.aim,
    required this.hp,
    required this.isFlying,
    required this.isLocal,
    this.emp = false,
    this.isShooting = false,
    this.moving = false,
  });
}

// A bullet with its velocity, so the painter can draw a tracer streak.
class _Tracer {
  final Offset pos;
  final Offset vel;
  _Tracer(this.pos, this.vel);
}

// Jet-boot smoke puff (locked rule: boots emit SMOKE, never fire).
class _SmokePuff {
  Offset pos;
  Offset vel;
  double life;
  final double maxLife;
  final double size;
  _SmokePuff({required this.pos, required this.vel, required this.life, required this.maxLife, required this.size});
}

class AuthoritativeGameScreen extends StatefulWidget {
  final String playerName;
  final GameMap map;
  final LanNetworkService net;
  final bool isHost;
  final int soloBots;
  final int matchSeconds;
  final int maxPlayers;

  const AuthoritativeGameScreen({
    super.key,
    required this.playerName,
    required this.map,
    required this.net,
    required this.isHost,
    this.soloBots = 0,
    this.matchSeconds = 180,
    this.maxPlayers = 12,
  });

  @override
  State<AuthoritativeGameScreen> createState() => _AuthoritativeGameScreenState();
}

class _AuthoritativeGameScreenState extends State<AuthoritativeGameScreen>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  final ValueNotifier<int> _repaint = ValueNotifier<int>(0);

  final Map<String, _ServerPlayer> _serverPlayers = {};
  final List<_ServerBullet> _serverBullets = [];
  final List<_BodyPart> _deathParts = [];
  final List<_Grenade> _grenades = [];
  final List<_ExplosionFx> _explosions = [];
  List<_Grenade> _clientGrenades = [];
  List<_ExplosionFx> _clientExplosions = [];
  final Set<String> _clientEmp = {};
  final Map<String, List<int>> _clientNades = {};
  DateTime? _clientDeathAt;
  final Map<String, RemoteFighterBuffer> _clientBuffers = {};
  final Map<String, String> _playerNames = {};
  List<_Tracer> _renderedBullets = [];
  // His rig atlas (1280x768, 13 cells of 256x256) and the six death parts.
  ui.Image? _soldier;
  ui.Image? _soldierParts;
  final List<_SmokePuff> _smoke = [];
  final Random _fxRnd = Random();
  final Set<String> _clientShooting = {};
  final Map<String, Offset> _lastClientPos = {};
  bool _jetSndOn = false;

  StreamSubscription<LanConnectionStatus>? _statusSub;
  StreamSubscription<Map<String, dynamic>>? _msgSub;
  LanConnectionStatus _netStatus = LanConnectionStatus.connected;

  final Map<String, double> _botFireDelay = {};

  double _matchTimeSec = 180.0;
  String? _qrUrl;
  Offset _localMoveStick = Offset.zero;
  Offset _localAimStick = Offset.zero;
  double _lastAimAngle = 0.0; // يحفظ آخر زاوية تصويب لما العصا تتساب
  int _lastInputSendMs = 0;   // لتحديد الإرسال بـ 30Hz (كل 33ms)
  bool _zoomActive = false;
  // Held rocket-boots button: same as pushing the move stick up.
  bool _jetHeld = false;
  bool _matchEnded = false;
  bool _matchClockSet = false;

  late final List<Rect> _walls;

  // Map-aware spawn points, verified clear of wall geometry.
  Offset _spawnFor(String id) {
    if (widget.map == GameMap.catacombs) {
      switch (id) {
        case 'p1':
          return const Offset(300, 500);
        case 'bot1':
          return const Offset(1300, 500);
        case 'bot2':
          return const Offset(800, 140);
        case 'bot3':
          return const Offset(810, 740);
        default:
          return const Offset(1300, 500);
      }
    }
    return id == 'p1' ? const Offset(260, 540) : const Offset(1200, 540);
  }

  @override
  void initState() {
    super.initState();
    SoundService.stopThemeMusic();
    _loadSprites();
    _walls = _buildMapWalls(widget.map);

    if (widget.isHost) {
      _playerNames['p1'] = widget.playerName;
      _serverPlayers['p1'] = _ServerPlayer(
        id: 'p1',
        name: widget.playerName,
        pos: _spawnFor('p1'),
      );
      for (int b = 0; b < widget.soloBots; b++) {
        final id = 'bot${b + 1}';
        _playerNames[id] = 'Bot ${b + 1}';
        _serverPlayers[id] = _ServerPlayer(
          id: id,
          name: 'Bot ${b + 1}',
          pos: _spawnFor(id),
        );
      }
      widget.net.maxPlayers = widget.maxPlayers;
      widget.net.startHostRoom("${widget.playerName}'s Room", _buildHostState).then((url) {
        if (mounted) setState(() => _qrUrl = url);
      });
    }

    if (!_matchClockSet) {
      _matchTimeSec = widget.matchSeconds.toDouble();
      _matchClockSet = true;
    }
    _statusSub = widget.net.connectionStatus.listen((s) {
      if (mounted) setState(() => _netStatus = s);
    });
    _msgSub = widget.net.incomingMessages.listen(_onMessage);
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadSprites() async {
    Future<ui.Image> load(String path) async {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return (await codec.getNextFrame()).image;
    }
    try {
      _soldier = await load('assets/images/soldier_sheet.png');
      _soldierParts = await load('assets/images/soldier_parts_sheet.png');
    } catch (_) {}
  }

  List<Rect> _buildMapWalls(GameMap map) {
    final outer = [
      const Rect.fromLTWH(0, 0, 1600, 30),
      const Rect.fromLTWH(0, 870, 1600, 30),
      const Rect.fromLTWH(0, 0, 30, 900),
      const Rect.fromLTWH(1570, 0, 30, 900),
    ];
    if (map == GameMap.catacombs) {
      // Catacombs v6 layout, traced from the approved map render: the tan rock
      // masses are solid, the dark channels are the flyable corridors.
      return const [
        Rect.fromLTWH(0.0, 0.0, 1600.0, 100.0),
        Rect.fromLTWH(0.0, 100.0, 480.0, 20.0),
        Rect.fromLTWH(1100.0, 100.0, 500.0, 20.0),
        Rect.fromLTWH(0.0, 120.0, 440.0, 20.0),
        Rect.fromLTWH(1160.0, 120.0, 440.0, 20.0),
        Rect.fromLTWH(0.0, 140.0, 420.0, 20.0),
        Rect.fromLTWH(580.0, 140.0, 180.0, 20.0),
        Rect.fromLTWH(820.0, 140.0, 280.0, 20.0),
        Rect.fromLTWH(1200.0, 140.0, 400.0, 20.0),
        Rect.fromLTWH(0.0, 160.0, 380.0, 20.0),
        Rect.fromLTWH(480.0, 160.0, 640.0, 20.0),
        Rect.fromLTWH(1220.0, 160.0, 380.0, 20.0),
        Rect.fromLTWH(480.0, 180.0, 660.0, 20.0),
        Rect.fromLTWH(0.0, 180.0, 340.0, 40.0),
        Rect.fromLTWH(500.0, 200.0, 680.0, 20.0),
        Rect.fromLTWH(1240.0, 180.0, 360.0, 40.0),
        Rect.fromLTWH(400.0, 220.0, 60.0, 20.0),
        Rect.fromLTWH(540.0, 220.0, 60.0, 20.0),
        Rect.fromLTWH(640.0, 220.0, 520.0, 20.0),
        Rect.fromLTWH(0.0, 220.0, 320.0, 40.0),
        Rect.fromLTWH(380.0, 240.0, 100.0, 20.0),
        Rect.fromLTWH(1260.0, 220.0, 340.0, 40.0),
        Rect.fromLTWH(360.0, 260.0, 140.0, 20.0),
        Rect.fromLTWH(1160.0, 260.0, 60.0, 20.0),
        Rect.fromLTWH(1280.0, 260.0, 320.0, 20.0),
        Rect.fromLTWH(0.0, 260.0, 300.0, 40.0),
        Rect.fromLTWH(360.0, 280.0, 160.0, 20.0),
        Rect.fromLTWH(660.0, 240.0, 280.0, 60.0),
        Rect.fromLTWH(1080.0, 280.0, 140.0, 20.0),
        Rect.fromLTWH(600.0, 300.0, 380.0, 20.0),
        Rect.fromLTWH(340.0, 300.0, 220.0, 40.0),
        Rect.fromLTWH(1040.0, 300.0, 200.0, 40.0),
        Rect.fromLTWH(0.0, 300.0, 280.0, 60.0),
        Rect.fromLTWH(1040.0, 340.0, 220.0, 20.0),
        Rect.fromLTWH(1300.0, 280.0, 300.0, 80.0),
        Rect.fromLTWH(600.0, 320.0, 400.0, 60.0),
        Rect.fromLTWH(1340.0, 360.0, 260.0, 20.0),
        Rect.fromLTWH(0.0, 360.0, 260.0, 40.0),
        Rect.fromLTWH(320.0, 340.0, 240.0, 80.0),
        Rect.fromLTWH(600.0, 380.0, 140.0, 40.0),
        Rect.fromLTWH(860.0, 380.0, 140.0, 40.0),
        Rect.fromLTWH(1040.0, 360.0, 240.0, 60.0),
        Rect.fromLTWH(1360.0, 380.0, 240.0, 40.0),
        Rect.fromLTWH(0.0, 400.0, 240.0, 60.0),
        Rect.fromLTWH(780.0, 420.0, 40.0, 40.0),
        Rect.fromLTWH(1040.0, 460.0, 260.0, 20.0),
        Rect.fromLTWH(0.0, 460.0, 260.0, 40.0),
        Rect.fromLTWH(320.0, 460.0, 240.0, 40.0),
        Rect.fromLTWH(600.0, 460.0, 140.0, 40.0),
        Rect.fromLTWH(860.0, 460.0, 140.0, 40.0),
        Rect.fromLTWH(1040.0, 480.0, 240.0, 20.0),
        Rect.fromLTWH(1040.0, 500.0, 220.0, 20.0),
        Rect.fromLTWH(1340.0, 420.0, 260.0, 100.0),
        Rect.fromLTWH(340.0, 500.0, 220.0, 40.0),
        Rect.fromLTWH(1040.0, 520.0, 200.0, 20.0),
        Rect.fromLTWH(1320.0, 520.0, 280.0, 20.0),
        Rect.fromLTWH(0.0, 500.0, 280.0, 60.0),
        Rect.fromLTWH(360.0, 540.0, 200.0, 20.0),
        Rect.fromLTWH(600.0, 500.0, 400.0, 60.0),
        Rect.fromLTWH(1040.0, 540.0, 180.0, 20.0),
        Rect.fromLTWH(1300.0, 540.0, 300.0, 20.0),
        Rect.fromLTWH(380.0, 560.0, 160.0, 20.0),
        Rect.fromLTWH(620.0, 560.0, 360.0, 20.0),
        Rect.fromLTWH(1100.0, 560.0, 120.0, 20.0),
        Rect.fromLTWH(0.0, 560.0, 300.0, 40.0),
        Rect.fromLTWH(1280.0, 560.0, 320.0, 60.0),
        Rect.fromLTWH(0.0, 600.0, 320.0, 40.0),
        Rect.fromLTWH(440.0, 620.0, 40.0, 20.0),
        Rect.fromLTWH(660.0, 580.0, 280.0, 60.0),
        Rect.fromLTWH(1040.0, 620.0, 80.0, 20.0),
        Rect.fromLTWH(1260.0, 620.0, 340.0, 20.0),
        Rect.fromLTWH(400.0, 640.0, 120.0, 20.0),
        Rect.fromLTWH(640.0, 640.0, 500.0, 20.0),
        Rect.fromLTWH(1240.0, 640.0, 360.0, 20.0),
        Rect.fromLTWH(420.0, 660.0, 120.0, 20.0),
        Rect.fromLTWH(600.0, 660.0, 520.0, 20.0),
        Rect.fromLTWH(0.0, 640.0, 340.0, 60.0),
        Rect.fromLTWH(440.0, 680.0, 640.0, 20.0),
        Rect.fromLTWH(1220.0, 660.0, 380.0, 40.0),
        Rect.fromLTWH(0.0, 700.0, 360.0, 20.0),
        Rect.fromLTWH(460.0, 700.0, 260.0, 20.0),
        Rect.fromLTWH(760.0, 700.0, 300.0, 20.0),
        Rect.fromLTWH(1200.0, 700.0, 400.0, 20.0),
        Rect.fromLTWH(0.0, 720.0, 400.0, 20.0),
        Rect.fromLTWH(460.0, 720.0, 20.0, 20.0),
        Rect.fromLTWH(580.0, 720.0, 40.0, 20.0),
        Rect.fromLTWH(900.0, 720.0, 20.0, 20.0),
        Rect.fromLTWH(0.0, 740.0, 420.0, 20.0),
        Rect.fromLTWH(1180.0, 720.0, 420.0, 40.0),
        Rect.fromLTWH(0.0, 760.0, 460.0, 20.0),
        Rect.fromLTWH(680.0, 720.0, 20.0, 60.0),
        Rect.fromLTWH(1160.0, 760.0, 440.0, 20.0),
        Rect.fromLTWH(0.0, 780.0, 500.0, 20.0),
        Rect.fromLTWH(680.0, 780.0, 40.0, 20.0),
        Rect.fromLTWH(760.0, 760.0, 20.0, 40.0),
        Rect.fromLTWH(980.0, 780.0, 40.0, 20.0),
        Rect.fromLTWH(1120.0, 780.0, 480.0, 20.0),
        Rect.fromLTWH(0.0, 800.0, 1600.0, 100.0),
      ];
    }
    return [
      ...outer,
      const Rect.fromLTWH(200, 620, 420, 28),
      const Rect.fromLTWH(980, 620, 420, 28),
      const Rect.fromLTWH(620, 480, 360, 28),
    ];
  }

  Map<String, dynamic> _buildHostState() {
    final pMap = <String, Map<String, dynamic>>{};
    _serverPlayers.forEach((id, p) {
      pMap[id] = {
        'x': p.pos.dx,
        'y': p.pos.dy,
        'a': p.aimAngle,
        'hp': p.hp,
        'fly': p.isFlying,
        'k': p.kills,
        'd': p.deaths,
        'e': p.empTimer > 0,
        's': p.inputShoot,
        'g': p.grenades,
        'eg': p.empGrenades,
      };
    });
    return {
      'timeSec': _matchTimeSec.round(),
      'names': _playerNames,
      'players': pMap,
      'bullets': _serverBullets.map((b) => [b.pos.dx.round(), b.pos.dy.round(), b.vel.dx.round(), b.vel.dy.round()]).toList(),
      'nades': _grenades
          .map((g) => [g.pos.dx.round(), g.pos.dy.round(), g.emp ? 1 : 0])
          .toList(),
      'booms': _explosions
          .map((e) => [
                e.pos.dx.round(),
                e.pos.dy.round(),
                e.maxR.round(),
                ((e.life / e.maxLife) * 100).round(),
                e.color == Colors.lightBlueAccent
                    ? 1
                    : (e.color == Colors.white70 ? 2 : 0)
              ])
          .toList(),
    };
  }

  void _onMessage(Map<String, dynamic> msg) {
    final type = msg['type'] as String;
    if (widget.isHost) {
      if (type == 'player_joined') {
        final id = msg['playerId'] as String;
        final name = msg['name'] as String;
        _playerNames[id] = name;
        _serverPlayers.putIfAbsent(
          id,
          () => _ServerPlayer(id: id, name: name, pos: const Offset(1200, 540)),
        );
      } else if (type == 'player_left') {
        final id = msg['playerId'];
        _serverPlayers.remove(id);
        _playerNames.remove(id);
      } else if (type == 'input') {
        final p = _serverPlayers[msg['playerId']];
        if (p != null) {
          p.inputMoveX = ((msg['mx'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0);
          p.inputStickY = ((msg['my'] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0);
          if (msg['a'] is num) p.aimAngle = (msg['a'] as num).toDouble();
          p.inputShoot = (msg['fire'] as bool?) ?? false;
        }
      } else if (type == 'grenade') {
        _throwGrenadeFor(msg['playerId'] as String?, (msg['emp'] as bool?) ?? false);
      } else if (type == 'melee') {
        _meleeAttackFor(msg['playerId'] as String?);
      }
    } else {
      if (type == 'state' || type == 'keyframe' || type == 'welcome') {
        final serverTime = msg['t'] as int? ?? DateTime.now().millisecondsSinceEpoch;
        if (msg['timeSec'] is int) _matchTimeSec = (msg['timeSec'] as int).toDouble();
        if (msg['names'] is Map) {
          (msg['names'] as Map).forEach((k, v) => _playerNames[k.toString()] = v.toString());
        }
        final players = msg['players'] as Map<String, dynamic>? ?? {};
        players.forEach((id, raw) {
          final d = raw as Map<String, dynamic>;
          final buf = _clientBuffers.putIfAbsent(id, () => RemoteFighterBuffer());
          final x = (d['x'] as num?)?.toDouble() ?? buf.renderPos.dx;
          final y = (d['y'] as num?)?.toDouble() ?? buf.renderPos.dy;
          final a = (d['a'] as num?)?.toDouble() ?? buf.renderAim;
          final hp = (d['hp'] as num?)?.toDouble() ?? buf.hp;
          final fly = (d['fly'] as bool?) ?? buf.isFlying;
          final k = (d['k'] as int?) ?? buf.kills;
          final dtCount = (d['d'] as int?) ?? buf.deaths;
          buf.pushSnapshot(serverTime, Offset(x, y), a, hp, fly, k, dtCount);
          if (d['e'] == true) {
            _clientEmp.add(id);
          } else {
            _clientEmp.remove(id);
          }
          if (d['s'] == true) {
            _clientShooting.add(id);
          } else {
            _clientShooting.remove(id);
          }
          _clientNades[id] = [
            (d['g'] as int?) ?? (_clientNades[id]?[0] ?? 0),
            (d['eg'] as int?) ?? (_clientNades[id]?[1] ?? 0),
          ];
        });
        final hadBooms = _clientExplosions.length;
        _clientGrenades = (msg['nades'] as List<dynamic>? ?? [])
            .map((n) => _Grenade(
                pos: Offset((n[0] as num).toDouble(), (n[1] as num).toDouble()),
                vel: Offset.zero,
                fuse: 1,
                emp: n[2] == 1,
                ownerId: ''))
            .toList();
        _clientExplosions = (msg['booms'] as List<dynamic>? ?? [])
            .map((b) {
              final frac = ((b[3] as num).toDouble() / 100).clamp(0.0, 1.0);
              final kind = b[4] as int? ?? 0;
              final color = kind == 1
                  ? Colors.lightBlueAccent
                  : (kind == 2 ? Colors.white70 : Colors.orangeAccent);
              final maxLife = kind == 1 ? 0.5 : (kind == 2 ? 0.15 : 0.35);
              return _ExplosionFx(
                  pos: Offset((b[0] as num).toDouble(), (b[1] as num).toDouble()),
                  life: frac * maxLife,
                  maxLife: maxLife,
                  maxR: (b[2] as num).toDouble(),
                  color: color);
            })
            .toList();
        if (_clientExplosions.length > hadBooms) SoundService.playExplosion();
        final rawBullets = msg['bullets'] as List<dynamic>? ?? [];
        _renderedBullets = rawBullets.map((b) {
          final bx = (b[0] as num).toDouble();
          final by = (b[1] as num).toDouble();
          final bvx = b.length > 3 ? (b[2] as num).toDouble() : 1.0;
          final bvy = b.length > 3 ? (b[3] as num).toDouble() : 0.0;
          return _Tracer(Offset(bx, by), Offset(bvx, bvy));
        }).toList();
      } else if (type == 'player_left') {
        final id = msg['playerId'];
        _clientBuffers.remove(id);
        _playerNames.remove(id);
      }
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    // تحديث زاوية التصويب فقط عندما تكون العصا نشطة
    if (_localAimStick.distance > 0.15) {
      _lastAimAngle = atan2(_localAimStick.dy, _localAimStick.dx);
    }

    if (widget.isHost) {
      _matchTimeSec = max(0, _matchTimeSec - dt);
      final me = _serverPlayers['p1'];
      if (me != null) {
        me.inputMoveX = _localMoveStick.dx;
        me.inputStickY = _jetHeld ? -1.0 : _localMoveStick.dy;
        me.aimAngle = _lastAimAngle;
        me.inputShoot = _localAimStick.distance > 0.65;
      }
      _driveBots(dt);
      _stepHostPhysics(dt);
      _stepDeathFx(dt);
    } else {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (final b in _clientBuffers.values) {
        b.sampleAt(nowMs, widget.net.clockOffsetMs);
      }
      // إرسال مدخلات العميل بمعدل ثابت 30 مرة في الثانية (كل 33ms)
      if (_netStatus == LanConnectionStatus.connected && nowMs - _lastInputSendMs >= 33) {
        _lastInputSendMs = nowMs;
        final payload = <String, dynamic>{
          'type': 'input',
          'mx': _localMoveStick.dx,
          'my': _jetHeld ? -1.0 : _localMoveStick.dy,
          'fire': _localAimStick.distance > 0.65,
        };
        if (_localAimStick.distance > 0.15) payload['a'] = _lastAimAngle;
        widget.net.sendClientPayload(payload);
      }
    }

    // Jet-boot smoke from every flying fighter (host sim or client mirror).
    final myIdTick = widget.isHost ? 'p1' : (widget.net.assignedPlayerId ?? 'p1');
    final flyers = widget.isHost
        ? _serverPlayers.values.where((p) => p.isAlive && p.isFlying).map((p) => p.pos)
        : _clientBuffers.values.where((b) => b.hp > 0 && b.isFlying).map((b) => b.renderPos);
    for (final pos in flyers) {
      _smoke.add(_SmokePuff(
        pos: pos + Offset(_fxRnd.nextDouble() * 10 - 5, 24 + _fxRnd.nextDouble() * 4),
        vel: Offset(_fxRnd.nextDouble() * 24 - 12, 70 + _fxRnd.nextDouble() * 40),
        life: 0.7,
        maxLife: 0.7,
        size: 5 + _fxRnd.nextDouble() * 4,
      ));
      if (_smoke.length > 220) _smoke.removeAt(0);
    }
    for (int i = _smoke.length - 1; i >= 0; i--) {
      final s = _smoke[i];
      s.life -= dt;
      s.pos += s.vel * dt;
      if (s.life <= 0) _smoke.removeAt(i);
    }
    final flyNow = widget.isHost
        ? (_serverPlayers['p1']?.isFlying ?? false)
        : (_clientBuffers[myIdTick]?.isFlying ?? false);
    if (flyNow != _jetSndOn) {
      _jetSndOn = flyNow;
      SoundService.setJetpackSound(flyNow);
    }

    _repaint.value++;
    if (_matchTimeSec <= 0 && !_matchEnded) _finishMatch();
  }

  // Simple offline opponents: pursue nearest living player, fly upward when
  // the target is above, fire at a capped rate when roughly in range.
  void _driveBots(double dt) {
    for (final bot in _serverPlayers.values) {
      if (!bot.id.startsWith('bot')) continue;
      final wasShooting = bot.inputShoot;
      if (!bot.isAlive) {
        bot.inputMoveX = 0;
        bot.inputStickY = 0;
        bot.inputShoot = false;
        continue;
      }
      _ServerPlayer? target;
      double best = double.infinity;
      for (final p in _serverPlayers.values) {
        if (p.id == bot.id || !p.isAlive) continue;
        final d = (p.pos - bot.pos).distance;
        if (d < best) {
          best = d;
          target = p;
        }
      }
      if (target == null) {
        bot.inputMoveX = 0;
        bot.inputStickY = 0;
        bot.inputShoot = false;
        continue;
      }
      final dx = target.pos.dx - bot.pos.dx;
      final dy = target.pos.dy - bot.pos.dy;
      bot.inputMoveX = dx.abs() > 140 ? dx.sign * 0.9 : 0.0;
      bot.inputStickY = dy < -60 ? -1.0 : 0.0;
      bot.aimAngle = atan2(dy, dx);
      double delay = (_botFireDelay[bot.id] ?? 0) - dt;
      if (wasShooting && delay <= 0) delay = 0.5;
      _botFireDelay[bot.id] = delay;
      bot.inputShoot = best < 620 && delay <= 0;
    }
  }

  // Locked death rule: the body disassembles into parts that scatter and
  // fade out over ~3 seconds. No explosion (grenades excepted, added later).
  void _spawnDeathFx(_ServerPlayer p) {
    final rnd = Random(p.deaths * 7919 + p.pos.dx.toInt());
    final baseColor = p.id == 'p1' ? Colors.greenAccent : Colors.redAccent;
    // head, torso, arm_front, arm_back, leg_front, leg_back
    for (int i = 0; i < 6; i++) {
      final a = rnd.nextDouble() * 2 * pi;
      final sp = 120 + rnd.nextDouble() * 240;
      _deathParts.add(_BodyPart(
        part: i,
        pos: p.pos + Offset(rnd.nextDouble() * 16 - 8, rnd.nextDouble() * 22 - 11),
        vel: Offset(cos(a) * sp, sin(a) * sp - 170),
        angle: rnd.nextDouble() * 2 * pi,
        spin: (rnd.nextDouble() - 0.5) * 10,
        life: 3.0,
        round: false,
        size: 10.0,
        color: baseColor,
      ));
    }
  }

  void _stepDeathFx(double dt) {
    for (int i = _deathParts.length - 1; i >= 0; i--) {
      final d = _deathParts[i];
      d.life -= dt;
      if (d.life <= 0) {
        _deathParts.removeAt(i);
        continue;
      }
      d.vel = Offset(d.vel.dx, d.vel.dy + 700 * dt);
      d.pos += d.vel * dt;
      d.angle += d.spin * dt;
    }
  }

  void _stepHostPhysics(double dt) {
    for (final p in _serverPlayers.values) {
      if (!p.isAlive) {
        p.respawnTimer -= dt;
        if (p.respawnTimer <= 0) {
          p.hp = 100;
          p.fuel = 100;
          p.grenades = 3;
          p.empGrenades = 2;
          p.empTimer = 0;
          p.pos = _spawnFor(p.id);
          p.vel = Offset.zero;
        }
        continue;
      }

      if (p.fireTimer > 0) p.fireTimer -= dt;
      if (p.throwTimer > 0) p.throwTimer -= dt;
      if (p.meleeTimer > 0) p.meleeTimer -= dt;
      if (p.empTimer > 0) {
        // Locked EMP rule: 8-second disable of movement, jetpack and fire.
        p.empTimer -= dt;
        p.inputMoveX = 0;
        p.inputStickY = 0;
        p.inputShoot = false;
      }
      final fly = p.inputStickY < -0.28 && p.fuel > 0;
      p.isFlying = fly;
      double vy = p.vel.dy + 680 * dt;
      if (fly) {
        vy -= 1180 * dt;
        p.fuel = (p.fuel - 30 * dt).clamp(0, 100);
      } else {
        p.fuel = (p.fuel + 25 * dt).clamp(0, 100);
      }
      p.vel = Offset(p.inputMoveX * 240, vy.clamp(-460.0, 560.0));

      p.pos = Offset(p.pos.dx + p.vel.dx * dt, p.pos.dy);
      for (final w in _walls) {
        if (p.rect.overlaps(w)) {
          p.pos = Offset(p.vel.dx > 0 ? w.left - 13.1 : w.right + 13.1, p.pos.dy);
        }
      }
      p.pos = Offset(p.pos.dx, p.pos.dy + p.vel.dy * dt);
      for (final w in _walls) {
        if (p.rect.overlaps(w)) {
          p.pos = Offset(p.pos.dx, p.vel.dy > 0 ? w.top - 19.1 : w.bottom + 19.1);
          p.vel = Offset(p.vel.dx, 0);
        }
      }

      if (p.inputShoot && p.fireTimer <= 0) {
        p.fireTimer = p.weapon == 'smg' ? 0.09 : 0.14;
        final muzzle = p.pos + Offset(cos(p.aimAngle) * 20, sin(p.aimAngle) * 20);
        _serverBullets.add(_ServerBullet(
          pos: muzzle,
          vel: Offset(cos(p.aimAngle) * 820, sin(p.aimAngle) * 820),
          ownerId: p.id,
        ));
        // Recoil kick opposite the shot.
        p.vel = p.vel - Offset(cos(p.aimAngle) * 16, sin(p.aimAngle) * 16);
        if (p.id == 'p1') SoundService.playWeaponFire(p.weapon);
      }
    }

    for (int i = _serverBullets.length - 1; i >= 0; i--) {
      final b = _serverBullets[i];
      b.pos += b.vel * dt;
      b.life -= dt;
      bool remove = b.life <= 0 || _walls.any((w) => w.contains(b.pos));
      if (!remove) {
        for (final target in _serverPlayers.values) {
          if (target.id != b.ownerId && target.isAlive && target.rect.contains(b.pos)) {
            remove = true;
            // Fast kills: two rifle hits or four SMG hits ends a player.
            target.hp -= _serverPlayers[b.ownerId]?.weapon == 'smg' ? 26 : 50;
            if (target.hp <= 0) {
              target.hp = 0;
              target.deaths++;
              target.respawnTimer = 5.0;
              _serverPlayers[b.ownerId]?.kills++;
              _spawnDeathFx(target);
            }
            break;
          }
        }
      }
      if (remove) _serverBullets.removeAt(i);
    }

    for (int i = _grenades.length - 1; i >= 0; i--) {
      final g = _grenades[i];
      g.vel = Offset(g.vel.dx, g.vel.dy + 900 * dt);
      g.pos += g.vel * dt;
      g.fuse -= dt;
      final hitWall = _walls.any((w) => w.contains(g.pos));
      if (g.fuse <= 0 || hitWall) {
        _grenades.removeAt(i);
        _detonate(g);
      }
    }

    for (int i = _explosions.length - 1; i >= 0; i--) {
      _explosions[i].life -= dt;
      if (_explosions[i].life <= 0) _explosions.removeAt(i);
    }
  }

  void _detonate(_Grenade g) {
    if (g.emp) {
      SoundService.playWeaponFire('emp');
      _explosions.add(_ExplosionFx(
          pos: g.pos, life: 0.5, maxLife: 0.5, maxR: 150, color: Colors.lightBlueAccent));
      for (final p in _serverPlayers.values) {
        if (p.isAlive && (p.pos - g.pos).distance < 150) {
          p.empTimer = 8.0; // locked: EMP disables for 8 seconds
        }
      }
      return;
    }
    SoundService.playExplosion();
    _explosions.add(_ExplosionFx(
        pos: g.pos, life: 0.35, maxLife: 0.35, maxR: 110, color: Colors.orangeAccent));
    for (final p in _serverPlayers.values) {
      if (!p.isAlive) continue;
      final d = (p.pos - g.pos).distance;
      if (d < 110) {
        final dmg = d < 45 ? 70.0 : 30.0;
        p.hp -= dmg;
        final dir = (p.pos - g.pos);
        p.vel += dir / max(d, 1) * 260;
        if (p.hp <= 0) {
          p.hp = 0;
          p.deaths++;
          p.respawnTimer = 5.0;
          _serverPlayers[g.ownerId]?.kills++;
          _spawnDeathFx(p);
        }
      }
    }
  }

  void _throwGrenade(bool emp) {
    if (!widget.isHost) {
      widget.net.sendClientPayload({'type': 'grenade', 'emp': emp});
      return;
    }
    _throwGrenadeFor('p1', emp);
  }

  void _throwGrenadeFor(String? id, bool emp) {
    final me = id == null ? null : _serverPlayers[id];
    if (me == null || !me.isAlive || me.throwTimer > 0 || me.empTimer > 0) return;
    if (emp ? me.empGrenades <= 0 : me.grenades <= 0) return;
    me.throwTimer = 0.6;
    if (emp) {
      me.empGrenades--;
    } else {
      me.grenades--;
    }
    _grenades.add(_Grenade(
      pos: me.pos + Offset(cos(me.aimAngle) * 22, sin(me.aimAngle) * 22),
      vel: Offset(cos(me.aimAngle) * 460, sin(me.aimAngle) * 460 - 250),
      fuse: 1.6,
      emp: emp,
      ownerId: me.id,
    ));
  }

  void _meleeAttack() {
    if (!widget.isHost) {
      widget.net.sendClientPayload({'type': 'melee'});
      return;
    }
    _meleeAttackFor('p1');
  }

  void _meleeAttackFor(String? id) {
    final me = id == null ? null : _serverPlayers[id];
    if (me == null || !me.isAlive || me.meleeTimer > 0 || me.empTimer > 0) return;
    me.meleeTimer = 0.6;
    final hitAt = me.pos + Offset(cos(me.aimAngle) * 40, sin(me.aimAngle) * 40);
    _explosions.add(_ExplosionFx(
        pos: hitAt, life: 0.15, maxLife: 0.15, maxR: 45, color: Colors.white70));
    for (final p in _serverPlayers.values) {
      if (p.id == me.id || !p.isAlive) continue;
      final toP = p.pos - me.pos;
      if (toP.distance < 75 &&
          cos(me.aimAngle) * toP.dx + sin(me.aimAngle) * toP.dy > 0) {
        p.hp -= 35;
        p.vel += Offset(cos(me.aimAngle) * 320, -80);
        if (p.hp <= 0) {
          p.hp = 0;
          p.deaths++;
          p.respawnTimer = 5.0;
          me.kills++;
          _spawnDeathFx(p);
        }
      }
    }
  }

  void _finishMatch() {
    _matchEnded = true;
    _ticker.stop();
    final rows = widget.isHost
        ? _serverPlayers.values
            .map((p) => MatchResultRow(name: p.name, kills: p.kills, deaths: p.deaths, isLocalPlayer: p.id == 'p1'))
            .toList()
        : _clientBuffers.entries
            .map((e) => MatchResultRow(
                  name: _playerNames[e.key] ?? e.key,
                  kills: e.value.kills,
                  deaths: e.value.deaths,
                  isLocalPlayer: e.key == widget.net.assignedPlayerId,
                ))
            .toList();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => EndMatchScreen(
          results: rows,
          onPlayAgain: () => Navigator.pop(context),
          onExitToLobby: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _showQrDialog() {
    if (_qrUrl == null) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('امسح الكود للانضمام'),
        content: SizedBox(width: 200, height: 200, child: QrImageView(data: _qrUrl!)),
      ),
    );
  }

  Widget _hudCircle(
      {IconData? icon,
      Widget? customChild,
      String? badge,
      required bool active,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? Colors.white24 : Colors.black38,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Center(
              child: customChild ??
                  Icon(icon, color: active ? Colors.amber : Colors.white, size: 26),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -4,
              bottom: -4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Colors.redAccent),
                child: Text(badge,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  void _openGameMenu() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF14181F),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.white24)),
        title: const Text('MINI MALITA', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('TIME LEFT: ${(_matchTimeSec.ceil() ~/ 60).toString().padLeft(2, '0')}:${(_matchTimeSec.ceil() % 60).toString().padLeft(2, '0')}',
                style: const TextStyle(color: Colors.white70)),
            if (!widget.isHost)
              Text('PING: ${widget.net.currentPingMs}ms',
                  style: const TextStyle(color: Colors.greenAccent)),
            const SizedBox(height: 12),
            if (widget.isHost && _qrUrl != null)
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _showQrDialog();
                },
                icon: const Icon(Icons.qr_code, color: Colors.lightBlueAccent),
                label: const Text('Show room QR',
                    style: TextStyle(color: Colors.lightBlueAccent)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Resume', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Leave match', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    _statusSub?.cancel();
    _msgSub?.cancel();
    widget.net.stopSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final myId = widget.isHost ? 'p1' : (widget.net.assignedPlayerId ?? 'p1');

    return Scaffold(
      body: Stack(
        children: [
          // Per-tick rebuild of the painter inputs: this is what makes the
          // world visibly move every frame (fighters, bullets, camera).
          ValueListenableBuilder<int>(
            valueListenable: _repaint,
            builder: (context, _, __) {
              final fightersToDraw = widget.isHost
                  ? _serverPlayers.values
                      .where((p) => p.isAlive)
                      .map((p) => _RenderFighter(
                            id: p.id,
                            name: p.name,
                            pos: p.pos,
                            aim: p.aimAngle,
                            hp: p.hp,
                            isFlying: p.isFlying,
                            isLocal: p.id == 'p1',
                            emp: p.empTimer > 0,
                            isShooting: p.inputShoot && p.fireTimer > 0,
                            moving: p.vel.dx.abs() > 25,
                          ))
                      .toList()
                  : _clientBuffers.entries
                      .where((e) => e.value.hp > 0)
                      .map((e) {
                        final pos = e.value.renderPos;
                        final last = _lastClientPos[e.key];
                        final moving = last != null && (pos - last).distance > 1.2;
                        _lastClientPos[e.key] = pos;
                        return _RenderFighter(
                          id: e.key,
                          name: _playerNames[e.key] ?? e.key,
                          pos: pos,
                          aim: e.value.renderAim,
                          hp: e.value.hp,
                          isFlying: e.value.isFlying,
                          isLocal: e.key == myId,
                          emp: _clientEmp.contains(e.key),
                          isShooting: _clientShooting.contains(e.key),
                          moving: moving,
                        );
                      })
                      .toList();

              final bulletsToDraw = widget.isHost
                  ? _serverBullets.map((b) => _Tracer(b.pos, b.vel)).toList()
                  : _renderedBullets;

              final localPos = widget.isHost
                  ? (_serverPlayers['p1']?.pos ?? const Offset(260, 540))
                  : (_clientBuffers[myId]?.renderPos ?? const Offset(260, 540));

              final lookAhead = _zoomActive ? 130.0 : 55.0;
              // Zoomed camera: the visible window is smaller than the arena, so
              // the camera actually follows the player instead of showing the
              // whole map at once.
              const zoom = 1.45;
              final viewW = screen.width / zoom;
              final viewH = screen.height / zoom;
              final camX = (localPos.dx + cos(_lastAimAngle) * lookAhead - viewW / 2).clamp(0.0, 1600.0 - viewW);
              final camY = (localPos.dy + sin(_lastAimAngle) * lookAhead - viewH / 2).clamp(0.0, 900.0 - viewH);

              return CustomPaint(
                size: screen,
                painter: _AuthoritativePainter(
                  repaint: _repaint,
                  map: widget.map,
                  camOffset: Offset(camX, camY),
                  zoom: zoom,
                  walls: _walls,
                  fighters: fightersToDraw,
                  deathParts: _deathParts,
                  grenades: widget.isHost ? _grenades : _clientGrenades,
                  explosions: widget.isHost ? _explosions : _clientExplosions,
                  bullets: bulletsToDraw,
                  smoke: _smoke,
                  soldier: _soldier,
                  soldierParts: _soldierParts,
                ),
              );
            },
          ),

          // HUD v4 (approved mockup): radar/zoom, HP+fuel panel, weapon swap,
          // weapon panel with infinite-ammo display + EMP slot, menu circle,
          // frag and melee buttons around the two sticks.
          ValueListenableBuilder<int>(
            valueListenable: _repaint,
            builder: (context, _, __) {
              final hp = widget.isHost
                  ? (_serverPlayers['p1']?.hp ?? 100)
                  : (_clientBuffers[myId]?.hp ?? 100);
              final fuel = widget.isHost ? (_serverPlayers['p1']?.fuel ?? 100) : 100.0;
              final me = widget.isHost ? _serverPlayers['p1'] : null;
              final nFrag = widget.isHost
                  ? (me?.grenades ?? 0)
                  : (_clientNades[myId]?[0] ?? 0);
              final nEmp = widget.isHost
                  ? (me?.empGrenades ?? 0)
                  : (_clientNades[myId]?[1] ?? 0);
              final weaponName = (me?.weapon ?? 'rifle').toUpperCase();
              return Stack(
                children: [
                  // Small blue fuel bar at the bottom centre (his spec).
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 14,
                    child: Center(
                      child: SizedBox(
                        width: 210,
                        child: Row(
                          children: [
                            const Text('JET',
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: (fuel / 100).clamp(0.0, 1.0),
                                color: Colors.lightBlueAccent,
                                backgroundColor: Colors.black45,
                                minHeight: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 24,
                    child: _hudCircle(
                      icon: Icons.radar,
                      active: _zoomActive,
                      onTap: () => setState(() => _zoomActive = !_zoomActive),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 100,
                    child: Container(
                      width: 200,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Column(
                        children: [
                          Row(children: [
                            const Icon(Icons.favorite, color: Colors.white, size: 15),
                            const SizedBox(width: 6),
                            Expanded(
                              child: LinearProgressIndicator(
                                  value: (hp / 100).clamp(0.0, 1.0),
                                  color: const Color(0xFFE040FB),
                                  backgroundColor: Colors.white12,
                                  minHeight: 10),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.favorite_border, color: Colors.white, size: 13),
                          ]),
                          const SizedBox(height: 6),
                          Row(children: [
                            const Icon(Icons.person, color: Colors.white, size: 15),
                            const SizedBox(width: 6),
                            Expanded(
                              child: LinearProgressIndicator(
                                  value: (fuel / 100).clamp(0.0, 1.0),
                                  color: Colors.lightBlueAccent,
                                  backgroundColor: Colors.white12,
                                  minHeight: 10),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.bolt, color: Colors.white, size: 13),
                          ]),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _hudCircle(
                        icon: Icons.autorenew,
                        active: false,
                        onTap: () {
                          final m = _serverPlayers['p1'];
                          if (m != null) {
                            setState(() => m.weapon = m.weapon == 'rifle' ? 'smg' : 'rifle');
                          }
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    right: 100,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black38,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Row(
                        children: [
                          const _GunIcon(),
                          const SizedBox(width: 8),
                          Text('$weaponName  ∞',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)),
                          Container(
                              width: 2,
                              height: 26,
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              color: Colors.white54),
                          GestureDetector(
                            onTap: () => _throwGrenade(true),
                            child: Row(children: [
                              const _GrenadeIcon(color: Colors.lightBlueAccent),
                              const SizedBox(width: 4),
                              Text('$nEmp',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                            ]),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    right: 24,
                    child: _hudCircle(
                      icon: Icons.menu,
                      active: false,
                      onTap: _openGameMenu,
                    ),
                  ),
                  Positioned(
                    left: 170,
                    bottom: 30,
                    child: _hudCircle(
                      customChild: const _GrenadeIcon(color: Colors.white),
                      badge: '$nFrag',
                      active: false,
                      onTap: () => _throwGrenade(false),
                    ),
                  ),
                  Positioned(
                    right: 170,
                    bottom: 30,
                    child: _hudCircle(
                      icon: Icons.front_hand,
                      active: false,
                      onTap: _meleeAttack,
                    ),
                  ),
                ],
              );
            },
          ),

          // Rocket-boots button: hold to fly on the jetpack.
          Positioned(
            left: 34,
            bottom: 216,
            child: GestureDetector(
              onTapDown: (_) => setState(() => _jetHeld = true),
              onTapUp: (_) => setState(() => _jetHeld = false),
              onTapCancel: () => setState(() => _jetHeld = false),
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _jetHeld ? Colors.lightBlueAccent : Colors.black38,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text('JET',
                      style: TextStyle(
                          color: _jetHeld ? Colors.black : Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),

          // عصا الحركة والتصويب
          Positioned(left: 20, bottom: 20, child: _SimpleStick(color: Colors.white70, onChanged: (v) => _localMoveStick = v)),
          Positioned(right: 20, bottom: 20, child: _SimpleStick(color: Colors.redAccent, onChanged: (v) => _localAimStick = v)),

          // Locked death flow: parts scatter, then a 5s countdown on a live
          // scoreboard (own kills green, own deaths red).
          ValueListenableBuilder<int>(
            valueListenable: _repaint,
            builder: (context, _, __) {
              final dead = widget.isHost
                  ? ((_serverPlayers['p1']?.isAlive ?? true) == false)
                  : ((_clientBuffers[myId]?.hp ?? 100) <= 0);
              if (!dead) {
                _clientDeathAt = null;
                return const SizedBox.shrink();
              }
              final me = widget.isHost ? _serverPlayers['p1'] : null;
              if (!widget.isHost) _clientDeathAt ??= DateTime.now();
              final clientLeft = _clientDeathAt == null
                  ? 0
                  : (5 - DateTime.now().difference(_clientDeathAt!).inSeconds)
                      .clamp(0, 5);
              final List<({String id, String name, int kills, int deaths})> rows =
                  widget.isHost
                      ? _serverPlayers.values
                          .map((p) => (
                              id: p.id, name: p.name, kills: p.kills, deaths: p.deaths))
                          .toList()
                      : _clientBuffers.entries
                          .map((e) => (
                              id: e.key,
                              name: _playerNames[e.key] ?? e.key,
                              kills: e.value.kills,
                              deaths: e.value.deaths))
                          .toList();
              rows.sort((a, b) => b.kills.compareTo(a.kills));
              return Container(
                color: Colors.black54,
                child: Center(
                  child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xE6141820),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('YOU DIED',
                              style: TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(
                            me != null
                                ? 'Respawning in ${me.respawnTimer.ceil()}'
                                : 'Respawning in $clientLeft',
                            style: const TextStyle(color: Colors.white, fontSize: 16),
                          ),
                          if (rows.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            for (final p in rows)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                        width: 140,
                                        child: Text(p.name,
                                            style: const TextStyle(
                                                color: Colors.white, fontSize: 15))),
                                    SizedBox(
                                        width: 60,
                                        child: Text('K: ${p.kills}',
                                            style: TextStyle(
                                                color: p.id == myId
                                                    ? Colors.greenAccent
                                                    : Colors.white,
                                                fontSize: 15))),
                                    SizedBox(
                                        width: 60,
                                        child: Text('D: ${p.deaths}',
                                            style: TextStyle(
                                                color: p.id == myId
                                                    ? Colors.redAccent
                                                    : Colors.white,
                                                fontSize: 15))),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
              );
            },
          ),

          if (_netStatus == LanConnectionStatus.reconnecting || _netStatus == LanConnectionStatus.hostDisconnected)
            Container(
              color: Colors.black87,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _netStatus == LanConnectionStatus.reconnecting ? 'جاري إعادة الاتصال بالمضيف...' : 'المضيف اتفصل عن الغرفة',
                      style: const TextStyle(color: Colors.redAccent, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    if (_netStatus == LanConnectionStatus.hostDisconnected)
                      ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('العودة للوبي')),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapTheme {
  final Color bg;
  final Color wall;
  final Color outline;
  final Color grass;
  const _MapTheme(this.bg, this.wall, this.outline, this.grass);
}

// Bright classic themes per arena: pale sky corridors, light earth walls,
// thin dark rocky outlines, grass on the wall tops. ICEBOX = snowBlind,
// SO LONG = survival (enum ids kept so game logic is untouched).
_MapTheme _mapTheme(GameMap map) {
  switch (map) {
    case GameMap.catacombs:
      return const _MapTheme(Color(0xFFD7ECFA), Color(0xFFC9B18C), Color(0xFF4A3B2A), Color(0xFF7CB350));
    case GameMap.outpost:
      return const _MapTheme(Color(0xFFCBE7F7), Color(0xFFD9C294), Color(0xFF5A4632), Color(0xFF8FBC5A));
    case GameMap.snowBlind:
      return const _MapTheme(Color(0xFF7FCCF5), Color(0xFFF4F8FB), Color(0xFF4E5E78), Color(0xFFFFFFFF));
    case GameMap.jungle:
      return const _MapTheme(Color(0xFFCDEBF8), Color(0xFF9C7A52), Color(0xFF3E2F1F), Color(0xFF5FAE3E));
    case GameMap.survival:
      return const _MapTheme(Color(0xFFCFE9FA), Color(0xFFE3CFA3), Color(0xFF6B5233), Color(0xFFB9C25E));
  }
}

class _AuthoritativePainter extends CustomPainter {
  final GameMap map;
  final Offset camOffset;
  final List<Rect> walls;
  final double zoom;
  final List<_RenderFighter> fighters;
  final List<_Tracer> bullets;
  final List<_BodyPart> deathParts;
  final List<_Grenade> grenades;
  final List<_ExplosionFx> explosions;
  final List<_SmokePuff> smoke;
  final ui.Image? soldier;
  final ui.Image? soldierParts;

  static final Paint _bgPaint = Paint();
  static final Paint _wallPaint = Paint();
  static final Paint _outlinePaint = Paint()..color = const Color(0xFF111827)..style = PaintingStyle.stroke..strokeWidth = 2;
  static final Paint _grassPaint = Paint()..strokeWidth = 2..strokeCap = StrokeCap.round;
  static final Paint _fighterPaint = Paint();
  static final Paint _gunPaint = Paint()..color = Colors.white..strokeWidth = 4;
  static final Paint _laserPaint = Paint()..color = Colors.redAccent.withOpacity(0.45)..strokeWidth = 1.5;
  static final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  static final TextPainter _namePaint = TextPainter(textDirection: TextDirection.ltr);

  _AuthoritativePainter({
    required Listenable repaint,
    required this.map,
    required this.camOffset,
    required this.walls,
    required this.fighters,
    required this.bullets,
    required this.deathParts,
    required this.grenades,
    required this.explosions,
    required this.smoke,
    required this.soldier,
    required this.soldierParts,
    this.zoom = 1.0,
  }) : super(repaint: repaint);

  // Frame rects straight from soldier_manifest.json (cell 256x256).
  static const Map<String, Rect> _cells = {
    'idle_0': Rect.fromLTWH(0, 0, 256, 256),
    'idle_1': Rect.fromLTWH(256, 0, 256, 256),
    'walk_0': Rect.fromLTWH(512, 0, 256, 256),
    'walk_1': Rect.fromLTWH(768, 0, 256, 256),
    'walk_2': Rect.fromLTWH(1024, 0, 256, 256),
    'walk_2b': Rect.fromLTWH(0, 256, 256, 256),
    'walk_3': Rect.fromLTWH(256, 256, 256, 256),
    'walk_4': Rect.fromLTWH(512, 256, 256, 256),
    'walk_5': Rect.fromLTWH(768, 256, 256, 256),
    'walk_5b': Rect.fromLTWH(1024, 256, 256, 256),
    'aim_up': Rect.fromLTWH(0, 512, 256, 256),
    'aim_level': Rect.fromLTWH(256, 512, 256, 256),
    'aim_down': Rect.fromLTWH(512, 512, 256, 256),
    'thrust_0': Rect.fromLTWH(768, 512, 256, 256),
    'thrust_1': Rect.fromLTWH(1024, 512, 256, 256),
    'hurt_0': Rect.fromLTWH(0, 768, 256, 256),
    'hurt_1': Rect.fromLTWH(256, 768, 256, 256),
    'death': Rect.fromLTWH(512, 768, 256, 256),
  };
  static const List<String> _walkCycle = [
    'walk_0', 'walk_1', 'walk_2', 'walk_2b', 'walk_3', 'walk_4', 'walk_5', 'walk_5b'
  ];
  static const Map<String, Rect> _partCells = {
    'head': Rect.fromLTWH(0, 0, 256, 256),
    'torso': Rect.fromLTWH(256, 0, 256, 256),
    'arm_front': Rect.fromLTWH(512, 0, 256, 256),
    'arm_back': Rect.fromLTWH(768, 0, 256, 256),
    'leg_front': Rect.fromLTWH(1024, 0, 256, 256),
    'leg_back': Rect.fromLTWH(1280, 0, 256, 256),
  };
  static const List<String> _partOrder = [
    'head', 'torso', 'arm_front', 'arm_back', 'leg_front', 'leg_back'
  ];

  Rect _soldierFrame(_RenderFighter f, double now) {
    if (f.isFlying) {
      return _cells[now * 8 % 2 < 1 ? 'thrust_0' : 'thrust_1']!;
    }
    if (f.moving) {
      final i = (now * 8).floor() % _walkCycle.length;
      return _cells[_walkCycle[i]]!;
    }
    final up = sin(f.aim) < -0.45;
    final down = sin(f.aim) > 0.45;
    final key = f.isShooting
        ? (up ? 'aim_up' : (down ? 'aim_down' : 'aim_level'))
        : (now * 2.2 % 2 < 1 ? 'idle_0' : 'idle_1');
    return _cells[key]!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final theme = _mapTheme(map);
    _bgPaint.color = theme.bg;
    _wallPaint.color = theme.wall;
    _outlinePaint.color = theme.outline;
    _grassPaint.color = theme.grass;

    canvas.drawRect(Offset.zero & size, _bgPaint);
    canvas.save();
    canvas.scale(zoom);
    canvas.translate(-camOffset.dx, -camOffset.dy);

    for (final w in walls) {
      canvas.drawRect(w, _wallPaint);
      canvas.drawRect(w, _outlinePaint);
      // Grass tufts along the top edge of each wall mass (classic look).
      for (double x = w.left + 8; x < w.right - 8; x += 26) {
        final base = Offset(x, w.top + 1);
        canvas.drawLine(base, base + const Offset(-3, -7), _grassPaint);
        canvas.drawLine(base + const Offset(3, 0), base + const Offset(6, -7), _grassPaint);
      }
    }

    // Jet-boot smoke (behind the fighters).
    for (final s in smoke) {
      final t = (1 - s.life / s.maxLife).clamp(0.0, 1.0);
      final p = Paint()..color = const Color(0xFF9E9E9E).withOpacity(0.42 * (1 - t));
      canvas.drawCircle(s.pos, s.size * (0.6 + 0.9 * t), p);
    }

    for (final f in fighters) {
      // His rig atlas: 256x256 cells, feet on y=246, so the cell is anchored
      // by its feet line and never drifts between animations.
      final flip = cos(f.aim) < 0;
      final now = DateTime.now().millisecondsSinceEpoch / 1000.0;
      final src = _soldierFrame(f, now);
      canvas.save();
      canvas.translate(f.pos.dx, f.pos.dy);
      if (flip) canvas.scale(-1, 1);
      if (soldier != null) {
        const s = 0.34; // ~100 px tall on screen: poses and aim read at a glance
        canvas.drawImageRect(
          soldier!,
          src,
          Rect.fromLTWH(-128 * s, -246 * s, 256 * s, 256 * s),
          _spritePaint,
        );
      } else {
        _fighterPaint.color = f.isLocal ? Colors.greenAccent : Colors.redAccent;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 26, height: 38), const Radius.circular(6)), _fighterPaint);
      }
      canvas.restore();

      final muzzle = f.pos + Offset(cos(f.aim) * 26, sin(f.aim) * 26);
      canvas.drawLine(f.pos, muzzle, _gunPaint);
      if (f.isLocal) canvas.drawLine(muzzle, f.pos + Offset(cos(f.aim) * 230, sin(f.aim) * 230), _laserPaint);

      // Muzzle flash while firing.
      if (f.isShooting) {
        canvas.drawCircle(muzzle, 10, Paint()..color = Colors.orangeAccent.withOpacity(0.55));
        canvas.drawCircle(muzzle, 5, Paint()..color = const Color(0xFFFFF176));
      }

      // Name + HP bar above the head.
      final hpFrac = (f.hp / 100).clamp(0.0, 1.0);
      const barW = 34.0;
      final barTop = f.pos.dy - (246 * 0.34 + 6);
      canvas.drawRect(Rect.fromLTWH(f.pos.dx - barW / 2, barTop, barW, 5), Paint()..color = Colors.black54);
      canvas.drawRect(
          Rect.fromLTWH(f.pos.dx - barW / 2, barTop, barW * hpFrac, 5),
          Paint()..color = f.isLocal ? const Color(0xFF66BB6A) : const Color(0xFFEF5350));
      _namePaint.text = TextSpan(
        text: f.name,
        style: TextStyle(
          color: f.isLocal ? const Color(0xFFB9F6CA) : Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          shadows: const [Shadow(color: Colors.black, blurRadius: 2)],
        ),
      );
      _namePaint.layout(maxWidth: 120);
      _namePaint.paint(canvas, Offset(f.pos.dx - _namePaint.width / 2, barTop - 13));

      if (f.emp) {
        final p = Paint()
          ..color = Colors.lightBlueAccent.withOpacity(0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        canvas.drawCircle(f.pos, 30, p);
      }
    }

    for (final d in deathParts) {
      final fade = (d.life / 3.0).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(d.pos.dx, d.pos.dy);
      canvas.rotate(d.angle);
      if (soldierParts != null) {
        const s = 0.34; // ~100 px tall on screen: poses and aim read at a glance
        canvas.saveLayer(
            Rect.fromCenter(center: Offset.zero, width: 256 * s, height: 256 * s),
            Paint()..color = Colors.white.withOpacity(fade));
        canvas.drawImageRect(
          soldierParts!,
          _partCells[_partOrder[d.part % 6]]!,
          Rect.fromCenter(center: Offset.zero, width: 256 * s, height: 256 * s),
          _spritePaint,
        );
        canvas.restore();
      } else {
        final p = Paint()..color = d.color.withOpacity(fade);
        canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: d.size, height: d.size * 0.6), p);
      }
      canvas.restore();
    }

    for (final e in explosions) {
      final t = (1 - (e.life / e.maxLife)).clamp(0.0, 1.0);
      final fade = (1 - t).clamp(0.0, 1.0);
      final r = e.maxR * (0.25 + 0.75 * t);
      // fireball: hot core + colored body + expanding ring + sparks
      canvas.drawCircle(e.pos, r, Paint()..color = e.color.withOpacity(0.75 * fade));
      canvas.drawCircle(e.pos, r * 0.55, Paint()..color = const Color(0xFFFFF9C4).withOpacity(0.9 * fade));
      final ring = Paint()
        ..color = e.color.withOpacity(0.5 * fade)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(e.pos, e.maxR * t + 10, ring);
      for (int i = 0; i < 8; i++) {
        final a = i * pi / 4 + t * 2;
        canvas.drawLine(
            e.pos + Offset(cos(a), sin(a)) * r * 0.5,
            e.pos + Offset(cos(a), sin(a)) * (r + 16 * fade + 6),
            ring);
      }
    }

    for (final g in grenades) {
      final p = Paint()..color = g.emp ? Colors.lightBlueAccent : const Color(0xFF4B5320);
      canvas.drawCircle(g.pos, 5, p);
    }

    // Tracer bullets: bright streak along the velocity.
    for (final b in bullets) {
      final d2 = b.vel.distance;
      final dir = d2 > 0 ? b.vel / d2 : const Offset(1, 0);
      final tail = b.pos - dir * 16;
      final tip = b.pos + dir * 4;
      canvas.drawLine(tail, tip, Paint()
        ..color = Colors.amber.withOpacity(0.35)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round);
      canvas.drawLine(tail, tip, Paint()
        ..color = const Color(0xFFFFF59D)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AuthoritativePainter oldDelegate) => false;
}

class _GunIcon extends StatelessWidget {
  const _GunIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(30, 16), painter: _GunPainter());
  }
}

class _GunPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(6, 3, 16, 5), p); // body
    canvas.drawRect(Rect.fromLTWH(22, 4.5, 8, 2.5), p); // barrel
    canvas.drawRect(Rect.fromLTWH(1, 5, 6, 4), p); // stock
    canvas.drawRect(Rect.fromLTWH(12, 8, 4, 6), p); // grip
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GrenadeIcon extends StatelessWidget {
  final Color color;
  const _GrenadeIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(16, 18), painter: _GrenadePainter(color));
  }
}

class _GrenadePainter extends CustomPainter {
  final Color color;
  _GrenadePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    canvas.drawCircle(Offset(size.width / 2, size.height * 0.62), 6, p);
    canvas.drawRect(Rect.fromLTWH(size.width / 2 - 2.5, 0, 5, 4), p);
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawArc(Rect.fromLTWH(size.width / 2 + 2, 0, 7, 6), -1.2, 2.2, false, ring);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SimpleStick extends StatefulWidget {
  final Color color;
  final ValueChanged<Offset> onChanged;
  const _SimpleStick({required this.color, required this.onChanged});

  @override
  State<_SimpleStick> createState() => _SimpleStickState();
}

class _SimpleStickState extends State<_SimpleStick> {
  Offset knob = Offset.zero;
  @override
  Widget build(BuildContext context) {
    void apply(Offset local) {
      var delta = local - const Offset(48, 48);
      if (delta.distance > 48) delta = Offset.fromDirection(delta.direction, 48);
      setState(() => knob = delta);
      widget.onChanged(Offset(delta.dx / 48, delta.dy / 48));
    }

    return GestureDetector(
      onPanDown: (d) => apply(d.localPosition),
      onPanUpdate: (d) => apply(d.localPosition),
      onPanEnd: (_) {
        setState(() => knob = Offset.zero);
        widget.onChanged(Offset.zero);
      },
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withOpacity(0.2)),
        child: Center(child: Transform.translate(offset: knob, child: CircleAvatar(radius: 18, backgroundColor: widget.color))),
      ),
    );
  }
}

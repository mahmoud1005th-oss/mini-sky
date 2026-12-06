import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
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

class _RenderFighter {
  final String id;
  final String name;
  final Offset pos;
  final double aim;
  final double hp;
  final bool isFlying;
  final bool isLocal;

  _RenderFighter({
    required this.id,
    required this.name,
    required this.pos,
    required this.aim,
    required this.hp,
    required this.isFlying,
    required this.isLocal,
  });
}

class AuthoritativeGameScreen extends StatefulWidget {
  final String playerName;
  final GameMap map;
  final LanNetworkService net;
  final bool isHost;
  final int soloBots;

  const AuthoritativeGameScreen({
    super.key,
    required this.playerName,
    required this.map,
    required this.net,
    required this.isHost,
    this.soloBots = 0,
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
  final Map<String, RemoteFighterBuffer> _clientBuffers = {};
  final Map<String, String> _playerNames = {};
  List<Offset> _renderedBullets = [];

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
  bool _matchEnded = false;

  late final List<Rect> _walls;

  @override
  void initState() {
    super.initState();
    _walls = _buildMapWalls(widget.map);

    if (widget.isHost) {
      _playerNames['p1'] = widget.playerName;
      _serverPlayers['p1'] = _ServerPlayer(
        id: 'p1',
        name: widget.playerName,
        pos: const Offset(260, 540),
      );
      for (int b = 0; b < widget.soloBots; b++) {
        final id = 'bot${b + 1}';
        _playerNames[id] = 'Bot ${b + 1}';
        _serverPlayers[id] = _ServerPlayer(
          id: id,
          name: 'Bot ${b + 1}',
          pos: Offset(1050.0 + b * 130.0, 540),
        );
      }
      widget.net.startHostRoom("${widget.playerName}'s Room", _buildHostState).then((url) {
        if (mounted) setState(() => _qrUrl = url);
      });
    }

    _statusSub = widget.net.connectionStatus.listen((s) {
      if (mounted) setState(() => _netStatus = s);
    });
    _msgSub = widget.net.incomingMessages.listen(_onMessage);
    _ticker = createTicker(_onTick)..start();
  }

  List<Rect> _buildMapWalls(GameMap map) {
    final outer = [
      const Rect.fromLTWH(0, 0, 1600, 30),
      const Rect.fromLTWH(0, 870, 1600, 30),
      const Rect.fromLTWH(0, 0, 30, 900),
      const Rect.fromLTWH(1570, 0, 30, 900),
    ];
    if (map == GameMap.catacombs) {
      return [
        ...outer,
        const Rect.fromLTWH(220, 260, 380, 28),
        const Rect.fromLTWH(1000, 260, 380, 28),
        const Rect.fromLTWH(600, 480, 400, 28),
        const Rect.fromLTWH(785, 260, 30, 380),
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
      };
    });
    return {
      'timeSec': _matchTimeSec.round(),
      'names': _playerNames,
      'players': pMap,
      'bullets': _serverBullets.map((b) => [b.pos.dx.round(), b.pos.dy.round()]).toList(),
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
          final a = ((d['a'] as num?)?.toDouble() ?? (buf.renderAim * 100)) / 100.0;
          final hp = (d['hp'] as num?)?.toDouble() ?? buf.hp;
          final fly = (d['fly'] as bool?) ?? buf.isFlying;
          final k = (d['k'] as int?) ?? buf.kills;
          final dtCount = (d['d'] as int?) ?? buf.deaths;
          buf.pushSnapshot(serverTime, Offset(x, y), a, hp, fly, k, dtCount);
        });
        final rawBullets = msg['bullets'] as List<dynamic>? ?? [];
        _renderedBullets = rawBullets
            .map((b) => Offset((b[0] as num).toDouble(), (b[1] as num).toDouble()))
            .toList();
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
        me.inputStickY = _localMoveStick.dy;
        me.aimAngle = _lastAimAngle;
        me.inputShoot = _localAimStick.distance > 0.65;
      }
      _driveBots(dt);
      _stepHostPhysics(dt);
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
          'my': _localMoveStick.dy,
          'fire': _localAimStick.distance > 0.65,
        };
        if (_localAimStick.distance > 0.15) payload['a'] = _lastAimAngle;
        widget.net.sendClientPayload(payload);
      }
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

  void _stepHostPhysics(double dt) {
    for (final p in _serverPlayers.values) {
      if (!p.isAlive) {
        p.respawnTimer -= dt;
        if (p.respawnTimer <= 0) {
          p.hp = 100;
          p.fuel = 100;
          p.pos = p.id == 'p1' ? const Offset(260, 540) : const Offset(1200, 540);
          p.vel = Offset.zero;
        }
        continue;
      }

      if (p.fireTimer > 0) p.fireTimer -= dt;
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
        p.fireTimer = 0.14;
        final muzzle = p.pos + Offset(cos(p.aimAngle) * 20, sin(p.aimAngle) * 20);
        _serverBullets.add(_ServerBullet(
          pos: muzzle,
          vel: Offset(cos(p.aimAngle) * 820, sin(p.aimAngle) * 820),
          ownerId: p.id,
        ));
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
            target.hp -= 20;
            if (target.hp <= 0) {
              target.hp = 0;
              target.deaths++;
              target.respawnTimer = 3.0;
              _serverPlayers[b.ownerId]?.kills++;
            }
            break;
          }
        }
      }
      if (remove) _serverBullets.removeAt(i);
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
                ))
            .toList()
        : _clientBuffers.entries
            .where((e) => e.value.hp > 0)
            .map((e) => _RenderFighter(
                  id: e.key,
                  name: _playerNames[e.key] ?? e.key,
                  pos: e.value.renderPos,
                  aim: e.value.renderAim,
                  hp: e.value.hp,
                  isFlying: e.value.isFlying,
                  isLocal: e.key == myId,
                ))
            .toList();

    final bulletsToDraw = widget.isHost ? _serverBullets.map((b) => b.pos).toList() : _renderedBullets;

    final localPos = widget.isHost
        ? (_serverPlayers['p1']?.pos ?? const Offset(260, 540))
        : (_clientBuffers[myId]?.renderPos ?? const Offset(260, 540));
    final localHp = widget.isHost
        ? (_serverPlayers['p1']?.hp ?? 100)
        : (_clientBuffers[myId]?.hp ?? 100);
    final localFuel = widget.isHost ? (_serverPlayers['p1']?.fuel ?? 100) : 100.0;

    final lookAhead = _zoomActive ? 130.0 : 55.0;
    final camX = (localPos.dx + cos(_lastAimAngle) * lookAhead - screen.width / 2).clamp(0.0, 1600.0 - screen.width);
    final camY = (localPos.dy + sin(_lastAimAngle) * lookAhead - screen.height / 2).clamp(0.0, 900.0 - screen.height);

    return Scaffold(
      body: Stack(
        children: [
          CustomPaint(
            size: screen,
            painter: _AuthoritativePainter(
              repaint: _repaint,
              map: widget.map,
              camOffset: Offset(camX, camY),
              walls: _walls,
              fighters: fightersToDraw,
              bullets: bulletsToDraw,
            ),
          ),

          // أعلى الشمال: زوم 4x + شريط الصحة والوقود
          Positioned(
            top: 10,
            left: 12,
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _zoomActive = !_zoomActive),
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: _zoomActive ? Colors.amber : Colors.black54,
                    child: Text('4x', style: TextStyle(color: _zoomActive ? Colors.black : Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 140,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white54)),
                  child: Column(
                    children: [
                      LinearProgressIndicator(value: localHp / 100, color: Colors.pinkAccent, backgroundColor: Colors.white12, minHeight: 6),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: localFuel / 100, color: Colors.lightBlueAccent, backgroundColor: Colors.white12, minHeight: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // أعلى المنتصف واليمين: التايمر + QR + Ping
          Positioned(
            top: 12,
            left: 0,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('TIME: ${_matchTimeSec.ceil()}s', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(width: 12),
                if (widget.isHost && _qrUrl != null)
                  ElevatedButton.icon(onPressed: _showQrDialog, icon: const Icon(Icons.qr_code, size: 18), label: const Text('QR')),
                const SizedBox(width: 12),
                Text(
                  widget.isHost ? 'HOST' : 'PING: ${widget.net.currentPingMs}ms',
                  style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          // عصا الحركة والتصويب
          Positioned(left: 20, bottom: 20, child: _SimpleStick(color: Colors.lightBlueAccent, onChanged: (v) => _localMoveStick = v)),
          Positioned(right: 20, bottom: 20, child: _SimpleStick(color: Colors.redAccent, onChanged: (v) => _localAimStick = v)),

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

class _AuthoritativePainter extends CustomPainter {
  final GameMap map;
  final Offset camOffset;
  final List<Rect> walls;
  final List<_RenderFighter> fighters;
  final List<Offset> bullets;

  static final Paint _bgPaint = Paint();
  static final Paint _wallPaint = Paint();
  static final Paint _outlinePaint = Paint()..color = const Color(0xFF111827)..style = PaintingStyle.stroke..strokeWidth = 2;
  static final Paint _fighterPaint = Paint();
  static final Paint _gunPaint = Paint()..color = Colors.white..strokeWidth = 4;
  static final Paint _laserPaint = Paint()..color = Colors.redAccent.withOpacity(0.45)..strokeWidth = 1.5;
  static final Paint _bulletPaint = Paint()..color = Colors.amber;
  static final Paint _flamePaint = Paint()..color = Colors.orangeAccent;

  _AuthoritativePainter({
    required Listenable repaint,
    required this.map,
    required this.camOffset,
    required this.walls,
    required this.fighters,
    required this.bullets,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    _bgPaint.color = map == GameMap.catacombs ? const Color(0xFF3E2F1F) : (map == GameMap.snowBlind ? const Color(0xFF1E3448) : const Color(0xFF1E3A5F));
    _wallPaint.color = map == GameMap.catacombs ? const Color(0xFF8C7250) : (map == GameMap.snowBlind ? const Color(0xFF8CBCE6) : const Color(0xFF5D4C3C));

    canvas.drawRect(Offset.zero & size, _bgPaint);
    canvas.save();
    canvas.translate(-camOffset.dx, -camOffset.dy);

    for (final w in walls) {
      canvas.drawRect(w, _wallPaint);
      canvas.drawRect(w, _outlinePaint);
    }

    for (final f in fighters) {
      if (f.isFlying) canvas.drawCircle(f.pos + const Offset(0, 24), 7, _flamePaint);
      _fighterPaint.color = f.isLocal ? Colors.greenAccent : Colors.redAccent;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: f.pos, width: 26, height: 38), const Radius.circular(6)), _fighterPaint);

      final muzzle = f.pos + Offset(cos(f.aim) * 22, sin(f.aim) * 22);
      canvas.drawLine(f.pos, muzzle, _gunPaint);
      if (f.isLocal) canvas.drawLine(muzzle, f.pos + Offset(cos(f.aim) * 230, sin(f.aim) * 230), _laserPaint);
    }

    for (final b in bullets) {
      canvas.drawCircle(b, 3.5, _bulletPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AuthoritativePainter oldDelegate) => false;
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
    return GestureDetector(
      onPanUpdate: (d) {
        var delta = d.localPosition - const Offset(48, 48);
        if (delta.distance > 48) delta = Offset.fromDirection(delta.direction, 48);
        setState(() => knob = delta);
        widget.onChanged(Offset(delta.dx / 48, delta.dy / 48));
      },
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

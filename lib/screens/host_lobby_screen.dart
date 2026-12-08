import 'dart:async';
import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../strings.dart';
import '../ui/classic_menu.dart';
import '../ui/golden_menu.dart';
import 'authoritative_game_screen.dart';

// HOST MATCH LOBBY v4 - approved: black backdrop + his skull emblem, steel
// widgets on the right, player card on the left, chat button, countdown
// 5..1 after DONE, then slide-left into the match. Design canvas 1280x714.
class HostLobbyScreen extends StatefulWidget {
  const HostLobbyScreen({super.key});

  @override
  State<HostLobbyScreen> createState() => _HostLobbyScreenState();
}

class _HostLobbyScreenState extends State<HostLobbyScreen> {
  static const _mapAssets = <GameMap, String>{
    GameMap.outpost: 'assets/images/map_outpost.jpg',
    GameMap.catacombs: 'assets/images/map_catacombs.jpg',
    GameMap.snowBlind: 'assets/images/map_icebox.jpg',
    GameMap.jungle: 'assets/images/map_jungle.jpg',
    GameMap.survival: 'assets/images/map_solong.jpg',
  };
  static const _maps = <GameMap, String>{
    GameMap.outpost: 'OUTPOST',
    GameMap.catacombs: 'CATACOMBS',
    GameMap.snowBlind: 'ICEBOX',
    GameMap.jungle: 'JUNGLE',
    GameMap.survival: 'SO LONG',
  };
  int _mapIndex = 1; // CATACOMBS
  int _maxPlayers = 12;
  int _minutes = 6;
  int _seconds = 30;
  String _nickname = 'Soldier_01';
  int _countdown = 0; // 0 = not counting
  Timer? _countTimer;

  @override
  void initState() {
    super.initState();
    ProfileStorage.loadProfile().then((prof) {
      if (mounted) setState(() => _nickname = prof.nickname);
    });
  }

  @override
  void dispose() {
    _countTimer?.cancel();
    super.dispose();
  }

  GameMap get _map => _maps.keys.elementAt(_mapIndex);

  void _cycleMap(int dir) {
    setState(() => _mapIndex = (_mapIndex + dir) % _maps.length < 0
        ? _maps.length - 1
        : (_mapIndex + dir) % _maps.length);
  }

  void _cyclePlayers(int dir) {
    setState(() => _maxPlayers = (_maxPlayers + dir * 2).clamp(4, 16));
  }

  void _cycleTime(int dir) {
    setState(() {
      var total = _minutes * 60 + _seconds + dir * 30;
      total = total.clamp(60, 15 * 60);
      _minutes = total ~/ 60;
      _seconds = total % 60;
    });
  }

  // DONE starts the 5..1 countdown, then slides left into the match.
  void _start() {
    if (_countdown > 0) return;
    setState(() => _countdown = 5);
    _countTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdown <= 1) {
        t.cancel();
        _launch();
      } else {
        setState(() => _countdown -= 1);
      }
    });
  }

  void _launch() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => AuthoritativeGameScreen(
          playerName: _nickname,
          map: _map,
          net: LanNetworkService(),
          isHost: true,
          matchSeconds: _minutes * 60 + _seconds,
          maxPlayers: _maxPlayers,
        ),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );
  }

  String get _timeLabel => '${_minutes.toString().padLeft(2, '0')}:${_seconds.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_host_lobby.png'),
          DesignCanvas(
            designW: 1280,
            designH: 714,
            children: [
              // Player card, top-left.
              DPos(56, 64, 350, 110,
                  child: PanelBox(
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        const SizedBox(width: 72, height: 72, child: Image(image: AssetImage('assets/images/bust.png'))),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_nickname.toUpperCase(),
                                  style: baloo(20, Colors.white), overflow: TextOverflow.ellipsis),
                              Text(S.host, style: baloo(14, kAmber, spacing: 3)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )),
              // Map selector, right column.
              DPos(906, 76, 330, 28,
                  child: Center(child: Text(S.mapLabel(_maps[_map]!), style: baloo(19, Colors.white, spacing: 2)))),
              DPos(906, 116, 62, 58,
                  child: SlantButton(label: '<', fontSize: 26, onTap: () => _cycleMap(-1))),
              DPos(980, 103, 182, 84,
                  child: PanelBox(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(
                        _mapAssets[_map]!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(_maps[_map]!, style: baloo(14, kAmber), textAlign: TextAlign.center),
                        ),
                      ),
                    ),
                  )),
              DPos(1174, 116, 62, 58,
                  child: SlantButton(label: '>', fontSize: 26, onTap: () => _cycleMap(1))),
              // PLAYERS selector.
              DPos(906, 222, 330, 26,
                  child: Center(child: Text(S.players, style: baloo(15, Colors.white70, spacing: 3)))),
              DPos(906, 254, 62, 58,
                  child: SlantButton(label: '<', fontSize: 26, onTap: () => _cyclePlayers(-1))),
              DPos(980, 250, 182, 60,
                  child: PanelBox(
                    child: Center(child: Text('$_maxPlayers', style: baloo(28, kAmber))),
                  )),
              DPos(1174, 254, 62, 58,
                  child: SlantButton(label: '>', fontSize: 26, onTap: () => _cyclePlayers(1))),
              // TIME selector.
              DPos(906, 340, 330, 26,
                  child: Center(child: Text(S.time, style: baloo(15, Colors.white70, spacing: 3)))),
              DPos(906, 372, 62, 58,
                  child: SlantButton(label: '<', fontSize: 26, onTap: () => _cycleTime(-1))),
              DPos(980, 368, 182, 60,
                  child: PanelBox(
                    child: Center(child: Text(_timeLabel, style: baloo(28, kAmber))),
                  )),
              DPos(1174, 372, 62, 58,
                  child: SlantButton(label: '>', fontSize: 26, onTap: () => _cycleTime(1))),
              // DM + DONE.
              DPos(906, 476, 130, 58,
                  child: SlantButton(label: S.dm, fontSize: 22, onTap: () {})),
              DPos(1056, 476, 180, 58,
                  child: SlantButton(label: S.done, fontSize: 22, onTap: _start)),
              // Waiting line.
              DPos(906, 556, 330, 24,
                  child: Text(S.waitingForPlayers,
                      style: baloo(13, Colors.white70, spacing: 1), textAlign: TextAlign.right)),
              // Chat button, bottom-left.
              DPos(40, 610, 62, 62,
                  child: GestureDetector(
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: kNavy,
                        content: Text('${S.chat} - ${S.comingSoon}', style: baloo(14, kAmber)),
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C3C52),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF7894B2), width: 2),
                      ),
                      child: const Icon(Icons.chat_bubble, color: Colors.white, size: 30),
                    ),
                  )),
              DPos(24, 678, 94, 22,
                  child: Center(child: Text(S.chat, style: baloo(13, Colors.white70, spacing: 2)))),
              // BACK, top-right.
              DPos(1156, 20, 100, 44,
                  child: SlantButton(label: S.back, fontSize: 18, onTap: () => Navigator.pop(context))),
              // Countdown overlay after DONE.
              if (_countdown > 0) ...[
                DPos(340, 514, 600, 40,
                    child: Center(child: Text(S.matchStartsIn, style: baloo(22, const Color(0xFFE6E8E1), spacing: 3)))),
                DPos(540, 556, 200, 110,
                    child: Center(
                      child: Text(
                        '$_countdown',
                        style: baloo(64, const Color(0xFFFFCD50)).copyWith(
                          shadows: const [Shadow(offset: Offset(2, 3), color: Color(0xFF3C2800))],
                        ),
                      ),
                    )),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

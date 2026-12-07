import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../ui/golden_menu.dart';
import '../ui/classic_menu.dart';
import 'authoritative_game_screen.dart';

// HOST MATCH LOBBY - approved design. Design canvas 1280x714.
// DONE starts hosting (friends then find the room in LOCAL GAME).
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

  @override
  void initState() {
    super.initState();
    ProfileStorage.loadProfile().then((prof) {
      if (mounted) setState(() => _nickname = prof.nickname);
    });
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

  void _start() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthoritativeGameScreen(
          playerName: _nickname,
          map: _map,
          net: LanNetworkService(),
          isHost: true,
          matchSeconds: _minutes * 60 + _seconds,
          maxPlayers: _maxPlayers,
        ),
      ),
    );
  }

  String get _timeLabel => '${_minutes.toString().padLeft(2, '0')}:${_seconds.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2A140E),
      body: Stack(
        children: [
          const ClassicBackdrop(night: false),
          DesignCanvas(
            designW: 1280,
            designH: 714,
            children: [
              // Host chip, top-left.
              DPos(60, 60, 300, 56,
                  child: PanelBox(
                    child: Row(
                      children: [
                        const SizedBox(width: 10),
                        const SizedBox(width: 34, height: 34, child: Image(image: AssetImage('assets/images/bust.png'))),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_nickname, style: baloo(17, Colors.white), overflow: TextOverflow.ellipsis)),
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Text('HOST', style: baloo(15, kAmber)),
                        ),
                      ],
                    ),
                  )),
              // Players list panel, left.
              DPos(60, 200, 500, 360,
                  child: PanelBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                          child: Text('PLAYERS', style: baloo(20, Colors.white)),
                        ),
                        const Divider(color: kEdgeBlue, height: 2),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              const SizedBox(width: 34, height: 34, child: Image(image: AssetImage('assets/images/bust.png'))),
                              const SizedBox(width: 12),
                              Expanded(child: Text(_nickname, style: baloo(17, Colors.white), overflow: TextOverflow.ellipsis)),
                              Text('HOST', style: baloo(15, kAmber)),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            'FRIENDS JOIN FROM LOCAL GAME AFTER YOU PRESS DONE',
                            style: baloo(12, Colors.white54, spacing: 1),
                          ),
                        ),
                      ],
                    ),
                  )),
              // Map selector, right column.
              DPos(990, 224, 258, 28,
                  child: Center(child: Text(_maps[_map]!, style: baloo(20, Colors.white, spacing: 3)))),
              DPos(990, 264, 56, 56,
                  child: SlantButton(label: '<', fontSize: 26, onTap: () => _cycleMap(-1))),
              DPos(1054, 254, 130, 88,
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
              DPos(1192, 264, 56, 56,
                  child: SlantButton(label: '>', fontSize: 26, onTap: () => _cycleMap(1))),
              // PLAYERS selector.
              DPos(990, 364, 258, 26,
                  child: Center(child: Text('PLAYERS', style: baloo(15, Colors.white70, spacing: 3)))),
              DPos(990, 396, 56, 56,
                  child: SlantButton(label: '<', fontSize: 26, onTap: () => _cyclePlayers(-1))),
              DPos(1054, 392, 130, 60,
                  child: PanelBox(
                    child: Center(child: Text('$_maxPlayers', style: baloo(28, kAmber))),
                  )),
              DPos(1192, 396, 56, 56,
                  child: SlantButton(label: '>', fontSize: 26, onTap: () => _cyclePlayers(1))),
              // TIME selector.
              DPos(990, 466, 258, 26,
                  child: Center(child: Text('TIME', style: baloo(15, Colors.white70, spacing: 3)))),
              DPos(990, 498, 56, 56,
                  child: SlantButton(label: '<', fontSize: 26, onTap: () => _cycleTime(-1))),
              DPos(1054, 494, 130, 60,
                  child: PanelBox(
                    child: Center(child: Text(_timeLabel, style: baloo(28, kAmber))),
                  )),
              DPos(1192, 498, 56, 56,
                  child: SlantButton(label: '>', fontSize: 26, onTap: () => _cycleTime(1))),
              // DM + DONE.
              DPos(990, 580, 110, 54,
                  child: SlantButton(label: 'DM', fontSize: 22, onTap: () {})),
              DPos(1118, 580, 130, 54,
                  child: SlantButton(label: 'DONE', fontSize: 22, onTap: _start)),
              // Waiting line.
              DPos(930, 656, 318, 24,
                  child: Text('WAITING FOR PLAYERS TO JOIN...',
                      style: baloo(13, Colors.white70, spacing: 1), textAlign: TextAlign.right)),
              DPos(24, 640, 160, 54,
                  child: SlantButton(label: 'BACK', fontSize: 22, onTap: () => Navigator.pop(context))),
            ],
          ),
        ],
      ),
    );
  }
}

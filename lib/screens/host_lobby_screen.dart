import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../ui/golden_menu.dart';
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
      backgroundColor: kNavyDeep,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_lobby.png'),
          DesignCanvas(
            designW: 1280,
            designH: 714,
            children: [
              // Map preview panel
              DPos(60, 140, 260, 280,
                  child: PanelBox(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        _mapAssets[_map]!,
                        fit: BoxFit.contain,
                        // Until the preview art lands, show the map name.
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            _maps[_map]!,
                            style: baloo(22, kAmber),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  )),
              DPos(66, 330, 56, 56, child: OctoArrow(pointsRight: false, onTap: () => _cycleMap(-1))),
              DPos(314, 330, 56, 56, child: OctoArrow(onTap: () => _cycleMap(1))),
              // PLAYERS selector
              DPos(512, 150, 240, 84,
                  child: PanelBox(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('PLAYERS', style: baloo(15, Colors.white70, spacing: 2)),
                        Text('$_maxPlayers', style: baloo(30, kAmber)),
                      ],
                    ),
                  )),
              DPos(478, 162, 56, 56, child: OctoArrow(pointsRight: false, onTap: () => _cyclePlayers(-1))),
              DPos(746, 162, 56, 56, child: OctoArrow(onTap: () => _cyclePlayers(1))),
              // TIME selector
              DPos(512, 252, 240, 84,
                  child: PanelBox(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('TIME', style: baloo(15, Colors.white70, spacing: 2)),
                        Text(_timeLabel, style: baloo(30, kAmber)),
                      ],
                    ),
                  )),
              DPos(478, 264, 56, 56, child: OctoArrow(pointsRight: false, onTap: () => _cycleTime(-1))),
              DPos(746, 264, 56, 56, child: OctoArrow(onTap: () => _cycleTime(1))),
              // Players list panel
              DPos(782, 140, 430, 280,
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
              DPos(778, 452, 160, 60,
                  child: ChamferButton(label: 'DM', fontSize: 24, onTap: () {})),
              DPos(1052, 452, 160, 60,
                  child: ChamferButton(label: 'DONE', primary: true, fontSize: 24, onTap: _start)),
              DPos(24, 640, 160, 54,
                  child: ChamferButton(label: 'BACK', fontSize: 22, onTap: () => Navigator.pop(context))),
            ],
          ),
        ],
      ),
    );
  }
}

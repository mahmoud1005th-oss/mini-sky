import 'dart:async';
import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../ui/golden_menu.dart';
import 'authoritative_game_screen.dart';
import 'host_lobby_screen.dart';
import 'integrated_lobby_screen.dart' show QrScannerScreen;

// LOCAL GAME browser - approved design + fully automatic hotspot discovery.
// Rooms appear by host name; tap one, tap JOIN. No IP typing anywhere.
// Design canvas 1376x768.
class LocalGameScreen extends StatefulWidget {
  const LocalGameScreen({super.key});

  @override
  State<LocalGameScreen> createState() => _LocalGameScreenState();
}

class _LocalGameScreenState extends State<LocalGameScreen> {
  final LanNetworkService _net = LanNetworkService();
  final Map<String, LanRoomInfo> _rooms = {};
  final Map<String, int> _lastSeen = {};
  StreamSubscription<LanRoomInfo>? _roomSub;
  Timer? _cleanup;
  String? _selectedIp;
  String _nickname = 'Soldier_01';
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    ProfileStorage.loadProfile().then((prof) {
      if (mounted) setState(() => _nickname = prof.nickname);
    });
    _net.startDiscovery();
    _roomSub = _net.discoveredRooms.listen((room) {
      if (!mounted) return;
      setState(() {
        _rooms[room.hostIp] = room;
        _lastSeen[room.hostIp] = DateTime.now().millisecondsSinceEpoch;
        _selectedIp ??= room.hostIp;
      });
    });
    _cleanup = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || _rooms.isEmpty) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      setState(() {
        _rooms.removeWhere((ip, _) => now - (_lastSeen[ip] ?? 0) > 5000);
        if (_selectedIp != null && !_rooms.containsKey(_selectedIp)) {
          _selectedIp = _rooms.isEmpty ? null : _rooms.keys.first;
        }
      });
    });
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _cleanup?.cancel();
    _net.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final room = _rooms[_selectedIp];
    if (room == null || _joining) return;
    setState(() => _joining = true);
    final ok = await _net.joinByUrlOrIp('ws://${room.hostIp}:${room.port}', playerName: _nickname);
    if (!mounted) return;
    if (!ok) {
      setState(() => _joining = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: kNavy,
          content: Text(
            _net.roomFull ? 'ROOM IS FULL' : 'COULD NOT JOIN THAT ROOM',
            style: baloo(14, kAmber),
          ),
        ),
      );
      return;
    }
    await ProfileStorage.saveProfile(_nickname, {'build': 1});
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthoritativeGameScreen(
          playerName: _nickname,
          map: GameMap.catacombs,
          net: _net,
          isHost: false,
        ),
      ),
    );
  }

  Future<void> _scanQr() async {
    final scannedUrl = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );
    if (scannedUrl == null || !mounted) return;
    final ok = await _net.joinByUrlOrIp(scannedUrl, playerName: _nickname);
    if (!mounted) return;
    if (!ok) return;
    await ProfileStorage.saveProfile(_nickname, {'build': 1});
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthoritativeGameScreen(
          playerName: _nickname,
          map: GameMap.catacombs,
          net: _net,
          isHost: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _rooms.values.toList();
    return Scaffold(
      backgroundColor: kNavyDeep,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_local_game.png'),
          DesignCanvas(
            designW: 1376,
            designH: 768,
            children: [
              // Room list panel over his panel area
              DPos(40, 200, 720, 400,
                  child: PanelBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                          child: Text(
                            rooms.isEmpty ? 'FOUND 0 GAMES:  SEARCHING...' : 'FOUND ${rooms.length} GAME${rooms.length == 1 ? '' : 'S'}:',
                            style: baloo(22, Colors.white),
                          ),
                        ),
                        const Divider(color: kEdgeBlue, height: 2),
                        Expanded(
                          child: rooms.isEmpty
                              ? Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(color: kAmber, strokeWidth: 2.5),
                                      ),
                                      const SizedBox(width: 14),
                                      Text('LOOKING FOR HOSTS ON THIS NETWORK...', style: baloo(15, Colors.white70, spacing: 1)),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.all(10),
                                  itemCount: rooms.length,
                                  itemBuilder: (_, i) {
                                    final r = rooms[i];
                                    final sel = r.hostIp == _selectedIp;
                                    return GestureDetector(
                                      onTap: () => setState(() => _selectedIp = r.hostIp),
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(vertical: 5),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                        decoration: BoxDecoration(
                                          color: sel ? const Color(0xFF1D3A5C) : const Color(0xFF1A2940),
                                          border: Border.all(color: sel ? kAmber : kEdgeBlue, width: sel ? 2.5 : 1.5),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(r.roomName, style: baloo(18, Colors.white), overflow: TextOverflow.ellipsis),
                                            ),
                                            Text('${r.playerCount}/${r.maxPlayers}', style: baloo(16, kAmber)),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  )),
              DPos(8, 370, 56, 56, child: OctoArrow(pointsRight: false, onTap: () {})),
              DPos(776, 370, 56, 56, child: OctoArrow(onTap: () {})),
              DPos(24, 638, 180, 54,
                  child: ChamferButton(label: 'BACK', fontSize: 22, onTap: () => Navigator.pop(context))),
              DPos(898, 638, 200, 54,
                  child: ChamferButton(
                    label: _joining ? 'JOINING...' : 'JOIN',
                    primary: true,
                    fontSize: 24,
                    onTap: _rooms.isEmpty || _joining ? null : _join,
                  )),
              DPos(1122, 638, 206, 54,
                  child: ChamferButton(label: 'QR SCAN', fontSize: 22, onTap: _scanQr)),
              DPos(960, 84, 368, 84,
                  child: ChamferButton(
                    label: 'HOST',
                    primary: true,
                    fontSize: 34,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HostLobbyScreen()),
                    ),
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

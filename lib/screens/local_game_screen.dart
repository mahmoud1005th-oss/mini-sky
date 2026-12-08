import 'dart:async';
import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../strings.dart';
import '../ui/art_menu.dart';
import '../ui/golden_menu.dart';
import 'authoritative_game_screen.dart';
import 'host_lobby_screen.dart';
import 'integrated_lobby_screen.dart' show QrScannerScreen;

// LOCAL GAME browser - the owner's approved screen art: FOUND GAMES panel
// with arrows, JOIN, QR SCAN, BACK, HOST. Rooms appear by host name; the
// arrows cycle the selection, JOIN joins it. Design space 1376x768.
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

  void _cycleRoom(int dir) {
    if (_rooms.isEmpty) return;
    final ips = _rooms.keys.toList();
    final i = _selectedIp == null ? 0 : ips.indexOf(_selectedIp!);
    setState(() => _selectedIp = ips[(i + dir) % ips.length < 0
        ? ips.length - 1
        : (i + dir) % ips.length]);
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
            _net.roomFull ? S.roomFull : S.couldNotJoin,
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
    final room = _rooms[_selectedIp];
    return Scaffold(
      backgroundColor: kNavyDeep,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_local_game.png'),
          DesignCanvas(
            designW: 1376,
            designH: 768,
            children: [
              // Title.
              DPos(487, 238, 400, 64,
                  child: const ArtLabel(S.localGame, size: 42, strokeWidth: 3)),
              // FOUND GAMES panel (dynamic text).
              DPos(521, 350, 333, 115,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ArtLabel(S.foundGames(_rooms.length), size: 22),
                      const SizedBox(height: 4),
                      ArtLabel(
                        room == null
                            ? S.searching
                            : '${room.roomName}  ${room.playerCount}/${room.maxPlayers}',
                        size: 20,
                        color: room == null ? Colors.white70 : kAmber,
                      ),
                    ],
                  )),
              // Panel arrows cycle the selection.
              DPos(408, 367, 85, 79, child: ArtTap(onTap: () => _cycleRoom(-1))),
              DPos(882, 367, 85, 79, child: ArtTap(onTap: () => _cycleRoom(1))),
              // JOIN.
              DPos(521, 531, 333, 80,
                  child: artButton(
                    label: _joining ? S.joining : S.join,
                    onTap: _rooms.isEmpty || _joining ? null : _join,
                  )),
              // QR SCAN.
              DPos(582, 631, 211, 79,
                  child: artButton(label: S.qrScan, size: 34, onTap: _scanQr)),
              // BACK.
              DPos(46, 638, 196, 72,
                  child: artButton(label: S.back, size: 34, onTap: () => Navigator.pop(context))),
              // HOST.
              DPos(1133, 638, 196, 72,
                  child: artButton(
                    label: S.host,
                    size: 34,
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

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import 'authoritative_game_screen.dart';

class _DiscoveredRoomEntry {
  LanRoomInfo info;
  int lastSeenMs;
  _DiscoveredRoomEntry({required this.info, required this.lastSeenMs});
}

class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('امسح كود الغرفة (QR)')),
      body: MobileScanner(
        onDetect: (capture) {
          for (final barcode in capture.barcodes) {
            final raw = barcode.rawValue;
            if (raw != null && LanNetworkService.isPrivateLanUrl(raw)) {
              Navigator.pop(context, raw);
              break;
            }
          }
        },
      ),
    );
  }
}

class IntegratedLobbyScreen extends StatefulWidget {
  const IntegratedLobbyScreen({super.key});

  @override
  State<IntegratedLobbyScreen> createState() => _IntegratedLobbyScreenState();
}

class _IntegratedLobbyScreenState extends State<IntegratedLobbyScreen> {
  final LanNetworkService _net = LanNetworkService();
  final TextEditingController _nameCtrl = TextEditingController(text: 'Soldier_01');
  final TextEditingController _ipCtrl = TextEditingController();
  final Map<String, _DiscoveredRoomEntry> _rooms = {};

  StreamSubscription<LanRoomInfo>? _roomSub;
  Timer? _roomCleanupTimer;
  GameMap _selectedMap = GameMap.outpost;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _net.startDiscovery();

    _roomSub = _net.discoveredRooms.listen((room) {
      if (!mounted) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      setState(() {
        _rooms[room.hostIp] = _DiscoveredRoomEntry(info: room, lastSeenMs: now);
      });
    });

    // حذف الغرف القديمة اللي بطلت تبث لأكتر من 5 ثواني
    _roomCleanupTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || _rooms.isEmpty) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      setState(() {
        _rooms.removeWhere((_, entry) => now - entry.lastSeenMs > 5000);
      });
    });
  }

  Future<void> _loadProfile() async {
    final profile = await ProfileStorage.loadProfile();
    if (mounted) setState(() => _nameCtrl.text = profile.nickname);
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _roomCleanupTimer?.cancel();
    _nameCtrl.dispose();
    _ipCtrl.dispose();
    _net.dispose();
    super.dispose();
  }

  Future<void> _hostAndStart() async {
    final name = _nameCtrl.text.trim().isEmpty ? 'Host' : _nameCtrl.text.trim();
    await ProfileStorage.saveProfile(name, {'build': 1});
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthoritativeGameScreen(
          playerName: name,
          map: _selectedMap,
          net: _net,
          isHost: true,
        ),
      ),
    );
  }

  Future<void> _joinAndStart(String ipOrUrl) async {
    final name = _nameCtrl.text.trim().isEmpty ? 'Player' : _nameCtrl.text.trim();
    final ok = await _net.joinByUrlOrIp(ipOrUrl, playerName: name);
    if (!ok) {
      setState(() => _errorMsg = 'العنوان مرفوض: مسموح بعناوين الشبكات الخاصة فقط');
      return;
    }
    await ProfileStorage.saveProfile(name, {'build': 1});
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthoritativeGameScreen(
          playerName: name,
          map: _selectedMap,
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
    if (scannedUrl != null) await _joinAndStart(scannedUrl);
  }

  @override
  Widget build(BuildContext context) {
    final activeRooms = _rooms.values.map((e) => e.info).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0F141C),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      maxLength: 16,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'اسم اللاعب',
                        counterText: '',
                        labelStyle: TextStyle(color: Colors.amber),
                        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ipCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'IP محلي (192.168.43.1)',
                              hintStyle: TextStyle(color: Colors.white38),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton(onPressed: () => _joinAndStart(_ipCtrl.text), child: const Text('دخول')),
                        const SizedBox(width: 6),
                        IconButton(
                          onPressed: _scanQr,
                          icon: const Icon(Icons.qr_code_scanner, color: Colors.amber, size: 30),
                        ),
                      ],
                    ),
                    if (_errorMsg != null)
                      Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                    const SizedBox(height: 8),
                    const Text('غرف الهوتسبوت المتاحة:', style: TextStyle(color: Colors.greenAccent)),
                    Expanded(
                      child: ListView.builder(
                        itemCount: activeRooms.length,
                        itemBuilder: (_, i) {
                          final r = activeRooms[i];
                          return ListTile(
                            title: Text(r.roomName, style: const TextStyle(color: Colors.white)),
                            subtitle: Text('${r.hostIp} (${r.playerCount} لاعبين)', style: const TextStyle(color: Colors.white54)),
                            trailing: ElevatedButton(onPressed: () => _joinAndStart(r.wsUrl), child: const Text('انضمام')),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: GameMap.values.map((m) {
                        return ChoiceChip(
                          label: Text(m.name.toUpperCase()),
                          selected: _selectedMap == m,
                          onSelected: (_) => setState(() => _selectedMap = m),
                        );
                      }).toList(),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, padding: const EdgeInsets.all(16)),
                      onPressed: _hostAndStart,
                      child: const Text('إنشاء غرفة هوتسبوت وبدء اللعب', style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


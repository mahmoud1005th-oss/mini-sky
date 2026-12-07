import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../ui/golden_menu.dart';
import '../ui/classic_menu.dart';
import 'authoritative_game_screen.dart';
import 'local_game_screen.dart';

// ONLINE / LAN choice - approved design. Design canvas 1376x768.
class PlayTypeScreen extends StatefulWidget {
  const PlayTypeScreen({super.key});

  @override
  State<PlayTypeScreen> createState() => _PlayTypeScreenState();
}

class _PlayTypeScreenState extends State<PlayTypeScreen> {
  String _nickname = 'Soldier_01';

  @override
  void initState() {
    super.initState();
    ProfileStorage.loadProfile().then((prof) {
      if (mounted) setState(() => _nickname = prof.nickname);
    });
  }

  void _openSolo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthoritativeGameScreen(
          playerName: _nickname,
          map: GameMap.catacombs,
          net: LanNetworkService(),
          isHost: true,
          soloBots: 3,
        ),
      ),
    );
  }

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
              DPos(440, 230, 400, 72,
                  child: SlantButton(label: 'SOLO', fontSize: 26, onTap: _openSolo)),
              DPos(440, 330, 400, 72,
                  child: SlantButton(
                    label: 'LAN WIFI',
                    fontSize: 26,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LocalGameScreen()),
                    ),
                  )),
              DPos(24, 640, 180, 54,
                  child: SlantButton(
                    label: 'BACK',
                    fontSize: 22,
                    onTap: () => Navigator.pop(context),
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../ui/golden_menu.dart';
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
      backgroundColor: kNavyDeep,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_play_type.png'),
          DesignCanvas(
            designW: 1376,
            designH: 768,
            children: [
              DPos(24, 640, 160, 54,
                  child: ChamferButton(
                    label: 'BACK',
                    fontSize: 22,
                    onTap: () => Navigator.pop(context),
                  )),
              DPos(1150, 478, 178, 54,
                  child: ChamferButton(label: 'SOLO', fontSize: 22, onTap: _openSolo)),
              DPos(1150, 546, 178, 54,
                  child: ChamferButton(
                    label: 'LAN WIFI',
                    fontSize: 22,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LocalGameScreen()),
                    ),
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

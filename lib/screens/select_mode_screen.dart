import 'package:flutter/material.dart';
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../services/sound_service.dart';
import '../strings.dart';
import '../ui/art_menu.dart';
import '../ui/golden_menu.dart';
import 'authoritative_game_screen.dart';
import 'play_type_screen.dart';

// SELECT MODE - the owner's approved screen art. Design space 1376x768.
class SelectModeScreen extends StatefulWidget {
  const SelectModeScreen({super.key});

  @override
  State<SelectModeScreen> createState() => _SelectModeScreenState();
}

class _SelectModeScreenState extends State<SelectModeScreen> {
  String _nickname = 'Soldier_01';

  @override
  void initState() {
    super.initState();
    SoundService.startThemeMusic();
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

  void _comingSoon(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: kNavy,
        content: Text('$label - ${S.comingSoon}', style: baloo(14, kAmber)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavyDeep,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_select_mode.png'),
          DesignCanvas(
            designW: 1376,
            designH: 768,
            children: [
              // Title.
              DPos(490, 40, 400, 64,
                  child: const ArtLabel(S.selectMode, size: 42, strokeWidth: 3)),
              // Center stack.
              DPos(521, 234, 333, 79,
                  child: artButton(label: S.survivalCoop, size: 34, onTap: _openSolo)),
              DPos(521, 334, 333, 80,
                  child: artButton(
                    label: S.deathmatch,
                    size: 34,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PlayTypeScreen()),
                    ),
                  )),
              DPos(521, 433, 333, 79,
                  child: artButton(label: S.custom, size: 34, onTap: () => _comingSoon(S.custom))),
              DPos(521, 531, 333, 80,
                  child: artButton(label: S.friends, size: 34, onTap: () => _comingSoon(S.friends))),
              DPos(521, 631, 333, 79,
                  child: artButton(label: S.scores, size: 34, onTap: () => _comingSoon(S.scores))),
              // BACK.
              DPos(38, 660, 224, 81,
                  child: artButton(label: S.back, onTap: () => Navigator.pop(context))),
              // Avatar card nickname (display only here).
              DPos(1140, 382, 178, 32,
                  child: ArtLabel(_nickname.toUpperCase(), size: 22)),
            ],
          ),
        ],
      ),
    );
  }
}

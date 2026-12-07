import 'package:flutter/material.dart';
import '../app_flow.dart' show CharacterCustomizerScreen;
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../services/sound_service.dart';
import '../ui/golden_menu.dart';
import 'authoritative_game_screen.dart';
import 'play_type_screen.dart';

// SELECT MODE - approved design. Design canvas 1280x714.
class SelectModeScreen extends StatefulWidget {
  const SelectModeScreen({super.key});

  @override
  State<SelectModeScreen> createState() => _SelectModeScreenState();
}

class _SelectModeScreenState extends State<SelectModeScreen> {
  String _nickname = 'Soldier_01';
  Map<String, dynamic> _avatar = {'skin': 0xFFE0AC69, 'hair': 1, 'beard': 1, 'outfit': 0};

  @override
  void initState() {
    super.initState();
    SoundService.startThemeMusic();
    _refreshProfile();
  }

  Future<void> _refreshProfile() async {
    final prof = await ProfileStorage.loadProfile();
    if (!mounted) return;
    setState(() {
      _nickname = prof.nickname;
      if (prof.avatarJson != null) _avatar = prof.avatarJson!;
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

  Future<void> _openCustomizer() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CharacterCustomizerScreen(
          initialName: _nickname,
          initialAvatar: _avatar,
        ),
      ),
    );
    _refreshProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavyDeep,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_select_mode.png'),
          DesignCanvas(
            designW: 1280,
            designH: 714,
            children: [
              DPos(40, 478, 430, 64,
                  child: ChamferButton(
                    label: 'SURVIVAL CO-OP',
                    onTap: _openSolo,
                  )),
              DPos(40, 548, 430, 64,
                  child: ChamferButton(
                    label: 'DEATHMATCH',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PlayTypeScreen()),
                    ),
                  )),
              DPos(40, 618, 430, 56,
                  child: ChamferButton(
                    label: 'CUSTOM',
                    fontSize: 22,
                    onTap: () => showComingSoon(context),
                  )),
              DPos(480, 478, 340, 64,
                  child: ChamferButton(
                    label: 'FRIENDS',
                    onTap: () => showComingSoon(context),
                  )),
              DPos(480, 548, 340, 64,
                  child: ChamferButton(
                    label: 'SCORES',
                    onTap: () => showComingSoon(context),
                  )),
              DPos(1010, 178, 252, 257,
                  child: PlayerCard(name: _nickname, onTap: _openCustomizer)),
            ],
          ),
        ],
      ),
    );
  }
}

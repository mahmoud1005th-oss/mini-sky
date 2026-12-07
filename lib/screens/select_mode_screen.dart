import 'package:flutter/material.dart';
import '../app_flow.dart' show CharacterCustomizerScreen;
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../services/sound_service.dart';
import '../ui/golden_menu.dart';
import '../ui/classic_menu.dart';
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
      backgroundColor: const Color(0xFF2A140E),
      body: Stack(
        children: [
          const ClassicBackdrop(night: false),
          DesignCanvas(
            designW: 1280,
            designH: 714,
            children: [
              DPos(440, 150, 400, 66,
                  child: SlantButton(label: 'SURVIVAL CO-OP', fontSize: 24, onTap: _openSolo)),
              DPos(440, 230, 400, 66,
                  child: SlantButton(
                    label: 'DEATHMATCH',
                    fontSize: 24,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PlayTypeScreen()),
                    ),
                  )),
              DPos(440, 310, 400, 66,
                  child: SlantButton(
                    label: 'CUSTOM',
                    fontSize: 24,
                    onTap: () => showComingSoon(context),
                  )),
              DPos(440, 390, 400, 66,
                  child: SlantButton(
                    label: 'FRIENDS',
                    fontSize: 24,
                    onTap: () => showComingSoon(context),
                  )),
              DPos(440, 470, 400, 66,
                  child: SlantButton(
                    label: 'SCORES',
                    fontSize: 24,
                    onTap: () => showComingSoon(context),
                  )),
              DPos(48, 620, 190, 56,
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

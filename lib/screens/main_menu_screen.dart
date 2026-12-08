import 'package:flutter/material.dart';
import '../app_flow.dart' show CharacterCustomizerScreen;
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../services/sound_service.dart';
import '../strings.dart';
import '../ui/art_menu.dart';
import '../ui/golden_menu.dart';
import 'authoritative_game_screen.dart';
import 'play_type_screen.dart';
import 'select_mode_screen.dart';

// MAIN MENU - the owner's approved screen art as background, code-drawn
// labels on his baked buttons. Design space 1376x768 (the art's size).
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  String _nickname = 'Soldier_01';
  Map<String, dynamic> _avatar = {'skin': 0xFFE0AC69, 'hair': 1, 'beard': 1, 'outfit': 0};
  bool _soundOn = true;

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

  void _quickPlay() {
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

  void _infoDialog(String title, String body) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF14223A),
        title: Text(title, style: baloo(18, Colors.white)),
        content: Text(body, style: baloo(14, Colors.white70, spacing: 1)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.close, style: baloo(14, kAmber)),
          ),
        ],
      ),
    );
  }

  void _openSettings() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF14223A),
          title: Text(S.settings, style: baloo(18, Colors.white)),
          content: SwitchListTile(
            title: Text(S.musicAndSound, style: baloo(14, Colors.white70)),
            value: _soundOn,
            activeColor: kAmber,
            onChanged: (v) {
              setDlg(() => _soundOn = v);
              setState(() => _soundOn = v);
              if (v) {
                SoundService.startThemeMusic();
              } else {
                SoundService.stopThemeMusic();
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(S.close, style: baloo(14, kAmber)),
            ),
          ],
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
          const GoldenBackdrop('assets/images/bg_main_menu.jpg'),
          DesignCanvas(
            designW: 1376,
            designH: 768,
            children: [
              // Center stack (baked button rects).
              DPos(521, 234, 333, 79,
                  child: artButton(label: S.upgrade, onTap: () => _infoDialog(S.upgrade, S.comingSoon))),
              DPos(521, 334, 333, 80, child: artButton(label: S.quickPlay, onTap: _quickPlay)),
              DPos(521, 433, 333, 79,
                  child: artButton(
                    label: S.multiplayer,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PlayTypeScreen()),
                    ),
                  )),
              DPos(521, 531, 333, 80,
                  child: artButton(
                    label: S.soloPlay,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SelectModeScreen()),
                    ),
                  )),
              DPos(521, 631, 333, 79,
                  child: artButton(label: S.settings, onTap: _openSettings)),
              // Avatar card (tap to customize); nickname on the erased strip.
              DPos(1133, 218, 196, 214,
                  child: ArtTap(onTap: _openCustomizer)),
              DPos(1140, 382, 178, 32,
                  child: ArtTap(
                    onTap: _openCustomizer,
                    child: ArtLabel(_nickname.toUpperCase(), size: 22),
                  )),
              // Right column.
              DPos(1133, 452, 196, 73,
                  child: artButton(
                    label: S.login,
                    size: 30,
                    onTap: () => _infoDialog(S.login, S.comingSoon),
                  )),
              DPos(1133, 545, 196, 72,
                  child: artButton(
                    label: S.news,
                    size: 30,
                    onTap: () => _infoDialog(S.news, S.newsBody),
                  )),
              DPos(1133, 638, 196, 72,
                  child: artButton(
                    label: S.help,
                    size: 30,
                    onTap: () => _infoDialog(S.help, S.helpBody),
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_flow.dart' show CharacterCustomizerScreen;
import '../models/game_map.dart';
import '../services/lan_network_service.dart';
import '../services/profile_storage.dart';
import '../services/sound_service.dart';
import '../ui/golden_menu.dart';
import '../ui/classic_menu.dart';
import 'authoritative_game_screen.dart';
import 'play_type_screen.dart';
import 'select_mode_screen.dart';

// MAIN MENU - approved mockup D language (classic layout, our own art).
// Left stack: UPGRADE / QUICK PLAY / MULTIPLAYER / SOLO PLAY / SETTINGS.
// Right column: avatar card + HELP / ABOUT / EXIT. His golden emblem on top.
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
            child: Text('CLOSE', style: baloo(14, kAmber)),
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
          title: Text('SETTINGS', style: baloo(18, Colors.white)),
          content: SwitchListTile(
            title: Text('MUSIC + SOUND', style: baloo(14, Colors.white70)),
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
              child: Text('CLOSE', style: baloo(14, kAmber)),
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
          const ClassicBackdrop(night: true, watermark: 'MINI MALITA'),
          DesignCanvas(
            designW: 1280,
            designH: 714,
            children: [
              // His golden emblem, top center.
              DPos(462, 10, 330, 148,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset('assets/images/emblem.jpg', fit: BoxFit.cover),
                  )),
              // Left stack.
              DPos(420, 168, 415, 82,
                  child: SlantButton(label: 'UPGRADE', onTap: () => showComingSoon(context))),
              DPos(420, 266, 415, 82, child: SlantButton(label: 'QUICK PLAY', onTap: _quickPlay)),
              DPos(420, 364, 415, 82,
                  child: SlantButton(
                    label: 'MULTIPLAYER',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PlayTypeScreen()),
                    ),
                  )),
              DPos(420, 462, 415, 82,
                  child: SlantButton(
                    label: 'SOLO PLAY',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SelectModeScreen()),
                    ),
                  )),
              DPos(420, 560, 415, 82,
                  child: SlantButton(label: 'SETTINGS', onTap: _openSettings)),
              // Status line under the stack.
              DPos(420, 660, 415, 24,
                  child: Center(child: Text('OFFLINE', style: baloo(15, Colors.white70, spacing: 3)))),
              // Avatar card (tap to customize).
              DPos(1050, 165, 130, 120,
                  child: GestureDetector(
                    onTap: _openCustomizer,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C2C54),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kEdgeLight, width: 3),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Image.asset('assets/images/bust.png', fit: BoxFit.contain),
                    ),
                  )),
              DPos(1020, 293, 190, 26,
                  child: GestureDetector(
                    onTap: _openCustomizer,
                    child: Center(
                      child: Text(
                        _nickname.toUpperCase(),
                        style: baloo(16, Colors.white),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )),
              // Right column.
              DPos(1015, 352, 215, 58,
                  child: SlantButton(
                    label: 'HELP',
                    fontSize: 22,
                    onTap: () => _infoDialog(
                      'HELP',
                      'Left stick moves, right stick aims and fires. Hold fly to use the jetpack. '
                          'MULTIPLAYER: one friend hosts from LOCAL GAME, everyone else joins from the same screen. '
                          'SOLO PLAY: practice against bots.',
                    ),
                  )),
              DPos(1015, 484, 215, 58,
                  child: SlantButton(
                    label: 'ABOUT',
                    fontSize: 22,
                    onTap: () => _infoDialog(
                      'ABOUT',
                      'Mini Malita Power Blower Mod v5. Offline arena shooter: solo with bots and LAN/hotspot with friends.',
                    ),
                  )),
              DPos(1015, 612, 215, 58,
                  child: SlantButton(
                    label: 'EXIT',
                    fontSize: 22,
                    onTap: () => SystemNavigator.pop(),
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

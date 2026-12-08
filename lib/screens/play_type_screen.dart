import 'package:flutter/material.dart';
import '../services/profile_storage.dart';
import '../strings.dart';
import '../ui/art_menu.dart';
import '../ui/golden_menu.dart';
import 'local_game_screen.dart';

// ONLINE / LAN WIFI choice - the owner's approved screen art.
// ONLINE is disabled: dimmer art (baked), gray label, gold SOON under it.
// Design space 1376x768.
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavyDeep,
      body: Stack(
        children: [
          const GoldenBackdrop('assets/images/bg_play_type.jpg'),
          DesignCanvas(
            designW: 1376,
            designH: 768,
            children: [
              // ONLINE - disabled, dimmed, SOON inside the button.
              DPos(521, 334, 333, 80,
                  child: ArtTap(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const ArtLabel(S.online, size: 30, color: Color(0xFFAAB0B8)),
                        ArtLabel(S.soon, size: 18, color: kAmber, strokeWidth: 2),
                      ],
                    ),
                  )),
              // LAN WIFI.
              DPos(521, 433, 333, 79,
                  child: artButton(
                    label: S.lanWifi,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LocalGameScreen()),
                    ),
                  )),
              // BACK.
              DPos(41, 656, 223, 77,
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

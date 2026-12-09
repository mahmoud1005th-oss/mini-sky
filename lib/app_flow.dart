import 'dart:async';
import 'dart:ui' as ui;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main.dart'; // فيه IntegratedLobbyScreen و GameMap
import 'screens/authoritative_game_screen.dart';
import 'screens/main_menu_screen.dart';
import 'services/lan_network_service.dart';
import 'services/profile_storage.dart';
import 'services/sound_service.dart';

Future<void> startFullGameApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: SplashScreen(),
  ));
}

// ==========================================
// 1. شاشة البداية (Splash Screen)
// ==========================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _advanced = false;

  @override
  void initState() {
    super.initState();
    _bootApp();
  }

  Future<void> _bootApp() async {
    await SoundService.init().catchError((_) {});
    SoundService.startThemeMusic();
    await ProfileStorage.loadProfile();
    // Some devices ignore the orientation request made before runApp; ask
    // again once the activity is attached. Harmless when already landscape.
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]).catchError((_) {});
    // No auto-advance: the splash waits for a tap (per approved design).
  }

  void _goNext() {
    if (_advanced || !mounted) return;
    _advanced = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainMenuScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A2E5C),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goNext, // any tap anywhere advances to the next page
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Never an empty bar: the same art, enlarged and blurred, fills
            // whatever window shape the device gives us (portrait, wide
            // landscape, notch) behind the fitted art.
            ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Image.asset('assets/images/splash_cover.png',
                  fit: BoxFit.cover),
            ),
            const ColoredBox(color: Color(0x66001B36)),
            SafeArea(
              child: Column(
                children: [
                  // The approved splash art, whole: fitted, never cropped,
                  // so the title can never be cut off at an edge.
                  Expanded(
                    child: Image.asset(
                      'assets/images/splash_cover.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(0, 6, 0, 10),
                    child: _SplashHint(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Amber "TAP TO START" plate plus the build stamp, always inside the safe
/// area so neither is clipped on a notch or a tall/short screen.
class _SplashHint extends StatelessWidget {
  const _SplashHint();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xCC00152B),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.amber, width: 2),
          ),
          child: const Text(
            'TAP TO START',
            style: TextStyle(
              color: Colors.amber,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
            ),
          ),
        ),
        const SizedBox(height: 3),
        // Splash build stamp: must equal the CI run number of the shipped APK.
        const Text(
          'build 165',
          style: TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }
}

// ==========================================
// 3. شاشة تخصيص الشخصية (Character Customizer)
// ==========================================

class CharacterCustomizerScreen extends StatefulWidget {
  final String initialName;
  final Map<String, dynamic> initialAvatar;

  const CharacterCustomizerScreen({
    super.key,
    required this.initialName,
    required this.initialAvatar,
  });

  @override
  State<CharacterCustomizerScreen> createState() => _CharacterCustomizerScreenState();
}

class _CharacterCustomizerScreenState extends State<CharacterCustomizerScreen> {
  final List<String> _tabs = ['HAIR', 'BEARD', 'EYES', 'MOUTH', 'OUTFIT', 'HELMET', 'JETPACK'];
  int _activeTab = 0;

  late Map<String, dynamic> _avatar;
  final List<int> _skinPalette = [0xFFFFDBAC, 0xFFF1C27D, 0xFFE0AC69, 0xFFC68642, 0xFF8D5524, 0xFF5C3818];
  final List<int> _hairPalette = [0xFF1F1F1F, 0xFF4A3222, 0xFFD4A017, 0xFFB22222, 0xFFE5E7EB, 0xFF00BCD4];
  late TextEditingController _nameCtrl;
  String _emoji = '';
  static const List<String> _emojiChoices = ['', '🔥', '⚡', '👑', '💀', '🌙', '⭐', '🦅', '🐺', '🎯'];

  @override
  void initState() {
    super.initState();
    _avatar = Map<String, dynamic>.from(widget.initialAvatar);
    _nameCtrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String get _currentKey => _tabs[_activeTab].toLowerCase();

  void _randomize() {
    final rng = Random();
    setState(() {
      _avatar['skin'] = _skinPalette[rng.nextInt(_skinPalette.length)];
      _avatar['hairColor'] = _hairPalette[rng.nextInt(_hairPalette.length)];
      _avatar['beardColor'] = _hairPalette[rng.nextInt(_hairPalette.length)];
      for (final t in _tabs) {
        _avatar[t.toLowerCase()] = rng.nextInt(12);
      }
    });
  }

  Future<void> _saveAndExit() async {
    // Locked spec: free character naming (Arabic must work) + optional emoji
    // next to the name; the saved name is what they enter the game with.
    var name = _nameCtrl.text.trim();
    if (name.isEmpty) name = widget.initialName;
    final display = _emoji.isEmpty ? name : '$_emoji $name';
    await ProfileStorage.saveProfile(display, _avatar);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final selectedId = _avatar[_currentKey] as int? ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0E131B),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // الشمال: المعاينة المباشرة + لون البشرة + Randomize
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      maxLength: 20,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Your name',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: const Color(0xFF182230),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white24),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      children: _emojiChoices.map((e) {
                        final active = _emoji == e;
                        return GestureDetector(
                          onTap: () => setState(() => _emoji = e),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: const Color(0xFF182230),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: active ? Colors.amber : Colors.white24,
                                  width: active ? 2.5 : 1),
                            ),
                            child: Center(
                              child: Text(e.isEmpty ? 'Ø' : e,
                                  style: TextStyle(
                                      fontSize: 15,
                                      color: e.isEmpty ? Colors.white38 : Colors.white)),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 150,
                      width: 150,
                      decoration: BoxDecoration(
                        color: const Color(0xFF182230),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 34,
                              backgroundColor: Color(_avatar['skin'] as int? ?? 0xFFE0AC69),
                              child: Icon(
                                Icons.face,
                                size: 42,
                                color: Color(_avatar['hairColor'] as int? ?? 0xFF1F1F1F),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _emoji.isEmpty
                                  ? _nameCtrl.text.trim()
                                  : '$_emoji ${_nameCtrl.text.trim()}',
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Outfit: ${_avatar['outfit'] ?? 0} | Jet: ${_avatar['jetpack'] ?? 1}',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      children: _skinPalette.map((c) {
                        final active = _avatar['skin'] == c;
                        return GestureDetector(
                          onTap: () => setState(() => _avatar['skin'] = c),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(c),
                              border: Border.all(color: active ? Colors.amber : Colors.white24, width: active ? 3 : 1),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
                      onPressed: _randomize,
                      icon: const Icon(Icons.casino, color: Colors.white),
                      label: const Text('RANDOMIZE', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              // اليمين: التبويبات + شبكة العناصر + ألوان الشعر/الدقن المستقلة
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(_tabs.length, (i) {
                          final active = i == _activeTab;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(_tabs[i]),
                              selected: active,
                              selectedColor: Colors.amber,
                              onSelected: (_) => setState(() => _activeTab = i),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: 12,
                        itemBuilder: (_, idx) {
                          final isSelected = selectedId == idx;
                          return GestureDetector(
                            onTap: () => setState(() => _avatar[_currentKey] = idx),
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A2433),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: isSelected ? Colors.amber : Colors.white12, width: isSelected ? 2.5 : 1),
                              ),
                              child: Center(
                                child: Text(
                                  idx == 0 ? 'NONE' : '${_tabs[_activeTab]}\n#$idx',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: idx == 0 ? Colors.redAccent : Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (_currentKey == 'hair' || _currentKey == 'beard')
                          Row(
                            children: _hairPalette.map((c) {
                              final colorKey = _currentKey == 'hair' ? 'hairColor' : 'beardColor';
                              final active = _avatar[colorKey] == c;
                              return GestureDetector(
                                onTap: () => setState(() => _avatar[colorKey] = c),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(c),
                                    border: Border.all(color: active ? Colors.amber : Colors.white24, width: active ? 2.5 : 1),
                                  ),
                                ),
                              );
                            }).toList(),
                          )
                        else
                          const SizedBox.shrink(),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          onPressed: _saveAndExit,
                          icon: const Icon(Icons.check, color: Colors.white),
                          label: const Text('SAVE AVATAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ],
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

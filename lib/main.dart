import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'game.dart';
import 'render.dart';
export 'models/game_map.dart';
export 'screens/integrated_lobby_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MiniSkyApp());
}

class MiniSkyApp extends StatelessWidget {
  const MiniSkyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mini Sky',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const GamePage(),
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});
  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin {
  final Game game = Game();
  final ChangeNotifier repaint = ChangeNotifier();
  late final Ticker ticker;
  Duration last = Duration.zero;

  // pointerId -> zone: L (move stick), R (aim stick), F (fire)
  final Map<int, String> zones = {};

  @override
  void initState() {
    super.initState();
    ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - last).inMicroseconds / 1e6;
    last = elapsed;
    game.update(dt);
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    repaint.notifyListeners();
  }

  @override
  void dispose() {
    ticker.dispose();
    repaint.dispose();
    super.dispose();
  }

  String _zoneFor(Offset pos) {
    if ((pos - game.fireBtn).distance < 60) return 'F';
    if ((pos - game.gasBtn).distance < 42) return 'GAS';
    if ((pos - game.conBtn).distance < 42) return 'CON';
    if ((pos - game.melBtn).distance < 42) return 'MEL';
    if ((pos - game.rBase).distance < 110) return 'R';
    if ((pos - game.lBase).distance < 110) return 'L';
    // fallback: bottom-left half -> move, bottom-right half -> aim
    if (pos.dy > game.view.height * 0.4) {
      return pos.dx < game.view.width / 2 ? 'L' : 'R';
    }
    return '';
  }

  void _down(PointerDownEvent e) {
    final z = _zoneFor(e.localPosition);
    if (z.isEmpty) return;
    zones[e.pointer] = z;
    if (z == 'F') {
      game.pressFire();
    } else if (z == 'GAS') {
      game.pressGrenade(GrenadeKind.gas);
    } else if (z == 'CON') {
      game.pressGrenade(GrenadeKind.contact);
    } else if (z == 'MEL') {
      game.pressMelee();
    } else if (z == 'L') {
      game.lActive = true;
      game.lVal = _stickVal(e.localPosition, game.lBase);
    } else if (z == 'R') {
      game.rActive = true;
      game.rVal = _stickVal(e.localPosition, game.rBase);
    }
  }

  void _move(PointerMoveEvent e) {
    final z = zones[e.pointer];
    if (z == 'L') {
      game.lVal = _stickVal(e.localPosition, game.lBase);
    } else if (z == 'R') {
      game.rVal = _stickVal(e.localPosition, game.rBase);
    }
  }

  void _up(int pointer) {
    final z = zones.remove(pointer);
    if (z == 'L') {
      game.lActive = false;
      game.lVal = Offset.zero;
    } else if (z == 'R') {
      game.rActive = false;
      game.rVal = Offset.zero;
    }
  }

  Offset _stickVal(Offset pos, Offset base) {
    final d = pos - base;
    final dist = d.distance;
    if (dist < 1) return Offset.zero;
    final m = (dist / 72).clamp(0.0, 1.0);
    return d / dist * m;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(builder: (context, constraints) {
        game.view = Size(constraints.maxWidth, constraints.maxHeight);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: (e) => _up(e.pointer),
          onPointerCancel: (e) => _up(e.pointer),
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: GamePainter(game, repaint),
            ),
          ),
        );
      }),
    );
  }
}

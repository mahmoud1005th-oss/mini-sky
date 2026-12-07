import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:web_socket_channel/io.dart';

enum LanConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  hostDisconnected,
}

class LanRoomInfo {
  final String roomName;
  final String hostIp;
  final int port;
  final int playerCount;
  final int maxPlayers;

  LanRoomInfo({
    required this.roomName,
    required this.hostIp,
    required this.port,
    required this.playerCount,
    this.maxPlayers = 12,
  });

  String get wsUrl => 'ws://$hostIp:$port';
}

class _TimedSnapshot {
  final int serverTimeMs;
  final Offset pos;
  final double aimAngle;
  final double hp;
  final bool isFlying;
  final int kills;
  final int deaths;

  _TimedSnapshot({
    required this.serverTimeMs,
    required this.pos,
    required this.aimAngle,
    required this.hp,
    required this.isFlying,
    required this.kills,
    required this.deaths,
  });
}

class RemoteFighterBuffer {
  final List<_TimedSnapshot> _snapshots = [];
  Offset renderPos = Offset.zero;
  double renderAim = 0;
  double hp = 100;
  bool isFlying = false;
  int kills = 0;
  int deaths = 0;

  void pushSnapshot(
    int serverTimeMs,
    Offset pos,
    double aim,
    double newHp,
    bool flying,
    int newKills,
    int newDeaths,
  ) {
    _snapshots.add(_TimedSnapshot(
      serverTimeMs: serverTimeMs,
      pos: pos,
      aimAngle: aim,
      hp: newHp,
      isFlying: flying,
      kills: newKills,
      deaths: newDeaths,
    ));
    if (_snapshots.length > 5) _snapshots.removeAt(0);
    hp = newHp;
    isFlying = flying;
    kills = newKills;
    deaths = newDeaths;
  }

  void sampleAt(int clientNowMs, int clockOffsetMs) {
    if (_snapshots.isEmpty) return;
    if (_snapshots.length == 1) {
      renderPos = _snapshots.first.pos;
      renderAim = _snapshots.first.aimAngle;
      return;
    }

    final targetTime = (clientNowMs + clockOffsetMs) - 100;
    _TimedSnapshot a = _snapshots.first;
    _TimedSnapshot b = _snapshots.last;
    for (int i = 0; i < _snapshots.length - 1; i++) {
      if (_snapshots[i].serverTimeMs <= targetTime &&
          _snapshots[i + 1].serverTimeMs >= targetTime) {
        a = _snapshots[i];
        b = _snapshots[i + 1];
        break;
      }
    }

    final span = (b.serverTimeMs - a.serverTimeMs).clamp(1, 1000);
    final t = ((targetTime - a.serverTimeMs) / span).clamp(0.0, 1.0);
    renderPos = Offset.lerp(a.pos, b.pos, t)!;
    renderAim = a.aimAngle + (b.aimAngle - a.aimAngle) * t;
  }
}

class _ClientSession {
  final String playerId;
  String name;
  final WebSocket socket;
  int lastSeenMs;
  int msgCountWindow = 0;
  int windowStartMs = 0;
  final Map<String, Map<String, dynamic>> lastSent = {};

  _ClientSession({
    required this.playerId,
    required this.name,
    required this.socket,
    required this.lastSeenMs,
    this.windowStartMs = 0,
  });
}

class LanNetworkService with WidgetsBindingObserver {
  static const int wsPort = 8080;
  static const int udpPort = 8888;
  static const int maxIncomingBytes = 4096;
  static const int maxMsgsPerSec = 35;
  static const int hostTickMs = 50; // 20Hz ثابت
  static const int timeoutMs = 6000; // 6 ثواني للطرفين
  static const MethodChannel _multicastChannel = MethodChannel('com.game/lan_multicast');

  HttpServer? _server;
  RawDatagramSocket? _hostBroadcastSocket;
  RawDatagramSocket? _discoverySocket;

  Timer? _broadcastTimer;
  Timer? _tickTimer;
  Timer? _watchdogTimer;
  Timer? _clientWatchdogTimer;
  Timer? _pingTimer;

  final Map<WebSocket, _ClientSession> _sessions = {};
  final Map<String, String> _knownPlayerIds = {};
  int _nextPlayerNum = 2;
  int _tickCounter = 0;

  IOWebSocketChannel? _clientChannel;
  String? _lastConnectedUrl;
  final String _clientUuid = 'u_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}';
  String _clientName = 'Soldier';
  String? assignedPlayerId;

  int _reconnectAttempts = 0;
  bool _manualDisconnect = false;
  bool _isHost = false;

  int currentPingMs = 0;
  int clockOffsetMs = 0;
  int _lastPingSentMs = 0;
  int _lastHostMsgMs = 0;

  final StreamController<LanRoomInfo> _discoveredRoomsCtrl =
      StreamController<LanRoomInfo>.broadcast();
  Stream<LanRoomInfo> get discoveredRooms => _discoveredRoomsCtrl.stream;

  final StreamController<Map<String, dynamic>> _incomingMsgCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get incomingMessages => _incomingMsgCtrl.stream;

  final StreamController<LanConnectionStatus> _statusCtrl =
      StreamController<LanConnectionStatus>.broadcast();
  Stream<LanConnectionStatus> get connectionStatus => _statusCtrl.stream;

  String? hostIpAddress;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_isHost) WakelockPlus.enable();
      _setMulticastLock(true);
    } else if (state == AppLifecycleState.paused) {
      if (!_isHost) _setMulticastLock(false);
    }
  }

  Future<void> _setMulticastLock(bool acquire) async {
    if (!Platform.isAndroid) return;
    try {
      await _multicastChannel.invokeMethod(acquire ? 'acquire' : 'release');
    } catch (_) {}
  }

  static bool isPrivateLanUrl(String input) {
    final clean = input.trim();
    final uri = Uri.tryParse(clean.startsWith('ws://') ? clean : 'ws://$clean:$wsPort');
    if (uri == null || uri.host.isEmpty) return false;
    final parts = uri.host.split('.');
    if (parts.length != 4) return false;
    final a = int.tryParse(parts[0]);
    final b = int.tryParse(parts[1]);
    final c = int.tryParse(parts[2]);
    final d = int.tryParse(parts[3]);
    if (a == null || b == null || c == null || d == null) return false;
    if (a == 10) return true;
    if (a == 192 && b == 168) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    return false;
  }

  // --- 1. تشغيل المضيف ---
  /// Host-configured cap (lobby PLAYERS selector). Host counts as one.
  int maxPlayers = 12;

  bool _roomFull = false;
  bool get roomFull => _roomFull;

  Future<String> startHostRoom(
    String roomName,
    Map<String, dynamic> Function() buildFullState,
  ) async {
    _isHost = true;
    assignedPlayerId = 'p1';
    WidgetsBinding.instance.addObserver(this);
    await WakelockPlus.enable();
    await _setMulticastLock(true);

    final ipInfo = await _findBestHotspotIp();
    hostIpAddress = ipInfo.ip;
    final subnetBroadcast = ipInfo.subnetBroadcast;

    _server = await HttpServer.bind(InternetAddress.anyIPv4, wsPort);
    _server!.listen((HttpRequest req) async {
      if (WebSocketTransformer.isUpgradeRequest(req)) {
        final socket = await WebSocketTransformer.upgrade(req);
        socket.listen(
          (raw) => _handleHostIncoming(raw, socket, buildFullState),
          onDone: () => _removeSocket(socket, broadcastLeft: true),
          onError: (_) => _removeSocket(socket, broadcastLeft: true),
        );
      }
    });

    _hostBroadcastSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    _hostBroadcastSocket!.broadcastEnabled = true;
    _broadcastTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final bytes = utf8.encode(jsonEncode({
        'room': roomName,
        'ip': hostIpAddress,
        'port': wsPort,
        'count': _sessions.length + 1,
        'max': maxPlayers,
      }));
      _hostBroadcastSocket?.send(bytes, InternetAddress('255.255.255.255'), udpPort);
      if (subnetBroadcast != null) {
        _hostBroadcastSocket?.send(bytes, InternetAddress(subnetBroadcast), udpPort);
      }
    });

    _tickTimer = Timer.periodic(const Duration(milliseconds: hostTickMs), (_) {
      if (_sessions.isEmpty) return;
      _tickCounter++;
      final isKeyframe = (_tickCounter % 20 == 0);
      final full = buildFullState();
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      for (final session in List<_ClientSession>.from(_sessions.values)) {
        if (session.socket.readyState != WebSocket.open) continue;
        final msg = _buildStatePacketForSession(session, full, nowMs, isKeyframe);
        if (msg != null) session.socket.add(msg);
      }
    });

    _watchdogTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final session in List<_ClientSession>.from(_sessions.values)) {
        if (now - session.lastSeenMs > timeoutMs) {
          session.socket.close();
          _removeSocket(session.socket, broadcastLeft: true);
        }
      }
    });

    _statusCtrl.add(LanConnectionStatus.connected);
    return 'ws://$hostIpAddress:$wsPort';
  }

  Map<String, dynamic> _quantizePlayers(Map<String, Map<String, dynamic>> rawPlayers) {
    final out = <String, dynamic>{};
    rawPlayers.forEach((id, curr) {
      out[id] = <String, dynamic>{
        'x': (curr['x'] as double).round(),
        'y': (curr['y'] as double).round(),
        'a': ((curr['a'] as double) * 100).round(),
        'hp': (curr['hp'] as double).round(),
        'fly': curr['fly'] as bool,
        'k': curr['k'] as int,
        'd': curr['d'] as int,
      };
    });
    return out;
  }

  String? _buildStatePacketForSession(
    _ClientSession session,
    Map<String, dynamic> full,
    int nowMs,
    bool forceKeyframe,
  ) {
    final quantized = _quantizePlayers(full['players'] as Map<String, Map<String, dynamic>>);
    final outPlayers = <String, dynamic>{};

    quantized.forEach((id, compact) {
      final mapVal = compact as Map<String, dynamic>;
      if (forceKeyframe || session.lastSent[id] == null) {
        outPlayers[id] = mapVal;
        session.lastSent[id] = mapVal;
      } else {
        final prev = session.lastSent[id]!;
        final diff = <String, dynamic>{};
        mapVal.forEach((k, v) {
          if (prev[k] != v) diff[k] = v;
        });
        if (diff.isNotEmpty) {
          outPlayers[id] = diff;
          session.lastSent[id] = mapVal;
        }
      }
    });

    final bullets = full['bullets'] as List<dynamic>? ?? [];
    if (outPlayers.isEmpty && bullets.isEmpty && !forceKeyframe) return null;

    return jsonEncode({
      'type': forceKeyframe ? 'keyframe' : 'state',
      't': nowMs,
      'timeSec': full['timeSec'],
      'players': outPlayers,
      if (bullets.isNotEmpty) 'bullets': bullets,
    });
  }

  void _handleHostIncoming(
    dynamic raw,
    WebSocket socket,
    Map<String, dynamic> Function() buildFullState,
  ) {
    if (raw is! String || raw.length > maxIncomingBytes) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['type'] is! String) return;
      final type = decoded['type'] as String;
      final now = DateTime.now().millisecondsSinceEpoch;

      if (type == 'join') {
        final uuid = (decoded['uuid'] is String) ? decoded['uuid'] as String : 'anon_$now';
        String rawName = (decoded['name'] is String) ? (decoded['name'] as String).trim() : 'Soldier';
        if (rawName.length > 16) rawName = rawName.substring(0, 16);

        // Room cap from the lobby PLAYERS selector: host counts as one seat.
        // Known uuids are rejoins and always keep their seat.
        if (!_knownPlayerIds.containsKey(uuid) && _sessions.length + 1 >= maxPlayers) {
          socket.add(jsonEncode({'type': 'room_full'}));
          socket.close();
          return;
        }

        final assignedId = _knownPlayerIds.putIfAbsent(uuid, () => 'p${_nextPlayerNum++}');

        // إغلاق السوكيت القديم لنفس الـ playerId فوراً بدون إرسال player_left
        final oldSockets = _sessions.entries
            .where((e) => e.value.playerId == assignedId)
            .map((e) => e.key)
            .toList();
        for (final oldSock in oldSockets) {
          _sessions.remove(oldSock);
          oldSock.close();
        }

        final session = _ClientSession(
          playerId: assignedId,
          name: rawName,
          socket: socket,
          lastSeenMs: now,
          windowStartMs: now,
        );
        _sessions[socket] = session;

        final full = buildFullState();
        final quantized = _quantizePlayers(full['players'] as Map<String, Map<String, dynamic>>);
        socket.add(jsonEncode({
          'type': 'welcome',
          'playerId': assignedId,
          't': now,
          'timeSec': full['timeSec'],
          'players': quantized,
        }));
        _incomingMsgCtrl.add({'type': 'player_joined', 'playerId': assignedId, 'name': rawName});
        return;
      }

      final session = _sessions[socket];
      if (session == null) return;
      session.lastSeenMs = now;

      // تحديد معدل رسائل العميل في الثانية
      if (now - session.windowStartMs > 1000) {
        session.windowStartMs = now;
        session.msgCountWindow = 0;
      }
      session.msgCountWindow++;
      if (session.msgCountWindow > maxMsgsPerSec) return;

      if (type == 'ping') {
        socket.add(jsonEncode({'type': 'pong', 'clientT': decoded['t'], 'serverT': now}));
        return;
      }

      decoded['playerId'] = session.playerId;
      _incomingMsgCtrl.add(decoded);
    } catch (_) {}
  }

  void _removeSocket(WebSocket socket, {required bool broadcastLeft}) {
    final removed = _sessions.remove(socket);
    if (removed != null && broadcastLeft) {
      final msg = {'type': 'player_left', 'playerId': removed.playerId};
      _incomingMsgCtrl.add(msg);
      final encoded = jsonEncode(msg);
      for (final s in List<_ClientSession>.from(_sessions.values)) {
        if (s.socket.readyState == WebSocket.open) {
          s.socket.add(encoded);
        }
      }
    }
  }

  // --- 2. البحث بـ UDP ---
  Future<void> startDiscovery() async {
    await _setMulticastLock(true);
    _discoverySocket?.close();
    _discoverySocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, udpPort);
    _discoverySocket!.listen((event) {
      if (event != RawSocketEvent.read) return;
      final dg = _discoverySocket!.receive();
      if (dg == null || dg.data.length > maxIncomingBytes) return;
      try {
        final data = jsonDecode(utf8.decode(dg.data));
        if (data is Map<String, dynamic> &&
            data['room'] is String &&
            data['ip'] is String &&
            data['port'] is int &&
            isPrivateLanUrl(data['ip'] as String)) {
          _discoveredRoomsCtrl.add(LanRoomInfo(
            roomName: data['room'] as String,
            hostIp: data['ip'] as String,
            port: data['port'] as int,
            playerCount: (data['count'] as int?) ?? 1,
            maxPlayers: (data['max'] as int?) ?? 12,
          ));
        }
      } catch (_) {}
    });
  }

  // --- 3. اتصال العميل ---
  Future<bool> joinByUrlOrIp(String input, {required String playerName}) async {
    if (!isPrivateLanUrl(input)) return false;
    _isHost = false;
    _clientName = playerName.length > 16 ? playerName.substring(0, 16) : playerName;
    _manualDisconnect = false;
    _reconnectAttempts = 0;
    _roomFull = false;
    assignedPlayerId = null;

    final clean = input.trim();
    final url = clean.startsWith('ws://') ? clean : 'ws://$clean:$wsPort';
    _lastConnectedUrl = url;
    await _connectClient(url);
    // Wait for the host's verdict: 'welcome' seats us, 'room_full' rejects us.
    final sw = Stopwatch()..start();
    while (assignedPlayerId == null && !_roomFull && sw.elapsed < const Duration(seconds: 4)) {
      await Future.delayed(const Duration(milliseconds: 50));
    }
    if (_roomFull || assignedPlayerId == null) {
      _manualDisconnect = true;
      try { await _clientChannel?.sink.close(); } catch (_) {}
      return false;
    }
    return true;
  }

  Future<void> _connectClient(String url) async {
    _statusCtrl.add(_reconnectAttempts == 0
        ? LanConnectionStatus.connecting
        : LanConnectionStatus.reconnecting);

    try {
      final ws = await WebSocket.connect(url).timeout(const Duration(seconds: 4));
      _clientChannel = IOWebSocketChannel(ws);
      _reconnectAttempts = 0;
      _lastHostMsgMs = DateTime.now().millisecondsSinceEpoch;

      sendClientPayload({'type': 'join', 'uuid': _clientUuid, 'name': _clientName});
      _startPingLoop();
      _startClientWatchdog();

      _clientChannel!.stream.listen(
        (raw) => _handleClientIncoming(raw),
        onDone: _handleClientDrop,
        onError: (_) => _handleClientDrop(),
      );
    } catch (_) {
      _handleClientDrop();
    }
  }

  void _startClientWatchdog() {
    _clientWatchdogTimer?.cancel();
    _clientWatchdogTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastHostMsgMs > timeoutMs) {
        _clientChannel?.sink.close();
        _handleClientDrop();
      }
    });
  }

  void _handleClientIncoming(dynamic raw) {
    if (raw is! String || raw.length > maxIncomingBytes) return;
    _lastHostMsgMs = DateTime.now().millisecondsSinceEpoch;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['type'] is! String) return;
      final type = decoded['type'] as String;

      if (type == 'room_full') {
        _roomFull = true;
        _manualDisconnect = true;
        _statusCtrl.add(LanConnectionStatus.disconnected);
        return;
      }

      if (type == 'welcome') {
        assignedPlayerId = decoded['playerId'] as String?;
        final serverT = decoded['t'] as int? ?? _lastHostMsgMs;
        clockOffsetMs = serverT - _lastHostMsgMs;
        _statusCtrl.add(LanConnectionStatus.connected);
        _incomingMsgCtrl.add(decoded);
        return;
      }

      if (type == 'pong') {
        final clientT = decoded['clientT'] as int? ?? _lastPingSentMs;
        final serverT = decoded['serverT'] as int? ?? _lastHostMsgMs;
        currentPingMs = (_lastHostMsgMs - clientT).clamp(0, 999);
        clockOffsetMs = (serverT + (currentPingMs ~/ 2)) - _lastHostMsgMs;
        return;
      }

      _incomingMsgCtrl.add(decoded);
    } catch (_) {}
  }

  void _handleClientDrop() {
    _pingTimer?.cancel();
    _clientWatchdogTimer?.cancel();
    if (_manualDisconnect) {
      _statusCtrl.add(LanConnectionStatus.disconnected);
      return;
    }
    if (_reconnectAttempts < 3 && _lastConnectedUrl != null) {
      _reconnectAttempts++;
      _statusCtrl.add(LanConnectionStatus.reconnecting);
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!_manualDisconnect) _connectClient(_lastConnectedUrl!);
      });
    } else {
      _statusCtrl.add(LanConnectionStatus.hostDisconnected);
    }
  }

  void _startPingLoop() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _lastPingSentMs = DateTime.now().millisecondsSinceEpoch;
      sendClientPayload({'type': 'ping', 't': _lastPingSentMs});
    });
  }

  void sendClientPayload(Map<String, dynamic> payload) {
    _clientChannel?.sink.add(jsonEncode(payload));
  }

  Future<({String ip, String? subnetBroadcast})> _findBestHotspotIp() async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    String? fallbackIp;

    for (final iface in interfaces) {
      final name = iface.name.toLowerCase();
      if (name.contains('rmnet') || name.contains('ccmni') || name.contains('tun')) {
        continue;
      }
      for (final addr in iface.addresses) {
        if (addr.isLoopback) continue;
        final isWifiOrAp = name.contains('wlan') ||
            name.contains('ap') ||
            name.contains('swlan') ||
            name.contains('en0');
        if (isWifiOrAp) {
          return (ip: addr.address, subnetBroadcast: _toSubnetBroadcast(addr.address));
        }
        fallbackIp ??= addr.address;
      }
    }

    final chosen = fallbackIp ?? '192.168.43.1';
    return (ip: chosen, subnetBroadcast: _toSubnetBroadcast(chosen));
  }

  String? _toSubnetBroadcast(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return null;
    return '${parts[0]}.${parts[1]}.${parts[2]}.255';
  }

  /// إنهاء الجلسة الحالية فقط مع بقاء خدمة الشبكة صالحة للمباراة القادمة في اللوبي
  Future<void> stopSession() async {
    _manualDisconnect = true;
    _broadcastTimer?.cancel();
    _tickTimer?.cancel();
    _watchdogTimer?.cancel();
    _clientWatchdogTimer?.cancel();
    _pingTimer?.cancel();
    _hostBroadcastSocket?.close();
    _hostBroadcastSocket = null;
    for (final s in List<WebSocket>.from(_sessions.keys)) {
      await s.close();
    }
    _sessions.clear();
    await _server?.close(force: true);
    _server = null;
    await _clientChannel?.sink.close();
    _clientChannel = null;
    _isHost = false;
    await WakelockPlus.disable();
  }

  Future<void> dispose() async {
    await stopSession();
    _discoverySocket?.close();
    await _discoveredRoomsCtrl.close();
    await _incomingMsgCtrl.close();
    await _statusCtrl.close();
    WidgetsBinding.instance.removeObserver(this);
    await _setMulticastLock(false);
  }
}

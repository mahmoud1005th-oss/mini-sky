// All user-facing strings for the menu flow in one place.
// To swap language later, edit this file only - no code changes needed.
// English (simplified) is the shipping language, matching the owner's
// approved reference screens word for word.
class S {
  S._();

  // Main menu
  static const String upgrade = 'UPGRADE';
  static const String quickPlay = 'QUICK PLAY';
  static const String multiplayer = 'MULTIPLAYER';
  static const String soloPlay = 'SOLO PLAY';
  static const String settings = 'SETTINGS';
  static const String login = 'LOGIN';
  static const String news = 'NEWS';
  static const String help = 'HELP';
  static const String close = 'CLOSE';
  static const String musicAndSound = 'MUSIC + SOUND';

  // Play type
  static const String online = 'ONLINE';
  static const String soon = 'SOON';
  static const String lanWifi = 'LAN WIFI';
  static const String back = 'BACK';

  // Local game
  static const String localGame = 'LOCAL GAME';
  static const String join = 'JOIN';
  static const String joining = 'JOINING...';
  static const String qrScan = 'QR SCAN';
  static const String host = 'HOST';
  static const String searching = 'SEARCHING...';
  static const String roomFull = 'ROOM IS FULL';
  static const String couldNotJoin = 'COULD NOT JOIN THAT ROOM';
  static String foundGames(int n) =>
      n == 0 ? 'FOUND 0 GAMES:' : 'FOUND $n GAME${n == 1 ? '' : 'S'}:';

  // Select mode
  static const String selectMode = 'SELECT MODE';
  static const String survivalCoop = 'SURVIVAL CO-OP';
  static const String deathmatch = 'DEATHMATCH';
  static const String custom = 'CUSTOM';
  static const String friends = 'FRIENDS';
  static const String scores = 'SCORES';

  // Host lobby
  static const String players = 'PLAYERS';
  static const String time = 'TIME';
  static const String dm = 'DM';
  static const String done = 'DONE';
  static const String matchStartsIn = 'MATCH STARTS IN';
  static const String waitingForPlayers = 'WAITING FOR PLAYERS...';
  static const String chat = 'CHAT';
  static const String ready = 'READY';
  static const String notReady = 'NOT READY';
  static String mapLabel(String mapName) => 'MAP: $mapName';

  // Shared
  static const String comingSoon = 'COMING SOON';
  static const String helpBody =
      'Left stick moves, right stick aims and fires. Hold fly to use the jetpack. '
      'MULTIPLAYER: one friend hosts from LOCAL GAME, everyone else joins from the same screen. '
      'SOLO PLAY: practice against bots.';
  static const String newsBody =
      'Mini Malita Power Blower Mod v5. Offline arena shooter: solo with bots and LAN/hotspot with friends.';
}

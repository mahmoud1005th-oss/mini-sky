import 'package:flutter/material.dart';

class MatchResultRow {
  final String name;
  final int kills;
  final int deaths;
  final bool isLocalPlayer;

  MatchResultRow({
    required this.name,
    required this.kills,
    required this.deaths,
    this.isLocalPlayer = false,
  });
}

class EndMatchScreen extends StatelessWidget {
  final List<MatchResultRow> results;
  final VoidCallback onPlayAgain;
  final VoidCallback onExitToLobby;

  const EndMatchScreen({
    super.key,
    required this.results,
    required this.onPlayAgain,
    required this.onExitToLobby,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = List<MatchResultRow>.from(results)
      ..sort((a, b) => b.kills.compareTo(a.kills));
    final bool isVictory = sorted.isNotEmpty && sorted.first.isLocalPlayer;

    return Scaffold(
      backgroundColor: const Color(0xFF0E131A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                isVictory ? 'VICTORY!' : 'DEFEAT',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: isVictory ? Colors.amber : Colors.redAccent,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (_, i) {
                    final r = sorted[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: r.isLocalPlayer ? Colors.green.withOpacity(0.18) : const Color(0xFF18202C),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: i == 0 ? Colors.amber : Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Text('#${i + 1}', style: TextStyle(color: i == 0 ? Colors.amber : Colors.white54, fontWeight: FontWeight.bold, fontSize: 18)),
                          const SizedBox(width: 16),
                          Text(r.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          const Spacer(),
                          Text('Kills: ${r.kills}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 20),
                          Text('Deaths: ${r.deaths}', style: const TextStyle(color: Colors.redAccent)),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey, padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12)),
                    onPressed: onExitToLobby,
                    child: const Text('LOBBY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12)),
                    onPressed: onPlayAgain,
                    child: const Text('PLAY AGAIN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

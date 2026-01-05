import 'package:flutter/material.dart';
import 'dart:io';
import '../models/player.dart';

class PlayerStatsScreen extends StatelessWidget {
  final Player player;

  const PlayerStatsScreen({Key? key, required this.player}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(player.name),
        backgroundColor: const Color(0xFF1A2C42),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Avatar Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF1A2C42),
                    Color(0xFF2A3F5F),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                children: [
                  player.avatarPath != null
                      ? CircleAvatar(
                          radius: 60,
                          backgroundImage: FileImage(File(player.avatarPath!)),
                        )
                      : CircleAvatar(
                          radius: 60,
                          backgroundColor: const Color(0xFF4A6FA5),
                          child: Text(
                            player.name[0].toUpperCase(),
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                  const SizedBox(height: 16),
                  Text(
                    player.name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_totalGames(player.stats)} Spiele gespielt',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),

            // ✅ NEU: Recent Form Section (Letzte 10 Spiele)
            _buildStatsSection(
              '🎯 Aktuelle Form (Letzte 10 Spiele)',
              Icons.trending_up,
              const Color(0xFFFFAA00),
              [
                _buildStatRow(
                  'X01 Average',
                  player.stats.recentX01Average(player.recentGames).toStringAsFixed(1),
                ),
                _buildStatRow(
                  'Cricket MPR',
                  player.stats.recentMPR(player.recentGames).toStringAsFixed(2),
                ),
                _buildStatRow(
                  'Checkout %',
                  '${player.stats.recentCheckoutPercentage(player.recentGames).toStringAsFixed(1)}%',
                ),
              ],
            ),

            // ✅ NEU: Best Ever Section
            _buildStatsSection(
              '🏆 Beste Leistungen',
              Icons.emoji_events,
              const Color(0xFFFFD700),
              [
                _buildStatRow(
                  'Bester Average',
                  player.stats.bestX01Average.toStringAsFixed(1),
                ),
                _buildStatRow(
                  'Beste MPR',
                  player.stats.bestMPR.toStringAsFixed(2),
                ),
                _buildStatRow(
                  'Most 180s (Spiel)',
                  '${player.stats.most180sInGame}',
                ),
                _buildStatRow(
                  'Most 140+ (Spiel)',
                  '${player.stats.most140PlusInGame}',
                ),
                _buildStatRow(
                  'Höchster Checkout',
                  '${player.stats.highestCheckout}',
                ),
              ],
            ),

            // X01 Stats (Lifetime)
            _buildStatsSection(
              'X01 Statistiken (Gesamt)',
              Icons.radio_button_checked,
              const Color(0xFF4A7DB8),
              [
                _buildStatRow('Spiele', '${player.stats.x01GamesPlayed}'),
                _buildStatRow('Gewonnen', '${player.stats.x01GamesWon}'),
                _buildStatRow('Win Rate', '${player.stats.x01WinRate.toStringAsFixed(1)}%'),
                const Divider(color: Colors.white24, height: 24),
                _buildStatRow('3-Dart Average', player.stats.x01Average.toStringAsFixed(2)),
                _buildStatRow('PPD', player.stats.ppd.toStringAsFixed(2)),
                _buildStatRow('Checkout %', '${player.stats.checkoutPercentage.toStringAsFixed(1)}%'),
                _buildStatRow('Checkouts', '${player.stats.checkoutsHit} / ${player.stats.checkoutsAttempted}'),
                const Divider(color: Colors.white24, height: 24),
                _buildStatRow('180s Gesamt', '${player.stats.highest180s}'),
                _buildStatRow('140+ Gesamt', '${player.stats.highest140Plus}'),
              ],
            ),

            // Cricket Stats (Lifetime)
            _buildStatsSection(
              'Cricket Statistiken (Gesamt)',
              Icons.close,
              const Color(0xFF3AA76D),
              [
                _buildStatRow('Spiele', '${player.stats.cricketGamesPlayed}'),
                _buildStatRow('Gewonnen', '${player.stats.cricketGamesWon}'),
                _buildStatRow('Win Rate', '${player.stats.cricketWinRate.toStringAsFixed(1)}%'),
                const Divider(color: Colors.white24, height: 24),
                _buildStatRow('MPR', player.stats.mpr.toStringAsFixed(2)),
                _buildStatRow('Total Marks', '${player.stats.totalMarks}'),
                _buildStatRow('Runden', '${player.stats.cricketRounds}'),
              ],
            ),

            // Raid Boss Stats
            _buildStatsSection(
              'Raid Boss Statistiken',
              Icons.dangerous,
              const Color(0xFFFF6E61),
              [
                _buildStatRow('Bosse besiegt', '${player.stats.raidBossesKilled}'),
                _buildStatRow('Total Damage', '${player.stats.totalDamageDealt}'),
                _buildStatRow('Siegel zerstört', '${player.stats.sealsDestroyed}'),
                if (player.stats.raidBossesKilled > 0)
                  _buildStatRow(
                    'Avg Damage pro Boss',
                    (player.stats.totalDamageDealt / player.stats.raidBossesKilled)
                        .toStringAsFixed(0),
                  ),
              ],
            ),

            // RPG Stats
            _buildStatsSection(
              'RPG Dungeon Statistiken',
              Icons.videogame_asset,
              const Color(0xFFD7A6FF),
              [
                _buildStatRow('Spiele', '${player.stats.rpgGamesPlayed}'),
                _buildStatRow('Gewonnen', '${player.stats.rpgGamesWon}'),
                if (player.stats.rpgGamesPlayed > 0)
                  _buildStatRow(
                    'Win Rate',
                    '${((player.stats.rpgGamesWon / player.stats.rpgGamesPlayed) * 100).toStringAsFixed(1)}%',
                  ),
              ],
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  int _totalGames(PlayerStats stats) {
    return stats.x01GamesPlayed +
        stats.cricketGamesPlayed +
        stats.raidBossesKilled +
        stats.rpgGamesPlayed;
  }

  Widget _buildStatsSection(
    String title,
    IconData icon,
    Color accentColor,
    List<Widget> stats,
  ) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2C42),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  accentColor.withOpacity(0.3),
                  accentColor.withOpacity(0.1),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: accentColor, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: stats),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 15, color: Colors.white70),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

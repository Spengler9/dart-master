import 'package:flutter/material.dart';
import '../../utils/platform_utils.dart';

class RaidBossStatsScreen extends StatelessWidget {
  final int totalDamage;
  final int highestHit;
  final int criticalHits;
  final int totalDarts;
  final int roundsPlayed;
  final bool victory;

  const RaidBossStatsScreen({
    Key? key,
    required this.totalDamage,
    required this.highestHit,
    required this.criticalHits,
    required this.totalDarts,
    required this.roundsPlayed,
    required this.victory,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(victory ? '🏆 Sieg!' : '💀 Niederlage'),
        backgroundColor: victory ? const Color(0xFF2D8659) : const Color(0xFF8B0000),
        automaticallyImplyLeading: false,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: victory
                ? [const Color(0xFF2D8659), const Color(0xFF0A1628)]
                : [const Color(0xFF8B0000), const Color(0xFF0A1628)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: Column(
              children: [
                _buildHeader(isMobile),
                const SizedBox(height: 24),
                Expanded(child: _buildStats(isMobile)),
                const SizedBox(height: 24),
                _buildButtons(context, isMobile),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Column(
      children: [
        Text(
          victory ? 'BOSS BESIEGT!' : 'NIEDERLAGE',
          style: TextStyle(
            fontSize: isMobile ? 32 : 40,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: const [
              Shadow(blurRadius: 10, color: Colors.black54),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          victory
              ? 'Du hast den Raid Boss erfolgreich besiegt!'
              : 'Der Boss war zu stark...',
          style: TextStyle(
            fontSize: isMobile ? 16 : 18,
            color: Colors.white70,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStats(bool isMobile) {
    return SingleChildScrollView(  // ✅ Scrollbar hinzugefügt
      child: Card(
        color: Colors.black.withOpacity(0.3),
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,  // ✅ Geändert von MainAxisAlignment
            children: [
              Text(
                'Statistiken',
                style: TextStyle(
                  fontSize: isMobile ? 24 : 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),  // ✅ Fester Abstand statt Divider
              const Divider(color: Colors.white24, thickness: 2),
              const SizedBox(height: 16),
              _StatRow(
                icon: '⚔️',
                label: 'Gesamtschaden',
                value: totalDamage.toString(),
                isMobile: isMobile,
              ),
              const SizedBox(height: 12),  // ✅ Feste Abstände
              _StatRow(
                icon: '💥',
                label: 'Höchster Treffer',
                value: highestHit.toString(),
                isMobile: isMobile,
              ),
              const SizedBox(height: 12),
              _StatRow(
                icon: '🎯',
                label: 'Kritische Treffer',
                value: criticalHits.toString(),
                isMobile: isMobile,
              ),
              const SizedBox(height: 12),
              _StatRow(
                icon: '🎯',
                label: 'Darts geworfen',
                value: totalDarts.toString(),
                isMobile: isMobile,
              ),
              const SizedBox(height: 12),
              _StatRow(
                icon: '🔄',
                label: 'Runden gespielt',
                value: roundsPlayed.toString(),
                isMobile: isMobile,
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white24, thickness: 2),
              const SizedBox(height: 16),
              _StatRow(
                icon: '📊',
                label: 'Durchschnitt/Dart',
                value: totalDarts > 0
                    ? (totalDamage / totalDarts).toStringAsFixed(1)
                    : '0.0',
                isMobile: isMobile,
              ),
              const SizedBox(height: 16),  // ✅ Bottom padding
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButtons(BuildContext context, bool isMobile) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: isMobile ? 50 : 60,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
              Navigator.pushNamed(context, '/raid-boss-setup');
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Neuer Kampf'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4A6FA5),
              textStyle: TextStyle(fontSize: isMobile ? 18 : 20),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: isMobile ? 50 : 60,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            icon: const Icon(Icons.home),
            label: const Text('Hauptmenü'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white),
              textStyle: TextStyle(fontSize: isMobile ? 18 : 20),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final bool isMobile;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(icon, style: TextStyle(fontSize: isMobile ? 24 : 28)),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: isMobile ? 16 : 18,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isMobile ? 20 : 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

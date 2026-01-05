import 'package:flutter/material.dart';
import 'dart:math';
import '../../models/player.dart';
import '../../services/player_service.dart';
import '../../widgets/player_avatar.dart';
import '../../utils/platform_utils.dart';
import 'raid_boss_game_screen.dart';

class RaidBossSetupScreen extends StatefulWidget {
  const RaidBossSetupScreen({Key? key}) : super(key: key);

  @override
  State<RaidBossSetupScreen> createState() => _RaidBossSetupScreenState();
}

class _RaidBossSetupScreenState extends State<RaidBossSetupScreen> {
  final PlayerService _playerService = PlayerService();
  List<Player> _availablePlayers = [];
  List<Player> _selectedPlayers = [];
  int _sealCount = 6;
  bool _randomOrder = false;
  bool _includeBull = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  Future<void> _loadPlayers() async {
    try {
      final players = await _playerService.getPlayers();
      if (mounted) {
        setState(() {
          _availablePlayers = players;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startGame() {
    if (_selectedPlayers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte wähle mindestens einen Spieler aus')),
      );
      return;
    }

    List<Player> players = List.from(_selectedPlayers);
    if (_randomOrder) {
      players.shuffle(Random());
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RaidBossGameScreen(
          players: players,
          sealCount: _sealCount,
          includeBull: _includeBull,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);
    final padding = PlatformUtils.getResponsivePadding(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Raid Boss Setup'),
        backgroundColor: const Color(0xFF1A2C42),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showGameRules,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.all(padding),
              children: [
                _buildPlayerSelection(isMobile, padding),
                SizedBox(height: padding),
                _buildRandomOrderToggle(),
                SizedBox(height: padding),
                _buildBullToggle(),
                SizedBox(height: padding),
                _buildSealCountSelection(isMobile, padding),
                SizedBox(height: padding * 2),
                _buildStartButton(isMobile),
              ],
            ),
    );
  }

  Widget _buildPlayerSelection(bool isMobile, double padding) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Team auswählen',
                  style: TextStyle(
                    fontSize: isMobile ? 18 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_selectedPlayers.length} Spieler',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_availablePlayers.isEmpty)
              Center(
                child: Column(
                  children: [
                    const Text('Keine Spieler vorhanden'),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, '/players'),
                      child: const Text('Spieler hinzufügen'),
                    ),
                  ],
                ),
              )
            else
              ..._availablePlayers.map((player) {
                final isSelected = _selectedPlayers.contains(player);
                return CheckboxListTile(
                  value: isSelected,
                  onChanged: (selected) {
                    setState(() {
                      if (selected == true) {
                        _selectedPlayers.add(player);
                      } else {
                        _selectedPlayers.remove(player);
                      }
                    });
                  },
                  title: Text(
                    player.name,
                    style: TextStyle(fontSize: isMobile ? 16 : 18),
                  ),
                  secondary: PlayerAvatar(
                    player: player,
                    radius: isMobile ? 20 : 24,
                    backgroundColor: const Color(0xFFD9534F),
                  ),
                  activeColor: const Color(0xFFD9534F),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildRandomOrderToggle() {
    return Card(
      child: SwitchListTile(
        title: const Text('Zufällige Reihenfolge'),
        value: _randomOrder,
        onChanged: (value) => setState(() => _randomOrder = value),
        activeColor: const Color(0xFFD9534F),
      ),
    );
  }
  
  Widget _buildBullToggle() {
    return Card(
      child: SwitchListTile(
        title: const Text('Mit BULL (25)'),
        subtitle: const Text('BULL kann als Siegel erscheinen'),
        value: _includeBull,
        onChanged: (value) => setState(() => _includeBull = value),
        activeColor: const Color(0xFFD9534F),
      ),
    );
  }

  Widget _buildSealCountSelection(bool isMobile, double padding) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Anzahl Siegel',
              style: TextStyle(
                fontSize: isMobile ? 18 : 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Wähle die Schwierigkeit des Bosses',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Row(
              children: [3, 6, 9].map((count) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(
                          '$count\nSiegel',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: isMobile ? 13 : 14),
                        ),
                      ),
                      selected: _sealCount == count,
                      onSelected: (selected) {
                        setState(() => _sealCount = count);
                      },
                      selectedColor: const Color(0xFFD9534F),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton(bool isMobile) {
    return SizedBox(
      width: double.infinity,
      height: isMobile ? 56 : 64,
      child: ElevatedButton(
        onPressed: _selectedPlayers.isNotEmpty ? _startGame : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD9534F),
        ),
        child: Text(
          'Kampf starten',
          style: TextStyle(fontSize: isMobile ? 16 : 18),
        ),
      ),
    );
  }

  void _showGameRules() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Color(0xFFD9534F)),
            SizedBox(width: 8),
            Text('Spielregeln'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('• Boss hat 2500 HP'),
              SizedBox(height: 8),
              Text('• Mechanikphase: Siegel zerstören'),
              SizedBox(height: 8),
              Text('• DPS-Phase: 12 Würfe Schaden'),
              SizedBox(height: 8),
              Text('• Kritpunkt macht 3x Schaden'),
              SizedBox(height: 8),
              Text('• Wipe bei 100% Timer'),
              SizedBox(height: 8),
              Text('• Fehlwurf: +10% Timer'),
              SizedBox(height: 8),
              Text('• Treffer: -6%, -8%, -10%...'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Schließen'),
          ),
        ],
      ),
    );
  }
}

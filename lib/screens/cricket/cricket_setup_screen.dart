import 'package:flutter/material.dart';
import 'dart:math';
import '../../models/player.dart';
import '../../services/player_service.dart';
import '../../widgets/player_avatar.dart';
import '../../utils/platform_utils.dart';
import 'cricket_game_screen.dart';

enum CricketMode { standard, tactical }

class CricketSetupScreen extends StatefulWidget {
  const CricketSetupScreen({Key? key}) : super(key: key);

  @override
  State<CricketSetupScreen> createState() => _CricketSetupScreenState();
}

class _CricketSetupScreenState extends State<CricketSetupScreen> {
  final PlayerService _playerService = PlayerService();
  List<Player> _availablePlayers = [];
  List<Player> _selectedPlayers = [];
  CricketMode _mode = CricketMode.standard;
  bool _randomOrder = false;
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
        builder: (context) => CricketGameScreen(
          players: players,
          mode: _mode,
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
        title: const Text('Cricket Setup'),
        backgroundColor: const Color(0xFF1A2C42),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(isMobile, padding),
    );
  }

  Widget _buildContent(bool isMobile, double padding) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding * 1.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // SPIELER AUSWAHL GANZ OBEN
          Text(
            'Spieler auswählen',
            style: TextStyle(
              fontSize: isMobile ? 20 : 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${_selectedPlayers.length} ausgewählt',
            style: const TextStyle(color: Colors.white70),
          ),
          SizedBox(height: padding),
          _buildPlayerList(isMobile),
          SizedBox(height: padding * 2),
          
          // ZUFÄLLIGE REIHENFOLGE
          Card(
            child: SwitchListTile(
              title: const Text('Zufällige Reihenfolge'),
              value: _randomOrder,
              onChanged: (value) => setState(() => _randomOrder = value),
              activeColor: const Color(0xFF2D8659),
            ),
          ),
          SizedBox(height: padding * 2),

          // SPIELMODUS
          Text(
            'Spielmodus',
            style: TextStyle(
              fontSize: isMobile ? 20 : 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: padding),
          _buildModeSelector(isMobile),
          SizedBox(height: padding * 2),

          // START BUTTON
          _buildStartButton(isMobile),
        ],
      ),
    );
  }

  Widget _buildPlayerList(bool isMobile) {
    if (_availablePlayers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Keine Spieler vorhanden.\nErstelle zuerst Spieler!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.white70),
          ),
        ),
      );
    }

    return Column(
      children: _availablePlayers.map((player) {
        final isSelected = _selectedPlayers.contains(player);
        return Card(
          margin: EdgeInsets.only(bottom: isMobile ? 8 : 12),
          child: CheckboxListTile(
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
              backgroundColor: const Color(0xFF2D8659),
            ),
            activeColor: const Color(0xFF2D8659),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildModeSelector(bool isMobile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RadioListTile<CricketMode>(
              title: const Text('Standard (15-20 + Bull)'),
              subtitle: const Text('Klassisches Cricket'),
              value: CricketMode.standard,
              groupValue: _mode,
              onChanged: (value) => setState(() => _mode = value!),
              activeColor: const Color(0xFF2D8659),
            ),
            RadioListTile<CricketMode>(
              title: const Text('Taktik (10-20 + Bull)'),
              subtitle: const Text('Erweiterte Version mit mehr Feldern'),
              value: CricketMode.tactical,
              groupValue: _mode,
              onChanged: (value) => setState(() => _mode = value!),
              activeColor: const Color(0xFF2D8659),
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
          backgroundColor: const Color(0xFF2D8659),
        ),
        child: Text(
          'Spiel starten',
          style: TextStyle(fontSize: isMobile ? 16 : 18),
        ),
      ),
    );
  }
}

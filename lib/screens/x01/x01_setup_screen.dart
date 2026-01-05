import 'package:flutter/material.dart';
import '../../models/player.dart';
import '../../services/player_service.dart';
import '../../widgets/player_avatar.dart';
import '../../utils/platform_utils.dart';
import 'x01_game_screen.dart';
import '../../models/rpg_buff.dart';
import 'dart:math';

class X01SetupScreen extends StatefulWidget {
  const X01SetupScreen({Key? key}) : super(key: key);

  @override
  State<X01SetupScreen> createState() => _X01SetupScreenState();
}

class _X01SetupScreenState extends State<X01SetupScreen> {
  final PlayerService _playerService = PlayerService();
  List<Player> _availablePlayers = [];
  List<Player> _selectedPlayers = [];
  bool _isLoading = true;

  int _startingScore = 501; // STANDARD: 501
  bool _doubleIn = false;
  bool _doubleOut = true; // STANDARD: Double Out aktiv
  bool _masterIn = false;
  bool _masterOut = false;
  bool _randomOrder = false; 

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

  String _getMode() {
    List<String> modeParts = [];
    
    // IN Modi sammeln
    List<String> inModes = [];
    if (_doubleIn) inModes.add('Double In');
    if (_masterIn) inModes.add('Master In');
    
    // OUT Modi sammeln
    List<String> outModes = [];
    if (_doubleOut) outModes.add('Double Out');
    if (_masterOut) outModes.add('Master Out');
    
    // Kombinieren
    if (inModes.isNotEmpty) {
      modeParts.add(inModes.join(' + '));
    }
    
    if (outModes.isNotEmpty) {
      modeParts.add(outModes.join(' + '));
    } else {
      modeParts.add('Straight Out');
    }
    
    return modeParts.join(' / ');
  }

  void _startGame() {
    if (_selectedPlayers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mindestens 1 Spieler erforderlich')),
      );
      return;
    }
  
    // Zufällige Reihenfolge anwenden
    List<Player> players = List.from(_selectedPlayers);
    if (_randomOrder) {
      players.shuffle(Random());
    }
  
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => X01GameScreen(
          players: players,  // ← geändert
          startingScore: _startingScore,
          mode: _getMode(),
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
        title: const Text('X01 Setup'),
        backgroundColor: const Color(0xFF1A2C42),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(isMobile, padding),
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
              backgroundColor: const Color(0xFF4A7DB8),
            ),
            activeColor: const Color(0xFF4A7DB8),
          ),
        );
      }).toList(),
    );
  }
  
  Widget _buildStartingScoreSelector(bool isMobile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Startpunkte',
              style: TextStyle(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            // GEÄNDERT: Row statt Wrap für gleichmäßige Verteilung
            Row(
              children: [301, 501, 701].map((score) {
                return Expanded(  // ← Macht alle Chips gleich breit
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(
                          '$score',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      selected: _startingScore == score,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _startingScore = score;
                          });
                        }
                      },
                      selectedColor: const Color(0xFF4A7DB8),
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


  Widget _buildModeSettings(bool isMobile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Spielmodus',
              style: TextStyle(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // IN Modus
            Text(
              'Start (In):',
              style: TextStyle(
                fontSize: isMobile ? 14 : 16,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Double In'),
              value: _doubleIn,
              activeColor: const Color(0xFF4A7DB8),
              onChanged: (value) {
                setState(() {
                  _doubleIn = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Master In'),
              value: _masterIn,
              activeColor: const Color(0xFF4A7DB8),
              onChanged: (value) {
                setState(() {
                  _masterIn = value;
                });
              },
            ),
            
            const Divider(height: 32),
            
            // OUT Modus
            Text(
              'Finish (Out):',
              style: TextStyle(
                fontSize: isMobile ? 14 : 16,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Double Out'),
              value: _doubleOut,
              activeColor: const Color(0xFF4A7DB8),
              onChanged: (value) {
                setState(() {
                  _doubleOut = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Master Out'),
              value: _masterOut,
              activeColor: const Color(0xFF4A7DB8),
              onChanged: (value) {
                setState(() {
                  _masterOut = value;
                });
              },
            ),
            
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2C42),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 20, color: Colors.white70),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gewählter Modus: ${_getMode()}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4A7DB8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildContent(bool isMobile, double padding) {
    return SingleChildScrollView(
      child: Padding(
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
            SizedBox(height: padding),
            _buildPlayerList(isMobile),
            SizedBox(height: padding * 2),
            
            // ← NEU: ZUFÄLLIGE REIHENFOLGE SWITCH
            Card(
              child: SwitchListTile(
                title: const Text('Zufällige Reihenfolge'),
                value: _randomOrder,
                onChanged: (value) {
                  setState(() {
                    _randomOrder = value;
                  });
                },
                activeColor: const Color(0xFF4A7DB8),
              ),
            ),
            SizedBox(height: padding * 2),
            
            // DANACH SPIELEINSTELLUNGEN
            Text(
              'Spieleinstellungen',
              style: TextStyle(
                fontSize: isMobile ? 20 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: padding),
            _buildStartingScoreSelector(isMobile),
            SizedBox(height: padding),
            _buildModeSettings(isMobile),
            SizedBox(height: padding * 2),
            _buildStartButton(isMobile),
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
          backgroundColor: const Color(0xFF4A7DB8),
        ),
        child: Text(
          'Spiel starten',
          style: TextStyle(fontSize: isMobile ? 16 : 18),
        ),
      ),
    );
  }
}

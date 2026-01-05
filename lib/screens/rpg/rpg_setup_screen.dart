import 'package:flutter/material.dart';
import '../../models/player.dart';
import '../../services/player_service.dart';
import '../../widgets/player_avatar.dart';
import '../../utils/platform_utils.dart';
import 'rpg_game_screen.dart';
import 'dart:math';

class RPGSetupScreen extends StatefulWidget {
  const RPGSetupScreen({Key? key}) : super(key: key);

  @override
  State<RPGSetupScreen> createState() => _RPGSetupScreenState();
}

class _RPGSetupScreenState extends State<RPGSetupScreen> {
  final PlayerService _playerService = PlayerService();
  List<Player> _availablePlayers = [];
  List<Player> _selectedPlayers = [];
  bool _isLoading = true;
  bool _randomOrder = false;
  
  // ✅ NEU: Spieleinstellungen
  bool _opponentsOnDoubles = false; // Standardmäßig deaktiviert
  Set<String> _buffSpawnTypes = {'single', 'double', 'triple'}; // Alle aktiviert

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
    if (_selectedPlayers.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mindestens 2 Spieler erforderlich')),
      );
      return;
    }

    // ✅ Validierung: Mindestens ein Buff-Spawn-Typ muss aktiviert sein
    if (_buffSpawnTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mindestens ein Buff-Spawn-Typ muss aktiviert sein')),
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
        builder: (context) => RPGGameScreen(
          players: players,
          opponentsOnDoubles: _opponentsOnDoubles,
          buffSpawnTypes: _buffSpawnTypes,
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
        title: const Text('RPG Dungeon Setup'),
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
          : _buildContent(isMobile, padding),
    );
  }

  Widget _buildContent(bool isMobile, double padding) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.all(padding * 1.5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Wähle Spieler (2-6)',
              style: TextStyle(
                fontSize: isMobile ? 20 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: padding),
            
            // ✅ Alle Spieler untereinander ohne Expanded
            _buildPlayerList(isMobile),
            
            SizedBox(height: padding * 2),
            
            // Spieleinstellungen
            _buildGameSettings(isMobile),
            
            SizedBox(height: padding * 2),
            
            // ✅ Button am Ende nach dem Scrollen
            _buildStartButton(isMobile),
            
            SizedBox(height: padding), // Extra Abstand am Ende
          ],
        ),
      ),
    );
  }

  // ✅ NEU: Spieleinstellungen Widget
  Widget _buildGameSettings(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Spieleinstellungen',
          style: TextStyle(
            fontSize: isMobile ? 18 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        
        // Zufällige Reihenfolge
        Card(
          child: SwitchListTile(
            title: const Text('Zufällige Reihenfolge'),
            subtitle: const Text('Spielerreihenfolge wird gemischt'),
            value: _randomOrder,
            onChanged: (value) {
              setState(() {
                _randomOrder = value;
              });
            },
            activeColor: const Color(0xFF7B4397),
          ),
        ),
        
        const SizedBox(height: 8),
        
        // Gegner auf Doubles
        Card(
          child: SwitchListTile(
            title: const Text('Gegner auf Doubles'),
            subtitle: Text(
              _opponentsOnDoubles 
                ? 'Gegner auf Doubles, nur Double-Treffer machen Schaden'
                : 'Gegner auf Singles, alle Treffer machen Schaden',
              style: const TextStyle(fontSize: 12),
            ),
            value: _opponentsOnDoubles,
            onChanged: (value) {
              setState(() {
                _opponentsOnDoubles = value;
              });
            },
            activeColor: const Color(0xFF7B4397),
          ),
        ),
        
        const SizedBox(height: 8),
        
        // Buffs/Debuffs Spawn-Typen
        Card(
          child: ExpansionTile(
            title: const Text('Buffs/Debuffs Spawn-Felder'),
            subtitle: Text(
              'Aktiv: ${_buffSpawnTypes.map((t) => t == 'single' ? 'Single' : t == 'double' ? 'Double' : 'Triple').join(', ')}',
              style: const TextStyle(fontSize: 12),
            ),
            children: [
              CheckboxListTile(
                title: const Text('Single'),
                subtitle: const Text('Buffs können auf Single-Feldern spawnen'),
                value: _buffSpawnTypes.contains('single'),
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _buffSpawnTypes.add('single');
                    } else {
                      _buffSpawnTypes.remove('single');
                    }
                  });
                },
                activeColor: const Color(0xFF7B4397),
              ),
              CheckboxListTile(
                title: const Text('Double'),
                subtitle: const Text('Buffs können auf Double-Feldern spawnen'),
                value: _buffSpawnTypes.contains('double'),
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _buffSpawnTypes.add('double');
                    } else {
                      _buffSpawnTypes.remove('double');
                    }
                  });
                },
                activeColor: const Color(0xFF7B4397),
              ),
              CheckboxListTile(
                title: const Text('Triple'),
                subtitle: const Text('Buffs können auf Triple-Feldern spawnen'),
                value: _buffSpawnTypes.contains('triple'),
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _buffSpawnTypes.add('triple');
                    } else {
                      _buffSpawnTypes.remove('triple');
                    }
                  });
                },
                activeColor: const Color(0xFF7B4397),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerList(bool isMobile) {
    if (_availablePlayers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text(
            'Keine Spieler vorhanden.\nErstelle zuerst Spieler!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.white70),
          ),
        ),
      );
    }
  
    // ✅ Column statt ListView - alle Spieler untereinander
    return Column(
      children: _availablePlayers.map((player) {
        final isSelected = _selectedPlayers.contains(player);
        
        return Card(
          margin: EdgeInsets.only(bottom: isMobile ? 8 : 12),
          child: CheckboxListTile(
            value: isSelected,
            onChanged: (selected) {
              setState(() {
                if (selected == true && _selectedPlayers.length < 6) {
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
              backgroundColor: const Color(0xFF7B4397),
            ),
            activeColor: const Color(0xFF7B4397),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStartButton(bool isMobile) {
    return SizedBox(
      width: double.infinity,
      height: isMobile ? 56 : 64,
      child: ElevatedButton(
        onPressed: _selectedPlayers.length >= 2 ? _startGame : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7B4397),
        ),
        child: Text(
          'Spiel starten (${_selectedPlayers.length} Spieler)',
          style: TextStyle(
            fontSize: isMobile ? 18 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showGameRules() {
    showDialog(
      context: context,
      builder: (context) => const _GameInfoDialog(),
    );
  }
}

class _GameInfoDialog extends StatelessWidget {
  const _GameInfoDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1A2C42),
      title: Row(
        children: [
          const Text(
            '🎰 Dart Roulette RPG',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRulesSection(),
              const SizedBox(height: 24),
              const Divider(color: Colors.white24),
              const SizedBox(height: 16),
              _buildBuffLegend(),
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7B4397),
          ),
          child: const Text('Verstanden!'),
        ),
      ],
    );
  }

  Widget _buildRulesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '📜 Spielregeln:',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 12),
        ...[
          'Jeder Spieler startet mit 100 HP',
          'Bei Spielerwechsel: Slot Machine würfelt einen Buff',
          'Buff wird zufällig auf dem Board platziert',
          'Gegner-Doubles werden ROT markiert mit vollem Namen',
          'Treffer auf Gegner-Double: -10 HP Schaden',
          'Treffer auf Buff-Feld: Sammle den Buff ein',
          'Combo: 2x Gegner-Treffer = +2 DMG, 3x = +5 DMG',
          'Fehlwurf oder Buff sammeln = Combo Reset',
          'Letzter Überlebender gewinnt!',
        ].map((rule) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: Colors.white70, fontSize: 14)),
                  Expanded(
                    child: Text(
                      rule,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildBuffLegend() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '🎯 Buff/Debuff Legende:',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 16),
        _buildBuffCategory('💚 Heilung', Colors.green, [
          _BuffLegendEntry('💚', '+5 HP', '+5 HP sofort'),
          _BuffLegendEntry('💚', '+10 HP', '+10 HP sofort'),
          _BuffLegendEntry('💚', '+15 HP', '+15 HP sofort'),
          _BuffLegendEntry('💖', 'Regeneration', '+3 HP pro Runde (3 Runden)'),
        ]),
        const SizedBox(height: 12),
        _buildBuffCategory('⚔️ Angriff', Colors.orange, [
          _BuffLegendEntry('⚔️', '+5 DMG', 'Nächster Angriff +5 Schaden'),
          _BuffLegendEntry('⚔️', '+10 DMG', 'Nächster Angriff +10 Schaden'),
          _BuffLegendEntry('💥', 'Kritschlag', 'Nächster Angriff 2x Schaden'),
        ]),
        const SizedBox(height: 12),
        _buildBuffCategory('🛡️ Defensive', Colors.blue, [
          _BuffLegendEntry('🛡️', 'Schild', 'Blockt nächsten Angriff'),
          _BuffLegendEntry('🛡️', 'Großer Schild', 'Blockt 2 Angriffe'),
          _BuffLegendEntry('🔄', 'Reflekt', 'Spiegelt Angriffe (2 Runden)'),
        ]),
        const SizedBox(height: 12),
        _buildBuffCategory('✨ Utility', Colors.purple, [
          _BuffLegendEntry('🍀', 'Glückswurf', 'Nächster Fehlwurf zählt nicht'),
          _BuffLegendEntry('🧲', 'Magnet', 'Sammelt 1 zufälligen Buff'),
          _BuffLegendEntry('❄️', 'Freezer', 'Gegner verliert 1 Wurf'),
        ]),
        const SizedBox(height: 12),
        _buildBuffCategory('☠️ Debuffs', Colors.red, [
          _BuffLegendEntry('☠️', 'Fluch', '-5 HP sofort'),
          _BuffLegendEntry('🧪', 'Gift', '-3 HP pro Runde (2 Runden)'),
          _BuffLegendEntry('😵', 'Verwirrung', 'Fehlwürfe machen -3 HP (3 Würfe)'),
          _BuffLegendEntry('💔', 'Schwäche', 'Halber Schaden (2 Runden)'),
          _BuffLegendEntry('👿', 'Verflucht', 'Buffs werden zu Debuffs (2 Runden)'),
        ]),
      ],
    );
  }

  Widget _buildBuffCategory(String title, Color color, List<_BuffLegendEntry> entries) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          ...entries.map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        entry.icon,
                        style: const TextStyle(fontSize: 18),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Text(
                        entry.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: Text(
                        entry.effect,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _BuffLegendEntry {
  final String icon;
  final String name;
  final String effect;

  const _BuffLegendEntry(this.icon, this.name, this.effect);
}

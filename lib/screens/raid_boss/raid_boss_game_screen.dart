import 'package:flutter/material.dart';
import 'dart:math';
import '../../models/player.dart';
import '../../services/player_service.dart';
import '../../widgets/dart_input_keyboard.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/mobile_game_layout.dart';
import '../../utils/platform_utils.dart';
import 'raid_boss_stats_screen.dart';
import 'dartboard_painter.dart';

enum GamePhase { mechanic, dps }

class RaidBossGameScreen extends StatefulWidget {
  final List<Player> players;
  final int sealCount;
  final bool includeBull;

  const RaidBossGameScreen({
    Key? key,
    required this.players,
    required this.sealCount,
    this.includeBull = false,
  }) : super(key: key);

  @override
  State<RaidBossGameScreen> createState() => _RaidBossGameScreenState();
}

class _RaidBossGameScreenState extends State<RaidBossGameScreen> {
  late List<RaidBossPlayer> _playerData;
  late List<int> _currentSeals;
  late Set<int> _brokenSeals;
  int _currentPlayerIndex = 0;
  int _bossHP = 2500;
  double _wipeTimer = 0.0;
  int _consecutiveHits = 0; // ✅ Spielerübergreifende Combo
  bool _hasWipedOnce = false;
  GamePhase _phase = GamePhase.mechanic;
  int _dpsThrowsRemaining = 12;
  int _critPoint = 0;
  bool _gameFinished = false;
  int _currentThrowInTurn = 0;
  int _roundNumber = 1;
  int _totalDartsThrown = 0;
  int _highestHit = 0;
  int _criticalHits = 0;
  
  // ✅ NEU: Combo-Freeze für DPS Phase
  int _frozenCombo = 0;

  final List<RaidBossState> _history = [];

  @override
  void initState() {
    super.initState();
    _initializeGame();
  }

  void _initializeGame() {
    _playerData = widget.players
        .map((p) => RaidBossPlayer(
              player: p,
              damageDealt: 0,
              sealsDestroyed: 0,
            ))
        .toList();
    _brokenSeals = {};
    _generateNewSeals();
  }

  void _generateNewSeals() {
    final random = Random();
    
    // ✅ NEU: Bull (25) nur hinzufügen wenn includeBull aktiv ist
    final availableNumbers = List<int>.generate(20, (i) => i + 1);
    if (widget.includeBull) {
      availableNumbers.add(25);
    }
    
    availableNumbers.shuffle(random);
    _currentSeals = availableNumbers.take(widget.sealCount).toList();
    _brokenSeals.clear();
  }

  void _saveState() {
    _history.add(RaidBossState(
      playerData: _playerData
          .map((pd) => RaidBossPlayer(
                player: pd.player,
                damageDealt: pd.damageDealt,
                sealsDestroyed: pd.sealsDestroyed,
              ))
          .toList(),
      currentSeals: List.from(_currentSeals),
      brokenSeals: Set.from(_brokenSeals),
      currentPlayerIndex: _currentPlayerIndex,
      bossHP: _bossHP,
      wipeTimer: _wipeTimer,
      consecutiveHits: _consecutiveHits,
      hasWipedOnce: _hasWipedOnce,
      phase: _phase,
      dpsThrowsRemaining: _dpsThrowsRemaining,
      critPoint: _critPoint,
      currentThrowInTurn: _currentThrowInTurn,
      roundNumber: _roundNumber,
      totalDartsThrown: _totalDartsThrown,
      highestHit: _highestHit,
      criticalHits: _criticalHits,
      frozenCombo: _frozenCombo,
    ));
  }

  void _undo() {
    if (_history.isEmpty) return;
    if (!mounted) return;

    setState(() {
      final lastState = _history.removeLast();
      _playerData = lastState.playerData;
      _currentSeals = lastState.currentSeals;
      _brokenSeals = lastState.brokenSeals;
      _currentPlayerIndex = lastState.currentPlayerIndex;
      _bossHP = lastState.bossHP;
      _wipeTimer = lastState.wipeTimer;
      _consecutiveHits = lastState.consecutiveHits;
      _hasWipedOnce = lastState.hasWipedOnce;
      _phase = lastState.phase;
      _dpsThrowsRemaining = lastState.dpsThrowsRemaining;
      _critPoint = lastState.critPoint;
      _currentThrowInTurn = lastState.currentThrowInTurn;
      _roundNumber = lastState.roundNumber;
      _totalDartsThrown = lastState.totalDartsThrown;
      _highestHit = lastState.highestHit;
      _criticalHits = lastState.criticalHits;
      _frozenCombo = lastState.frozenCombo;
    });
  }

  void _onHit(int number, int multiplier) {
    if (_gameFinished) return;
    _saveState();
    _totalDartsThrown++;

    if (!mounted) return;
    setState(() {
      if (_phase == GamePhase.mechanic) {
        _handleMechanicPhase(number);
      } else {
        _handleDPSPhase(number, multiplier);
      }
    });
  }

  void _handleMechanicPhase(int number) {
    // ✅ KORREKTE MECHANIK LOGIK
    if (_currentSeals.contains(number) && !_brokenSeals.contains(number)) {
      // TREFFER auf ungebrochenes Siegel
      _brokenSeals.add(number);
      _playerData[_currentPlayerIndex].sealsDestroyed++;
      
      // Combo-Berechnung: -6%, -8%, -10%, -12%...
      final reduction = 6.0 + (_consecutiveHits * 2.0);
      _wipeTimer = (_wipeTimer - reduction).clamp(0.0, 100.0);
      _consecutiveHits++;

      // ✅ Prüfe ob ALLE Siegel gebrochen
      if (_brokenSeals.length == _currentSeals.length) {
        _enterDPSPhase();
        // Spieler wirft restliche Pfeile in DPS Phase
      }
    } else {
      // FEHLWURF (kein Siegel ODER bereits gebrochen)
      _wipeTimer = (_wipeTimer + 10.0).clamp(0.0, 100.0);
      _consecutiveHits = 0; // Combo reset
    }

    _currentThrowInTurn++;
    
    // ✅ Immer 3 Würfe pro Spieler
    if (_currentThrowInTurn >= 3) {
      _nextPlayer();
    }

    // ✅ Nur in Mechanik Phase Wipe prüfen
    if (_phase == GamePhase.mechanic) {
      _checkWipe();
    }
  }

  void _handleDPSPhase(int number, int multiplier) {
    // ✅ DPS PHASE: Wipe Timer und Combo EINGEFROREN
    int damage = number * multiplier;
    
    if (number == _critPoint) {
      damage *= 3;
      _criticalHits++;
    }

    if (damage > _highestHit) {
      _highestHit = damage;
    }

    _bossHP -= damage;
    _playerData[_currentPlayerIndex].damageDealt += damage;
    _dpsThrowsRemaining--;

    if (_bossHP <= 0) {
      _victory();
      return;
    }

    _currentThrowInTurn++;
    
    // ✅ Immer 3 Würfe pro Spieler
    if (_currentThrowInTurn >= 3) {
      _nextPlayer();
    }

    // ✅ 12 DPS Würfe insgesamt
    if (_dpsThrowsRemaining <= 0) {
      _enterMechanicPhase();
    }
  }

  void _enterDPSPhase() {
    if (!mounted) return;
    setState(() {
      _phase = GamePhase.dps;
      _dpsThrowsRemaining = 12;
      _critPoint = (Random().nextInt(20) + 1);
      
      // ✅ Combo einfrieren
      _frozenCombo = _consecutiveHits;
    });
  }

  void _enterMechanicPhase() {
    if (!mounted) return;
    setState(() {
      _phase = GamePhase.mechanic;
      _generateNewSeals();
      _roundNumber++;
      
      // ✅ Combo auftauen (fortsetzen)
      _consecutiveHits = _frozenCombo;
    });
  }

  void _checkWipe() {
    if (_wipeTimer >= 100) {
      if (!_hasWipedOnce) {
        if (!mounted) return;
        setState(() {
          _wipeTimer = 0;
          _hasWipedOnce = true;
        });
        _showWipeDialog(false);
      } else {
        _gameFinished = true;
        _showWipeDialog(true);
      }
    }
  }
  
  Future<void> _saveGameStats(bool victory) async {
    try {
      final playerService = PlayerService();
      for (var pd in _playerData) {
        final stats = pd.player.stats;
        
        stats.raidBossGamesPlayed += 1;
        stats.totalDamageDealt += pd.damageDealt;
        stats.sealsDestroyed += pd.sealsDestroyed;
        
        if (victory) {
          stats.raidBossesKilled += 1;
        }
        
        if (pd.damageDealt > stats.highestDamageInGame) {
          stats.highestDamageInGame = pd.damageDealt;
        }
        
        if (_consecutiveHits > stats.highestCombo) {
          stats.highestCombo = _consecutiveHits;
        }
        
        stats.totalCriticalHits += _criticalHits;
        
        final playerId = pd.player.id;
        if (playerId != null) {
          final updatedPlayer = Player(
            id: playerId,
            name: pd.player.name,
            stats: stats,
            avatarPath: pd.player.avatarPath,
          );
          await playerService.updatePlayer(updatedPlayer);
        }
      }
    } catch (e) {
      // Fehler beim Speichern
    }
  }

  void _showWipeDialog(bool gameOver) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(gameOver ? '💀 WIPE!' : '⚠️ Team Wipe'),
        content: Text(
          gameOver
              ? 'Das Team ist gescheitert!\nDer Boss hat gewonnen.'
              : 'Das Team ist einmal gewipet!\nEin weiterer Wipe bedeutet das Ende.',
        ),
        actions: [
          if (gameOver)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showStats(false);
              },
              child: const Text('Statistiken anzeigen'),
            ),
          if (!gameOver)
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Weiter kämpfen'),
            ),
        ],
      ),
    );
  }

  Future<void> _victory() async {
    if (!mounted) return;
    setState(() {
      _gameFinished = true;
    });
  
    await _saveGameStats(true);
  
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('🎉 SIEG!'),
        content: const Text('Der Boss wurde besiegt!'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showStats(true);
            },
            child: const Text('Statistiken anzeigen'),
          ),
        ],
      ),
    );
  }

  void _showStats(bool victory) {
    int totalDamage = 0;
    for (var pd in _playerData) {
      totalDamage += pd.damageDealt;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => RaidBossStatsScreen(
          totalDamage: totalDamage,
          highestHit: _highestHit,
          criticalHits: _criticalHits,
          totalDarts: _totalDartsThrown,
          roundsPlayed: _roundNumber,
          victory: victory,
        ),
      ),
    );
  }

  void _nextPlayer() {
    if (!mounted) return;
    setState(() {
      _currentThrowInTurn = 0;
      _currentPlayerIndex = (_currentPlayerIndex + 1) % _playerData.length;
    });
  }

  void _onMiss() {
    if (_gameFinished) return;
    _saveState();
    _totalDartsThrown++;

    if (!mounted) return;
    setState(() {
      if (_phase == GamePhase.mechanic) {
        // ✅ Mechanik: Fehlwurf +10%, Combo reset
        _wipeTimer = (_wipeTimer + 10.0).clamp(0.0, 100.0);
        _consecutiveHits = 0;
      }
      // ✅ DPS: Timer und Combo eingefroren - nichts passiert

      if (_phase == GamePhase.dps) {
        _dpsThrowsRemaining--;
        if (_dpsThrowsRemaining <= 0) {
          _enterMechanicPhase();
        }
      }

      _currentThrowInTurn++;
      if (_currentThrowInTurn >= 3) {
        _nextPlayer();
      }

      // Nur in Mechanik Phase Wipe prüfen
      if (_phase == GamePhase.mechanic) {
        _checkWipe();
      }
    });
  }

  Color _getWipeTimerColor() {
    if (_wipeTimer < 50) return Colors.green;
    if (_wipeTimer < 80) return Colors.orange;
    return Colors.red;
  }
  
  void _showRulesDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.blue),
            SizedBox(width: 8),
            Text('Spielregeln'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRuleSection(
                '⚙️ MECHANIK-PHASE',
                [
                  'Jeder Spieler hat 3 Würfe pro Runde',
                  'Ziel: Alle Siegel brechen (markierte Zahlen treffen)',
                  'Treffer auf ungebrochenem Siegel: Wipe-Timer sinkt',
                  'Fehlwurf oder bereits gebrochenes Siegel: +10% Wipe-Timer',
                  'Combo: Jeder Treffer reduziert Timer stärker (-6%, -8%, -10%...)',
                  'Bei 100% Wipe-Timer: Team Wipe (bei 2x Wipe = Game Over)',
                ],
              ),
              const Divider(height: 24),
              _buildRuleSection(
                '⚔️ DPS-PHASE',
                [
                  'Startet, wenn alle Siegel gebrochen sind',
                  'Insgesamt 12 Würfe für alle Spieler',
                  'Wipe-Timer und Combo sind eingefroren',
                  'Schaden = Zahl × Multiplikator',
                  'Kritischer Punkt: 3× Schaden (wird zufällig gewählt)',
                  'Ziel: Boss-HP auf 0 reduzieren',
                ],
              ),
              const Divider(height: 24),
              _buildRuleSection(
                '🎯 SIEG & NIEDERLAGE',
                [
                  'Sieg: Boss-HP erreicht 0',
                  'Niederlage: 2× Team Wipe oder Boss-HP > 0 nach allen Runden',
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Verstanden'),
          ),
        ],
      ),
    );
  }
  
  Widget _buildRuleSection(String title, List<String> rules) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 8),
        ...rules.map((rule) => Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(fontSize: 14)),
                  Expanded(
                    child: Text(
                      rule,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);
    return isMobile ? _buildMobileLayout() : _buildDesktopLayout();
  }

  Widget _buildMobileLayout() {
    return MobileGameLayout(
      title: 'Raid Boss',
      topInfo: _buildPhaseAndBossHP(),
      centerContent: _buildDartboard(),
      keyboard: DartInputKeyboard(
        onHit: _onHit,
        onMiss: _onMiss,
        onUndo: _undo,
        enabled: !_gameFinished,
        dartsRemaining: 3 - _currentThrowInTurn,
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Raid Boss'),
        backgroundColor: const Color(0xFF1A2C42),
        // ✅ NEU: Info-Icon in der AppBar
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showRulesDialog,
            tooltip: 'Spielregeln',
          ),
        ],
      ),
      body: Row(
        children: [
          Expanded(
            flex: 3,
            child: _buildDartboardArea(),
          ),
          _buildControlPanel(),
        ],
      ),
    );
  }
 
  Widget _buildControlPanel() {
    return Container(
      width: 320,
      color: const Color(0xFF0A1628),
      child: Column(
        children: [
          _buildBossHP(),
          const SizedBox(height: 0),
          
          // ✅ NEU: Spieler-Grid
          Expanded(
            child: _buildPlayerGrid(),
          ),
          
          // Tastatur unten
          DartInputKeyboard(
            onHit: _onHit,
            onMiss: _onMiss,
            onUndo: _undo,
            enabled: !_gameFinished,
            dartsRemaining: 3 - _currentThrowInTurn,
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerGrid() {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 3.45,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemCount: _playerData.length,
        itemBuilder: (context, index) {
          final player = _playerData[index];
          final isCurrentPlayer = index == _currentPlayerIndex;
  
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: isCurrentPlayer
                  ? (_phase == GamePhase.mechanic
                      ? const Color(0xFF4A6FA5)
                      : const Color(0xFFD9534F))
                  : const Color(0xFF1A2C42),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isCurrentPlayer ? Colors.white : Colors.white24,
                width: isCurrentPlayer ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Avatar links
                PlayerAvatar(
                  player: player.player,
                  radius: 14,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(width: 8),
                
                // NUR Name rechts
                Text(
                  player.player.name,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isCurrentPlayer ? FontWeight.bold : FontWeight.normal,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPhaseAndBossHP() {
    return Column(
      children: [
        // Phase Banner mit Info-Icon
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          color: _phase == GamePhase.mechanic
              ? const Color(0xFF4A6FA5)
              : const Color(0xFFD9534F),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _phase == GamePhase.mechanic ? '⚙️ MECHANIK' : '⚔️ DPS',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              // ✅ NEU: Info-Icon
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.info_outline, color: Colors.white),
                iconSize: 24,
                onPressed: _showRulesDialog,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              // Combo-Anzeige
              if (_consecutiveHits > 0 && _phase == GamePhase.mechanic) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '🔥 COMBO x$_consecutiveHits',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Boss HP + Wipe Timer
        Container(
          padding: const EdgeInsets.all(12),
          color: const Color(0xFF1A2C42),
          child: Column(
            children: [
              // Boss HP
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '👹 BOSS HP',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if (_phase == GamePhase.dps)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFAA00),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '💥 KRIT: $_critPoint',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: _bossHP / 2500,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation(Colors.red),
                minHeight: 16,
              ),
              const SizedBox(height: 4),
              Text(
                '$_bossHP / 2500',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),

              // Wipe Timer
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.timer, color: _getWipeTimerColor(), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('⏱️ WIPE TIMER',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            Row(
                              children: [
                                Text(
                                  '${_wipeTimer.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _getWipeTimerColor(),
                                  ),
                                ),
                                if (_hasWipedOnce) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      '⚠️ LAST CHANCE',
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: _wipeTimer / 100,
                          backgroundColor: Colors.white24,
                          valueColor: AlwaysStoppedAnimation(_getWipeTimerColor()),
                          minHeight: 10,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Spieler-Leiste
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          color: const Color(0xFF0A1628),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _playerData.asMap().entries.map((entry) {
                final index = entry.key;
                final playerData = entry.value;
                final isActive = index == _currentPlayerIndex;

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isActive
                        ? (_phase == GamePhase.mechanic
                            ? const Color(0xFF4A6FA5)
                            : const Color(0xFFD9534F))
                        : const Color(0xFF1A2C42),
                    borderRadius: BorderRadius.circular(8),
                    border: isActive
                        ? Border.all(color: Colors.white, width: 2)
                        : null,
                  ),
                  child: Column(
                    children: [
                      PlayerAvatar(
                        player: playerData.player,
                        radius: 16,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        playerData.player.name,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDartboard() {
    return Center(
      child: DartboardDisplay(
        activeSeals: _currentSeals,
        brokenSeals: _brokenSeals,
        critPoint: _phase == GamePhase.dps ? _critPoint : null,
        phase: _phase,
      ),
    );
  }

  Widget _buildDartboardArea() {
    return Column(
      children: [
        _buildPhaseDisplay(),
        Expanded(child: _buildDartboard()),
      ],
    );
  }

  Widget _buildBossHP() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2C42),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.favorite, color: Colors.red, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Boss HP', style: TextStyle(fontSize: 11)),
                        Text(
                          '$_bossHP / 2500',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: _bossHP / 2500,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(Colors.red),
                      minHeight: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.timer, color: _getWipeTimerColor(), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Wipe', style: TextStyle(fontSize: 11)),
                        Row(
                          children: [
                            Text(
                              '${_wipeTimer.toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _getWipeTimerColor(),
                              ),
                            ),
                            if (_hasWipedOnce) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  '⚠️',
                                  style: TextStyle(fontSize: 9),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: _wipeTimer / 100,
                      backgroundColor: Colors.white24,
                      valueColor: AlwaysStoppedAnimation(_getWipeTimerColor()),
                      minHeight: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPlayerInfo() {
    final currentPlayer = _playerData[_currentPlayerIndex];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _phase == GamePhase.mechanic
            ? const Color(0xFF4A6FA5)
            : const Color(0xFFD9534F),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            currentPlayer.player.name,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          if (_phase == GamePhase.dps)
            Text(
              'Krit: $_critPoint | Würfe: $_dpsThrowsRemaining',
              style: const TextStyle(fontSize: 10),
            ),
        ],
      ),
    );
  }

  Widget _buildPhaseDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      color: _phase == GamePhase.mechanic
          ? const Color(0xFF4A6FA5)
          : const Color(0xFFD9534F),
      child: Text(
        _phase == GamePhase.mechanic ? '⚙️ MECHANIK PHASE' : '⚔️ DPS PHASE',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// Dartboard Display Widget
class DartboardDisplay extends StatelessWidget {
  final List<int> activeSeals;
  final Set<int> brokenSeals;
  final int? critPoint;
  final GamePhase phase;

  const DartboardDisplay({
    Key? key,
    required this.activeSeals,
    required this.brokenSeals,
    this.critPoint,
    required this.phase,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth < constraints.maxHeight
            ? constraints.maxWidth * 0.9
            : constraints.maxHeight * 0.9;

        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: ModernDartboardPainter(
              activeSeals: activeSeals,
              brokenSeals: brokenSeals,
              critPoint: critPoint,
              phase: phase,
            ),
          ),
        );
      },
    );
  }
}

// Raid Boss State für Undo
class RaidBossState {
  final List<RaidBossPlayer> playerData;
  final List<int> currentSeals;
  final Set<int> brokenSeals;
  final int currentPlayerIndex;
  final int bossHP;
  final double wipeTimer;
  final int consecutiveHits;
  final bool hasWipedOnce;
  final GamePhase phase;
  final int dpsThrowsRemaining;
  final int critPoint;
  final int currentThrowInTurn;
  final int roundNumber;
  final int totalDartsThrown;
  final int highestHit;
  final int criticalHits;
  final int frozenCombo;

  RaidBossState({
    required this.playerData,
    required this.currentSeals,
    required this.brokenSeals,
    required this.currentPlayerIndex,
    required this.bossHP,
    required this.wipeTimer,
    required this.consecutiveHits,
    required this.hasWipedOnce,
    required this.phase,
    required this.dpsThrowsRemaining,
    required this.critPoint,
    required this.currentThrowInTurn,
    required this.roundNumber,
    required this.totalDartsThrown,
    required this.highestHit,
    required this.criticalHits,
    required this.frozenCombo,
  });
}

class RaidBossPlayer {
  final Player player;
  int damageDealt;
  int sealsDestroyed;

  RaidBossPlayer({
    required this.player,
    required this.damageDealt,
    required this.sealsDestroyed,
  });
}

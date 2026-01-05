import 'package:flutter/material.dart';
import '../../models/player.dart';
import '../../services/player_service.dart';
import '../../widgets/dart_input_keyboard.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/mobile_game_layout.dart';
import '../../utils/platform_utils.dart';
import '../../models/game_record.dart'; 

class X01GameScreen extends StatefulWidget {
  final List<Player> players;
  final int startingScore;
  final String mode;

  const X01GameScreen({
    Key? key,
    required this.players,
    required this.startingScore,
    required this.mode,
  }) : super(key: key);

  @override
  State<X01GameScreen> createState() => _X01GameScreenState();
}

class _X01GameScreenState extends State<X01GameScreen> {
  late List<X01Player> _playerData;
  int _currentPlayerIndex = 0;
  int _currentThrowScore = 0;
  int _dartsThrown = 0;
  bool _gameFinished = false;
  bool _gameStarted = false; // Für Double/Master In
  
  final List<X01State> _history = [];

  // Mode Helpers
  bool get _requiresDoubleIn => widget.mode.contains('Double In');
  bool get _requiresMasterIn => widget.mode.contains('Master In');
  bool get _requiresDoubleOut => widget.mode.contains('Double Out');
  bool get _requiresMasterOut => widget.mode.contains('Master Out');

  @override
  void initState() {
    super.initState();
    initializeGame();
  }

  void initializeGame() {
    _playerData = widget.players.map((p) => X01Player(
      player: p,
      score: widget.startingScore,
      dartsThrown: 0,
      average: 0.0,
      turnStartScore: widget.startingScore, // ✅ Kein Komma-Problem mehr
    )).toList();
    
    _gameStarted = !_requiresDoubleIn && !_requiresMasterIn;
  }

  void _saveState() {
    _history.add(X01State(
      playerData: _playerData.map((p) => X01Player(
        player: p.player,
        score: p.score,
        dartsThrown: p.dartsThrown,
        average: p.average,
      )).toList(),
      currentPlayerIndex: _currentPlayerIndex,
      currentThrowScore: _currentThrowScore,
      dartsThrown: _dartsThrown,
      gameFinished: _gameFinished,
      gameStarted: _gameStarted,
    ));
  }

  void _undo() {
    if (_history.isEmpty) return;
    
    if (!mounted) return;
    setState(() {
      final lastState = _history.removeLast();
      _playerData = lastState.playerData;
      _currentPlayerIndex = lastState.currentPlayerIndex;
      _currentThrowScore = lastState.currentThrowScore;
      _dartsThrown = lastState.dartsThrown;
      _gameFinished = lastState.gameFinished;
      _gameStarted = lastState.gameStarted;
    });
  }

  void _onHit(int number, int multiplier) {
    if (_gameFinished) return;

    _saveState();

    final hitScore = number * multiplier;
    final player = _playerData[_currentPlayerIndex];
    
    if (player.first3Darts.length < 3) {
      player.first3Darts.add(hitScore);
    }

    // Prüfe Double/Master In beim ersten Wurf
    if (!_gameStarted && player.score == widget.startingScore) {
      if (_requiresMasterIn && multiplier < 2) {
        // Master In erfordert Double oder Triple
        _showInvalidStartMessage('Master In');
        _handleMissedThrow();
        return;
      }
      if (_requiresDoubleIn && multiplier != 2) {
        // Double In erfordert Double
        _showInvalidStartMessage('Double In');
        _handleMissedThrow();
        return;
      }
      // Gültiger Start!
      _gameStarted = true;
    }

    // Wenn noch nicht gestartet und kein valider Start
    if (!_gameStarted) {
      _handleMissedThrow();
      return;
    }

    final newScore = player.score - hitScore;

    if (!mounted) return;
    setState(() {
      _currentThrowScore += hitScore;
      _dartsThrown++;
      player.dartsThrown++;

      // Check für Gewinn
      if (newScore == 0) {
        if (_requiresMasterOut && multiplier < 2) {
          // Master Out: Double oder Triple erforderlich
          _bustTurn('Master Out erforderlich!');
          return;
        }
        if (_requiresDoubleOut && multiplier != 2) {
          // Double Out: Double erforderlich
          _bustTurn('Double Out erforderlich!');
          return;
        }
        
        // GEWONNEN!
        player.score = 0;
        player.successfulCheckouts++;
        _showCheckoutDialog(() {
          setState(() {
            _gameFinished = true; // ✅ Mit Unterstrich
          });
          _savePlayerStats();
          _showWinDialog();
        });
        return;
      }

      // Check für gültigen Score
      if (newScore > 0) {
        // Bei Double/Master Out: Score darf nicht auf 1 fallen
        if ((_requiresDoubleOut || _requiresMasterOut) && newScore == 1) {
          _bustTurn('Score 1 ist nicht erreichbar!');
          return;
        }
        
        // Gültiger Wurf
        player.score = newScore;
        _updateAverage();

        
        if (_dartsThrown >= 3) {
          _checkIfCheckoutAttempt();
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) _nextPlayer();
          });
        }
      } else {
        // Überwurf = Bust
        _bustTurn('Überwurf!');
        return;
      }
    });
  }
  
  void _checkIfCheckoutAttempt() {
    final player = _playerData[_currentPlayerIndex];
    
    // Checkout möglich wenn Score zwischen 2 und 170
    if (player.turnStartScore >= 2 && player.turnStartScore <= 170) {
      player.checkoutAttempts++;
      
      // Zeige Dialog nur wenn kein Checkout erfolgte (score > 0)
      if (player.score > 0) {
        _showCheckoutDialog(() {
          // Callback nach Dialog: Weiter zum nächsten Spieler
        });
      }
    }
  }

  void _showCheckoutDialog(VoidCallback? onSuccess) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Double Würfe'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Wie viele Darts auf Double?'),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [0, 1, 2, 3].map((count) {
                return ElevatedButton(
                  onPressed: () {
                    _playerData[_currentPlayerIndex].dartsOnDouble += count;
                    Navigator.pop(context);
                    if (onSuccess != null) onSuccess();
                  },
                  child: Text('$count'),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }


  void _onMiss() {
    if (_gameFinished) return;
    _saveState();
    _handleMissedThrow();
  }

  void _handleMissedThrow() {
    if (!mounted) return;
    setState(() {
      _dartsThrown++;
      _playerData[_currentPlayerIndex].dartsThrown++;

      if (_dartsThrown >= 3) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _nextPlayer();
        });
      }
    });
  }

  void _showInvalidStartMessage(String mode) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$mode: Starte mit Double${mode.contains('Master') ? ' oder Triple' : ''}!'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.orange,
      ),
    );
  }

  void _bustTurn(String? message) {
    final player = _playerData[_currentPlayerIndex];
    
    // ✅ Setze Score auf Rundenbeginn zurück
    player.score = player.turnStartScore;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message ?? 'BUST! Punktzahl bleibt unverändert.'),
        duration: const Duration(seconds: 1),
        backgroundColor: Colors.red,
      ),
    );
  
    // ✅ NEU: Prüfe ob Checkout möglich war
    if (player.turnStartScore >= 2 && player.turnStartScore <= 170) {
      player.checkoutAttempts++;
      
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          _showCheckoutDialog(() {
            _nextPlayer();
          });
        }
      });
    } else {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) _nextPlayer();
      });
    }
  }

  void _nextPlayer() {
    if (!mounted) return;
    
    setState(() {
      // NEU: Speichere Round Score BEVOR zum nächsten Spieler gewechselt wird
      final player = _playerData[_currentPlayerIndex];
      if (_currentThrowScore > 0) {
        player.allRoundScores.add(_currentThrowScore);
      }
      
      _currentPlayerIndex = (_currentPlayerIndex + 1) % _playerData.length;
      _currentThrowScore = 0;
      _dartsThrown = 0;
      
      // Speichere Score zu Beginn der Runde
      _playerData[_currentPlayerIndex].turnStartScore = 
          _playerData[_currentPlayerIndex].score;
    });
  }

  void _updateAverage() {
    final player = _playerData[_currentPlayerIndex];
    final totalScore = widget.startingScore - player.score;
    player.average = player.dartsThrown > 0
        ? (totalScore / player.dartsThrown) * 3
        : 0.0;
  }

  Future<void> _savePlayerStats() async {
    final playerService = PlayerService();
    
    for (var playerData in _playerData) {
      try {
        final playerId = playerData.player.id;
        if (playerId == null) continue;
        
        final stats = playerData.player.stats;
        
        // Spiele tracken
        stats.x01GamesPlayed += 1;
        if (playerData == _playerData[_currentPlayerIndex]) {
          stats.x01GamesWon += 1;
        }
        
        // Wurf-Stats
        stats.totalDartsThrown += playerData.dartsThrown;
        
        // Score für Average-Berechnung
        final scoreThrown = widget.startingScore - playerData.score;
        stats.totalScore += scoreThrown;
        
        // Checkout-Stats
        stats.checkoutsAttempted += playerData.checkoutAttempts;
        stats.checkoutsHit += playerData.successfulCheckouts;
        stats.totalDartsOnDouble += playerData.dartsOnDouble;
        
        // ✅ NEU: Best Ever Average tracken
        if (playerData.average > stats.bestX01Average) {
          stats.bestX01Average = playerData.average;
        }
        
        // ✅ NEU: Track 180s und 140+ in diesem Spiel
        int game180s = 0;
        int game140Plus = 0;
        
        for (var roundScore in playerData.allRoundScores) {
          if (roundScore == 180) {
            game180s++;
            stats.highest180s += 1;
          } else if (roundScore >= 140) {
            game140Plus++;
            stats.highest140Plus += 1;
          }
        }
        
        // ✅ NEU: Update Best Ever für 180s und 140+
        if (game180s > stats.most180sInGame) {
          stats.most180sInGame = game180s;
        }
        if (game140Plus > stats.most140PlusInGame) {
          stats.most140PlusInGame = game140Plus;
        }
        
        // Highest Checkout
        if (playerData == _playerData[_currentPlayerIndex] && 
            playerData.score == 0) {
          final finalCheckout = playerData.turnStartScore;
          if (finalCheckout > stats.highestCheckout) {
            stats.highestCheckout = finalCheckout;
          }
        }
        
        // ✅ NEU: GameRecord für letzte 10 Spiele erstellen
        final gameRecord = GameRecord(
          timestamp: DateTime.now(),
          gameType: 'x01',
          dartsThrown: playerData.dartsThrown,
          scoreThrown: scoreThrown,
          average: playerData.average,
          checkoutAttempts: playerData.checkoutAttempts,
          checkoutsHit: playerData.successfulCheckouts,
        );
        
        // ✅ NEU: Zur Liste hinzufügen (max 10 behalten)
        final recentGames = List<GameRecord>.from(playerData.player.recentGames);
        recentGames.insert(0, gameRecord);  // Am Anfang einfügen
        if (recentGames.length > 10) {
          recentGames.removeRange(10, recentGames.length);  // Nur 10 behalten
        }
        
        final updatedPlayer = Player(
          id: playerId,
          name: playerData.player.name,
          stats: stats,
          avatarPath: playerData.player.avatarPath,
          recentGames: recentGames,  // ✅ NEU
        );
        
        await playerService.updatePlayer(updatedPlayer);
      } catch (e) {
        print('Fehler: $e');
      }
    }
  }

  void _showWinDialog() {
    final winner = _playerData[_currentPlayerIndex];
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('🎉 Sieg!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${winner.player.name} hat gewonnen!'),
            const SizedBox(height: 16),
            Text('3-Dart Average: ${winner.average.toStringAsFixed(2)}'),
            Text('First 3 Average: ${winner.first3Average.toStringAsFixed(2)}'),
            Text('Darts: ${winner.dartsThrown}'),
            const SizedBox(height: 8),
            Text('Checkout-Quote: ${winner.checkoutPercentage.toStringAsFixed(1)}%'),
            Text('Checkouts: ${winner.successfulCheckouts}/${winner.checkoutAttempts}'),
            Text('Darts auf Double: ${winner.dartsOnDouble}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Zum Hauptmenü'),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);
    return isMobile ? _buildMobileLayout() : _buildDesktopLayout();
  }

  Widget _buildMobileLayout() {
    return MobileGameLayout(
      title: '${widget.startingScore} - ${widget.mode}',
      topInfo: _buildScoreBoard(),
      centerContent: _buildCurrentPlayerCard(),
      keyboard: DartInputKeyboard(
        onHit: _onHit,
        onMiss: _onMiss,
        onUndo: _undo,
        enabled: !_gameFinished,
        dartsRemaining: 3 - _dartsThrown,
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.startingScore} - ${widget.mode}'),
        backgroundColor: const Color(0xFF1A2C42),
      ),
      body: Row(
        children: [
          Expanded(
            flex: 2,
            child: _buildScoreSection(),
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
          if (_currentThrowScore > 0) _buildThrowInfo(),
          if (!_gameStarted) _buildStartHint(),
          const Spacer(),
          DartInputKeyboard(
            onHit: _onHit,
            onMiss: _onMiss,
            onUndo: _undo,
            enabled: !_gameFinished,
            dartsRemaining: 3 - _dartsThrown,
          ),
        ],
      ),
    );
  }

  Widget _buildStartHint() {
    if (_gameStarted) return const SizedBox();
    
    String hint = '';
    if (_requiresMasterIn) {
      hint = '🎯 Master In: Starte mit Double oder Triple!';
    } else if (_requiresDoubleIn) {
      hint = '🎯 Double In: Starte mit einem Double!';
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFAA00).withOpacity(0.2),
        border: Border.all(color: const Color(0xFFFFAA00)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFFFFAA00), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hint,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFFFFAA00),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThrowInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2C42),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Dieser Wurf:', style: TextStyle(fontSize: 14)),
          Text(
            '$_currentThrowScore',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D8659),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreBoard() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: const Color(0xFF0A1628),
      child: Row(
        children: _playerData.asMap().entries.map((entry) {
          final index = entry.key;
          final playerData = entry.value;
          final isActive = index == _currentPlayerIndex;

          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFF2D8659) : const Color(0xFF1A2C42),
                borderRadius: BorderRadius.circular(8),
                border: isActive
                    ? Border.all(color: Colors.greenAccent, width: 2)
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
                      fontSize: 11,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${playerData.score}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: playerData.score == 0 ? Colors.green : Colors.white,
                    ),
                  ),
                  Text(
                    'Ø ${playerData.average.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 10, color: Colors.white70),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCurrentPlayerCard() {
    final currentPlayer = _playerData[_currentPlayerIndex];
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2C42),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerAvatar(
            player: currentPlayer.player,
            radius: 40,
            backgroundColor: Colors.white,
          ),
          const SizedBox(height: 16),
          Text(
            currentPlayer.player.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${currentPlayer.score}',
            style: const TextStyle(
              fontSize: 72,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D8659),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Durchschnitt: ${currentPlayer.average.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 16, color: Colors.white70),
          ),
          if (_currentThrowScore > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2D8659).withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Dieser Wurf: $_currentThrowScore',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D8659),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScoreSection() {
    return Container(
      color: const Color(0xFF0A1628),
      child: Column(
        children: [
          _buildScoreBoard(),
          Expanded(
            child: Center(
              child: _buildCurrentPlayerCard(),
            ),
          ),
        ],
      ),
    );
  }
}

class X01State {
  final List<X01Player> playerData;
  final int currentPlayerIndex;
  final int currentThrowScore;
  final int dartsThrown;
  final bool gameFinished;
  final bool gameStarted;

  X01State({
    required this.playerData,
    required this.currentPlayerIndex,
    required this.currentThrowScore,
    required this.dartsThrown,
    required this.gameFinished,
    required this.gameStarted,
  });
}

class X01Player {
  final Player player;
  int score;
  int dartsThrown;
  double average;
  int turnStartScore;
  
  // Checkout-Stats
  int checkoutAttempts = 0;
  int successfulCheckouts = 0;
  int dartsOnDouble = 0;
  
  // NEU: Track alle 3-Dart Runden
  List<int> first3Darts = [];
  List<int> allRoundScores = [];  // NEU: Speichert Score jeder Runde
  
  X01Player({
    required this.player,
    required this.score,
    required this.dartsThrown,
    required this.average,
    int? turnStartScore,
  }) : turnStartScore = turnStartScore ?? score;
  
  double get checkoutPercentage =>
      checkoutAttempts == 0 ? 0.0 : (successfulCheckouts / checkoutAttempts) * 100;
  
  double get first3Average {
    if (first3Darts.length < 3) return 0.0;
    return (first3Darts[0] + first3Darts[1] + first3Darts[2]) / 3.0;
  }
}



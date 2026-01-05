import 'package:flutter/material.dart';
import 'dart:math';
import '../../models/player.dart';
import '../../services/player_service.dart';
import '../../widgets/dart_input_keyboard.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/mobile_game_layout.dart';
import '../../utils/platform_utils.dart';
import 'cricket_setup_screen.dart';
import '../../models/game_record.dart'; 

class CricketGameScreen extends StatefulWidget {
  final List<Player> players;
  final CricketMode mode;

  const CricketGameScreen({
    Key? key,
    required this.players,
    required this.mode,
  }) : super(key: key);

  @override
  State<CricketGameScreen> createState() => _CricketGameScreenState();
}

class _CricketGameScreenState extends State<CricketGameScreen> {
  late List<CricketPlayer> _playerData;
  late List<int> _numbers;
  int _currentPlayerIndex = 0;
  bool _gameFinished = false;
  int _dartsThrown = 0;
  List<CricketState> _history = [];

  @override
  void initState() {
    super.initState();
    _numbers = widget.mode == CricketMode.standard
        ? [20, 19, 18, 17, 16, 15, 25]
        : [20, 19, 18, 17, 16, 15, 14, 13, 12, 11, 10, 25];
        
    _playerData = widget.players
        .map((p) => CricketPlayer(
              player: p,
              hits: Map.fromIterable(_numbers, key: (n) => n, value: (_) => 0),
              score: 0,
              dartsThrown: 0,
              totalMarks: 0,  // NEU
            ))
        .toList();
  }


  CricketPlayer get _currentPlayer => _playerData[_currentPlayerIndex];

  void _saveState() {
    _history.add(CricketState(
      playerData: _playerData
          .map((pd) => CricketPlayer(
                player: pd.player,
                hits: Map.from(pd.hits),
                score: pd.score,
                dartsThrown: pd.dartsThrown,
                totalMarks: pd.totalMarks,  // NEU
              ))
          .toList(),
      currentPlayerIndex: _currentPlayerIndex,
      dartsThrown: _dartsThrown,
    ));
  }


  void _undo() {
    if (_history.isEmpty) return;
    setState(() {
      final lastState = _history.removeLast();
      _playerData = lastState.playerData;
      _currentPlayerIndex = lastState.currentPlayerIndex;
      _dartsThrown = lastState.dartsThrown;
    });
  }

  void _onHit(int number, int multiplier) {
    if (_gameFinished) return;
    
    _saveState();
    setState(() {
      int totalHits = multiplier;
      int currentHits = _currentPlayer.hits[number]!;
      int newHits = currentHits + totalHits;
      
      // NEU: Prüfe ob das Feld von ALLEN geschlossen ist
      bool fieldClosedByAll = _isNumberClosedByAll(number);
      
      // NEU: Marks NUR zählen wenn Feld NICHT von allen geschlossen
      if (!fieldClosedByAll) {
        _currentPlayer.totalMarks += multiplier;  // Single=1, Double=2, Triple=3
      }
      
      bool allOthersClosed = _playerData
          .where((p) => p != _currentPlayer)
          .every((p) => p.hits[number]! >= 3);
      
      if (newHits > 3 && !allOthersClosed) {
        int pointsToAdd = (newHits - 3) * number;
        if (number == 25) pointsToAdd = (newHits - 3) * 25;
        _currentPlayer.score += pointsToAdd;
        _currentPlayer.hits[number] = 3;
      } else if (newHits > 3) {
        _currentPlayer.hits[number] = 3;
      } else {
        _currentPlayer.hits[number] = newHits;
      }
      
      _dartsThrown++;
      _currentPlayer.dartsThrown++;  // NEU: Track pro Spieler
      
      _checkWinCondition();
      
      if (_dartsThrown >= 3 && !_gameFinished) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _nextPlayer();
        });
      }
    });
  }

  void _onMiss() {
    if (_gameFinished) return;
    
    _saveState();
    setState(() {
      _dartsThrown++;
      _currentPlayer.dartsThrown++;  // NEU: Track pro Spieler
      
      if (_dartsThrown >= 3) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _nextPlayer();
        });
      }
    });
  }

  void _checkWinCondition() {
    bool allClosed = _numbers.every((n) => _currentPlayer.hits[n]! >= 3);
    if (!allClosed) return;
    
    // Prüfe, ob der aktuelle Spieler mindestens so viele Punkte wie ALLE anderen hat
    bool hasEnoughPoints = _playerData
        .where((p) => p != _currentPlayer)
        .every((p) => _currentPlayer.score >= p.score);
    
    if (hasEnoughPoints) {
      _gameFinished = true;
      _showWinDialog();
    }
  }

  void _nextPlayer() {
    setState(() {
      _dartsThrown = 0;
      _currentPlayerIndex = (_currentPlayerIndex + 1) % _playerData.length;
    });
  }

  Future<void> _showWinDialog() async {
    final winner = _currentPlayer.player;
    final playerService = PlayerService();
    
    for (var pd in _playerData) {
      final stats = pd.player.stats;
      
      // Spiele tracken
      stats.cricketGamesPlayed += 1;
      if (pd == _currentPlayer) {
        stats.cricketGamesWon += 1;
      }
      
      // Marks berechnen
      stats.totalMarks += pd.totalMarks;
      
      // Rounds berechnen
      final rounds = (pd.dartsThrown / 3).ceil();
      stats.cricketRounds += rounds;
      
      // ✅ NEU: MPR dieses Spiels berechnen
      final gameMPR = rounds > 0 ? pd.totalMarks / rounds : 0.0;
      
      // ✅ NEU: Best Ever MPR tracken
      if (gameMPR > stats.bestMPR) {
        stats.bestMPR = gameMPR;
      }
      
      // ✅ NEU: GameRecord erstellen
      final gameRecord = GameRecord(
        timestamp: DateTime.now(),
        gameType: 'cricket',
        dartsThrown: pd.dartsThrown,
        marks: pd.totalMarks,
        mpr: gameMPR,
      );
      
      // ✅ NEU: Zur Liste hinzufügen (max 10)
      final recentGames = List<GameRecord>.from(pd.player.recentGames);
      recentGames.insert(0, gameRecord);
      if (recentGames.length > 10) {
        recentGames.removeRange(10, recentGames.length);
      }
      
      final playerId = pd.player.id;
      if (playerId != null) {
        final updatedPlayer = Player(
          id: playerId,
          name: pd.player.name,
          stats: stats,
          avatarPath: pd.player.avatarPath,
          recentGames: recentGames,  // ✅ NEU
        );
        await playerService.updatePlayer(updatedPlayer);
      }
    }
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('🎉 Gewonnen!'),
        content: Text(
          '${winner.name} hat gewonnen!\nPunktzahl: ${_currentPlayer.score}',
          style: const TextStyle(fontSize: 18),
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

  bool _isNumberClosedByAll(int number) {
    return _playerData.every((p) => p.hits[number]! >= 3);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);
    return isMobile ? _buildMobileLayout() : _buildDesktopLayout();
  }

  Widget _buildMobileLayout() {
    return MobileGameLayout(
      title: 'Cricket',
      topInfo: _buildCurrentPlayerBanner(),
      centerContent: SingleChildScrollView(  // ← NEU: Horizontal Scroll
        scrollDirection: Axis.horizontal,     // ← NEU
        child: _buildCricketTable(),
      ),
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
        title: const Text('Cricket'),
        backgroundColor: const Color(0xFF1A2C42),
      ),
      body: Row(
        children: [
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildCricketTable(),
                ),
              ),
            ),
          ),
          Container(
            width: 320,
            color: const Color(0xFF0A1628),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildCurrentPlayerBanner(),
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
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPlayerBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2D8659),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PlayerAvatar(
            player: _currentPlayer.player,
            radius: 18,
            backgroundColor: Colors.white,
          ),
          const SizedBox(width: 12),
          Text(
            _currentPlayer.player.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCricketTable() {
    return CricketScoreTable(
      numbers: _numbers,
      playerData: _playerData,
      currentPlayerIndex: _currentPlayerIndex,
      isNumberClosedByAll: _isNumberClosedByAll,
    );
  }
}

// Cricket Player Data
class CricketPlayer {
  final Player player;
  Map<int, int> hits;
  int score;
  int dartsThrown;
  int totalMarks;   // NEU: Track Darts pro Spieler
  
  CricketPlayer({
    required this.player,
    required this.hits,
    required this.score,
    this.dartsThrown = 0,
    this.totalMarks = 0,  // NEU
  });
}

// Cricket State für Undo
class CricketState {
  final List<CricketPlayer> playerData;
  final int currentPlayerIndex;
  final int dartsThrown;
  
  CricketState({
    required this.playerData,
    required this.currentPlayerIndex,
    required this.dartsThrown,
  });
}


// Cricket Score Table
class CricketScoreTable extends StatelessWidget {
  final List<int> numbers;
  final List<CricketPlayer> playerData;
  final int currentPlayerIndex;
  final bool Function(int) isNumberClosedByAll;

  const CricketScoreTable({
    Key? key,
    required this.numbers,
    required this.playerData,
    required this.currentPlayerIndex,
    required this.isNumberClosedByAll,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Table(
        border: TableBorder.all(color: Colors.white24, width: 1),
        columnWidths: {
          0: const FixedColumnWidth(80),
          for (int i = 1; i <= playerData.length; i++) i: const FixedColumnWidth(100),
          playerData.length + 1: const FixedColumnWidth(80),
        },
        children: [
          // Header Row
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFF1A2C42)),
            children: [
              const _TableCell(child: Text('Zahl', textAlign: TextAlign.center)),
              ...playerData.map((p) => _TableCell(
                    child: Text(
                      p.player.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )),
              const _TableCell(child: Text('', textAlign: TextAlign.center)),
            ],
          ),
          // Number Rows
          ...numbers.map((number) {
            final isClosed = isNumberClosedByAll(number);
            return TableRow(
              decoration: BoxDecoration(
                color: isClosed ? Colors.white.withOpacity(0.05) : null,
              ),
              children: [
                _TableCell(
                  child: Text(
                    number == 25 ? 'Bull' : number.toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isClosed ? TextDecoration.lineThrough : null,
                      color: isClosed ? Colors.white38 : Colors.white,
                    ),
                  ),
                ),
                ...playerData.map((p) => _HitMarkerCell(
                      hits: p.hits[number]!,
                      isClosed: isClosed,
                    )),
                _TableCell(
                  child: Icon(
                    isClosed ? Icons.lock : Icons.lock_open,
                    color: isClosed ? Colors.white38 : const Color(0xFF2D8659),
                    size: 20,
                  ),
                ),
              ],
            );
          }),
          // Score Row
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFF1A2C42)),
            children: [
              const _TableCell(
                child: Text(
                  'Punkte',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ...playerData.map((p) => _TableCell(
                    child: Text(
                      p.score.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  )),
              const _TableCell(child: Text('')),
            ],
          ),
        ],
      ),
    );
  }
}

class _TableCell extends StatelessWidget {
  final Widget child;

  const _TableCell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: child,
    );
  }
}

// CUSTOM HIT MARKER MIT PAINTER
class _HitMarkerCell extends StatelessWidget {
  final int hits;
  final bool isClosed;

  const _HitMarkerCell({required this.hits, required this.isClosed});

  @override
  Widget build(BuildContext context) {
    return _TableCell(
      child: Center(
        child: SizedBox(
          width: 25,
          height: 25,
          child: CustomPaint(
            painter: _HitMarkerPainter(
              hits: hits,
              color: isClosed ? Colors.white38 : const Color(0xFF2D8659),
            ),
          ),
        ),
      ),
    );
  }
}

class _HitMarkerPainter extends CustomPainter {
  final int hits;
  final Color color;

  _HitMarkerPainter({required this.hits, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final lineLength = size.width * 0.6;

    if (hits >= 1) {
      // 1. Treffer: Linie von links unten nach rechts oben (/)
      canvas.drawLine(
        Offset(center.dx - lineLength / 2, center.dy + lineLength / 2),
        Offset(center.dx + lineLength / 2, center.dy - lineLength / 2),
        paint,
      );
    }

    if (hits >= 2) {
      // 2. Treffer: Linie von rechts unten nach links oben (\) = ergibt X
      canvas.drawLine(
        Offset(center.dx + lineLength / 2, center.dy + lineLength / 2),
        Offset(center.dx - lineLength / 2, center.dy - lineLength / 2),
        paint,
      );
    }

    if (hits >= 3) {
      // 3. Treffer: Kreis um das X
      canvas.drawCircle(
        center,
        size.width * 0.4,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HitMarkerPainter oldDelegate) {
    return oldDelegate.hits != hits || oldDelegate.color != color;
  }
}

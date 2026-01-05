import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:async';
import '../../models/player.dart';
import '../../models/rpg_buff.dart';
import '../../widgets/dart_input_keyboard.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/mobile_game_layout.dart';
import '../../utils/platform_utils.dart';
import 'rpg_dartboard_painter.dart';

class RPGGameScreen extends StatefulWidget {
  final List<Player> players;
  final bool opponentsOnDoubles; // ✅ NEU
  final Set<String> buffSpawnTypes; // ✅ NEU

  const RPGGameScreen({
    Key? key,
    required this.players,
    this.opponentsOnDoubles = false, // Standard: deaktiviert
    this.buffSpawnTypes = const {'single', 'double', 'triple'}, // Standard: alle
  }) : super(key: key);

  @override
  State<RPGGameScreen> createState() => _RPGGameScreenState();
}

class _RPGGameScreenState extends State<RPGGameScreen> {
  late List<RPGPlayer> playerData;
  int currentPlayerIndex = 0;
  bool gameFinished = false;
  List<BoardBuff> boardBuffs = [];
  Map<String, int> opponentDoubles = {};
  bool isSlotMachineActive = false;
  int dartsThrown = 0;
  final int maxDarts = 3;
  int roundNumber = 0;
  
  List<Map<String, dynamic>> availableFields = [];

  final List<RPGState> _history = [];
  final GlobalKey<MobileGameLayoutState> _layoutKey = GlobalKey<MobileGameLayoutState>();

  @override
  void initState() {
    super.initState();
    _initializeGame();
  }

  void _initializeGame() {
    playerData = widget.players.map((p) => RPGPlayer(
      player: p,
      hp: 100,
      maxHp: 100,
      activeBuffs: [],
    )).toList();
    
    _initializeAvailableFields();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _startSlotMachine();
      }
    });
  }

  RPGPlayer get currentPlayer => playerData[currentPlayerIndex];
  
  void _initializeAvailableFields() {
    availableFields.clear();
    
    for (int segment = 1; segment <= 20; segment++) {
      // ✅ Nur Felder hinzufügen, die in buffSpawnTypes aktiviert sind
      if (widget.buffSpawnTypes.contains('single')) {
        availableFields.add({'segment': segment, 'ring': 'single'});
      }
      if (widget.buffSpawnTypes.contains('double')) {
        availableFields.add({'segment': segment, 'ring': 'double'});
      }
      if (widget.buffSpawnTypes.contains('triple')) {
        availableFields.add({'segment': segment, 'ring': 'triple'});
      }
    }
  
    // Bull (wenn Single aktiviert ist)
    if (widget.buffSpawnTypes.contains('single')) {
      availableFields.add({'segment': 25, 'ring': 'bull'});
    }
  }

  void _saveState() {
    _history.add(RPGState(
      playerData: playerData.map((p) => RPGPlayer(
        player: p.player,
        hp: p.hp,
        maxHp: p.maxHp,
        activeBuffs: List.from(p.activeBuffs),
      )).toList(),
      currentPlayerIndex: currentPlayerIndex,
      gameFinished: gameFinished,
      boardBuffs: List.from(boardBuffs),
      opponentDoubles: Map.from(opponentDoubles),
      dartsThrown: dartsThrown,
      roundNumber: roundNumber,
    ));
  }

  void _undo() {
    if (_history.isEmpty) return;
    if (!mounted) return;

    setState(() {
      final lastState = _history.removeLast();
      playerData = lastState.playerData;
      currentPlayerIndex = lastState.currentPlayerIndex;
      gameFinished = lastState.gameFinished;
      boardBuffs = lastState.boardBuffs;
      opponentDoubles = lastState.opponentDoubles;
      dartsThrown = lastState.dartsThrown;
      roundNumber = lastState.roundNumber;
    });
  }

  void _startSlotMachine() {
    if (!mounted) return;
    setState(() {
      isSlotMachineActive = true;
    });
    _runSlotMachineAnimation();
  }

  Future<void> _runSlotMachineAnimation() async {
    if (!mounted) return;

    final random = Random();
    final finalBuff = _getWeightedRandomBuff(random);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SlotMachineDialog(
        finalResult: finalBuff,
      ),
    );

    _placeBuff(finalBuff);
    _assignOpponentDoubles();

    if (!mounted) return;
    setState(() {
      isSlotMachineActive = false;
    });
  }

  BuffType _getWeightedRandomBuff(Random random) {
    List<BuffType> weightedList = [];
    BuffInfo.buffData.forEach((type, info) {
      int weight = 5 - info.rarity;
      for (int i = 0; i < weight; i++) {
        weightedList.add(type);
      }
    });
    return weightedList[random.nextInt(weightedList.length)];
  }

  void _placeBuff(BuffType buffType) {
    // Wenn keine Felder mehr frei, skip
    if (availableFields.isEmpty) return;
  
    final random = Random();
    
    // ✅ Wähle zufälliges freies Feld
    final selectedField = availableFields[random.nextInt(availableFields.length)];
    
    // ✅ Entferne Feld aus verfügbaren
    availableFields.remove(selectedField);
    
    if (!mounted) return;
    setState(() {
      boardBuffs.add(BoardBuff(
        type: buffType,
        segment: selectedField['segment'],
        ring: selectedField['ring'],
      ));
    });
  }

  
  // ✅ NEU: Hilfsfunktion prüft ob Feld schon belegt
  bool _isFieldOccupied(int segment, String ring) {
    // Bull-Spezialbehandlung: Beide Bull-Varianten blocken
    if (segment == 25) {
      return boardBuffs.any((b) => b.segment == 25);
    }
    
    // Normale Felder: Exakte Übereinstimmung
    return boardBuffs.any((b) => b.segment == segment && b.ring == ring);
  }

  void _assignOpponentDoubles() {
    final random = Random();
    opponentDoubles.clear();
    final usedSegments = <int>{};
  
    for (int i = 0; i < playerData.length; i++) {
      if (i != currentPlayerIndex) {
        final playerId = playerData[i].player.id ?? 'player_$i';
        int segment;
        do {
          segment = random.nextInt(20) + 1;
        } while (usedSegments.contains(segment));
        
        usedSegments.add(segment);
        
        // ✅ NEU: Speichere Segment mit Ring-Info
        opponentDoubles[playerId] = segment;
      }
    }
  }

  Map<String, String> _getOpponentNames() {
    Map<String, String> result = {};
    for (int i = 0; i < playerData.length; i++) {
      if (i != currentPlayerIndex) {
        final playerId = playerData[i].player.id ?? 'player_$i';
        result[playerId] = playerData[i].player.name;
      }
    }
    return result;
  }

  void _onHit(int number, int multiplier) {
    if (gameFinished || isSlotMachineActive) return;
    _saveState();

    final ring = multiplier == 1 ? 'single' : (multiplier == 2 ? 'double' : 'triple');
    _checkForBuff(number, ring);
    _checkForOpponentDouble(number, ring);

    if (!mounted) return;
    setState(() {
      dartsThrown++;
    });

    if (dartsThrown >= maxDarts) {
      _layoutKey.currentState?.closeKeyboard();
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _nextPlayer();
      });
    }
  }

  void _checkForBuff(int number, String ring) {
    final buffIndex = boardBuffs.indexWhere((b) {
      if (b.segment != number) return false;
      
      // Bull-Spezialbehandlung
      if (b.segment == 25) {
        return true;
      }
      
      return b.ring == ring;
    });
  
    if (buffIndex != -1) {
      final buff = boardBuffs[buffIndex];
      _applyBuff(buff.type);
  
      if (!mounted) return;
      setState(() {
        boardBuffs.removeAt(buffIndex);
        
        // ✅ Füge Feld wieder zu verfügbaren hinzu
        availableFields.add({
          'segment': buff.segment,
          'ring': buff.ring,
        });
      });
    }
  }


  void _applyBuff(BuffType buffType) {
    final info = BuffInfo.buffData[buffType];
    if (info == null) return;

    // ✅ CURSED CHECK: Buffs werden zu Debuffs
    final hasCursed = currentPlayer.activeBuffs.any((b) => b.type == BuffType.cursed);
    if (hasCursed && !info.isDebuff) {
      _showBuffMessage('👿 Verflucht! Buff wurde zu Debuff!');
      _applyDebuff(buffType); // Positiver Buff wird zum Debuff
      return;
    }

    if (info.isDebuff) {
      _applyDebuff(buffType);
    } else {
      _applyPositiveBuff(buffType);
    }
  }

  void _applyDebuff(BuffType buffType) {
    if (!mounted) return;

    switch (buffType) {
      case BuffType.curse:
        setState(() {
          currentPlayer.hp = (currentPlayer.hp - 5).clamp(0, 100);
        });
        _showBuffMessage('☠️ Fluch: -5 HP');
        break;

      case BuffType.poison:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(
            type: BuffType.poison,
            remainingRounds: 2,
          ));
        });
        _showBuffMessage('🧪 Gift: -3 HP pro Runde (2 Runden)');
        break;

      case BuffType.confusion:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(
            type: BuffType.confusion,
            remainingUses: 3,
            remainingRounds: 3,
          ));
        });
        _showBuffMessage('😵 Verwirrung: Fehlwürfe -3 HP (3 Würfe)');
        break;

      case BuffType.weakness:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(
            type: BuffType.weakness,
            remainingRounds: 2,
          ));
        });
        _showBuffMessage('💔 Schwäche: Halber Schaden (2 Runden)');
        break;

      case BuffType.cursed:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(
            type: BuffType.cursed,
            remainingRounds: 2,
          ));
        });
        _showBuffMessage('👿 Verflucht: Buffs → Debuffs (2 Runden)');
        break;

      default:
        break;
    }
  }

  void _applyPositiveBuff(BuffType buffType) {
    if (!mounted) return;

    switch (buffType) {
      case BuffType.heal5:
        setState(() {
          currentPlayer.hp = (currentPlayer.hp + 5).clamp(0, currentPlayer.maxHp);
        });
        _showBuffMessage('💚 +5 HP');
        break;

      case BuffType.heal10:
        setState(() {
          currentPlayer.hp = (currentPlayer.hp + 10).clamp(0, currentPlayer.maxHp);
        });
        _showBuffMessage('💚 +10 HP');
        break;

      case BuffType.heal15:
        setState(() {
          currentPlayer.hp = (currentPlayer.hp + 15).clamp(0, currentPlayer.maxHp);
        });
        _showBuffMessage('💚 +15 HP');
        break;

      case BuffType.regeneration:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(
            type: BuffType.regeneration,
            remainingRounds: 3,
          ));
        });
        _showBuffMessage('💖 Regeneration: +3 HP pro Runde (3 Runden)');
        break;

      case BuffType.dmg5:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(type: BuffType.dmg5));
        });
        _showBuffMessage('⚔️ +5 Schaden für nächsten Angriff');
        break;

      case BuffType.dmg10:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(type: BuffType.dmg10));
        });
        _showBuffMessage('⚔️ +10 Schaden für nächsten Angriff');
        break;

      case BuffType.criticalHit:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(type: BuffType.criticalHit));
        });
        _showBuffMessage('💥 Kritschlag: 2x Schaden');
        break;

      case BuffType.shield:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(type: BuffType.shield));
        });
        _showBuffMessage('🛡️ Schild: Blockt nächsten Angriff');
        break;

      case BuffType.bigShield:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(
            type: BuffType.bigShield,
            remainingUses: 2,
          ));
        });
        _showBuffMessage('🛡️ Großer Schild: Blockt 2 Angriffe');
        break;

      case BuffType.reflect:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(
            type: BuffType.reflect,
            remainingRounds: 2,
          ));
        });
        _showBuffMessage('🔄 Reflekt: Spiegelt Angriffe (2 Runden)');
        break;

      case BuffType.luckyShot:
        setState(() {
          currentPlayer.activeBuffs.add(ActiveBuff(type: BuffType.luckyShot));
        });
        _showBuffMessage('🍀 Glückswurf: Nächster Fehlwurf zählt nicht');
        break;

      case BuffType.magnet:
        _applyMagnet();
        break;

      case BuffType.freezer:
        _applyFreezer();
        break;

      default:
        break;
    }
  }

  void _applyMagnet() {
    if (boardBuffs.isEmpty) {
      _showBuffMessage('🧲 Magnet: Keine Buffs verfügbar');
      return;
    }

    final random = Random();
    final randomBuff = boardBuffs[random.nextInt(boardBuffs.length)];
    
    setState(() {
      boardBuffs.remove(randomBuff);
    });
    
    _showBuffMessage('🧲 Magnet sammelt ${BuffInfo.getInfo(randomBuff.type)?.icon ?? "?"} ${BuffInfo.getInfo(randomBuff.type)?.name ?? "Buff"}');
    _applyBuff(randomBuff.type);
  }

  void _applyFreezer() {
    // Wähle zufälligen Gegner
    final opponents = playerData.where((p) => p != currentPlayer).toList();
    if (opponents.isEmpty) return;

    final random = Random();
    final target = opponents[random.nextInt(opponents.length)];
    
    setState(() {
      target.activeBuffs.add(ActiveBuff(
        type: BuffType.freezer,
        remainingUses: 1, // Verliert 1 Wurf
      ));
    });
    
    _showBuffMessage('❄️ ${target.player.name} muss 1 Runde aussetzen!');
  }

  void _checkForOpponentDouble(int number, String ring) {
    for (var entry in opponentDoubles.entries) {
      if (entry.value == number) {
        final targetIndex = playerData.indexWhere(
          (p) => (p.player.id ?? 'player_${playerData.indexOf(p)}') == entry.key,
        );
        
        if (targetIndex != -1 && targetIndex != currentPlayerIndex) {
          // ✅ NEU: Prüfe basierend auf opponentsOnDoubles Setting
          if (widget.opponentsOnDoubles) {
            // Nur Doubles machen Schaden
            if (ring == 'double') {
              _dealDamageToPlayer(targetIndex, 10);
            }
          } else {
            // Alle Treffer (Single, Double, Triple) machen Schaden
            _dealDamageToPlayer(targetIndex, 10);
          }
        }
      }
    }
  }

  void _dealDamageToPlayer(int targetIndex, int baseDamage) {
    final attacker = currentPlayer;
    final target = playerData[targetIndex];

    int damage = baseDamage;

    // ✅ ANGRIFFS-BUFFS ANWENDEN
    // dmg5 / dmg10
    final dmg5Index = attacker.activeBuffs.indexWhere((b) => b.type == BuffType.dmg5);
    if (dmg5Index != -1) {
      damage += 5;
      attacker.activeBuffs.removeAt(dmg5Index);
      _showBuffMessage('⚔️ +5 Schaden angewendet!');
    }

    final dmg10Index = attacker.activeBuffs.indexWhere((b) => b.type == BuffType.dmg10);
    if (dmg10Index != -1) {
      damage += 10;
      attacker.activeBuffs.removeAt(dmg10Index);
      _showBuffMessage('⚔️ +10 Schaden angewendet!');
    }

    // criticalHit (2x Schaden)
    final critIndex = attacker.activeBuffs.indexWhere((b) => b.type == BuffType.criticalHit);
    if (critIndex != -1) {
      damage *= 2;
      attacker.activeBuffs.removeAt(critIndex);
      _showBuffMessage('💥 KRITISCHER TREFFER! 2x Schaden!');
    }

    // weakness (Halber Schaden)
    if (attacker.activeBuffs.any((b) => b.type == BuffType.weakness)) {
      damage = (damage / 2).round();
      _showBuffMessage('💔 Schwäche: Nur halber Schaden!');
    }

    // ✅ DEFENSIVE BUFFS DES ZIELS
    // Reflect (Spiegelt Angriff)
    if (target.activeBuffs.any((b) => b.type == BuffType.reflect)) {
      setState(() {
        attacker.hp = (attacker.hp - damage).clamp(0, 100);
      });
      _showBuffMessage('🔄 ${target.player.name} reflektiert ${damage} Schaden zurück!');
      return;
    }

    // Shield / BigShield (Blockt Angriff)
    final shieldIndex = target.activeBuffs.indexWhere((b) => 
      b.type == BuffType.shield || b.type == BuffType.bigShield
    );
    
    if (shieldIndex != -1) {
      final shield = target.activeBuffs[shieldIndex];
      
      if (shield.type == BuffType.shield) {
        target.activeBuffs.removeAt(shieldIndex);
        _showBuffMessage('🛡️ ${target.player.name} blockt den Angriff!');
        return;
      } else if (shield.type == BuffType.bigShield) {
        shield.remainingUses = (shield.remainingUses ?? 2) - 1;
        if (shield.remainingUses! <= 0) {
          target.activeBuffs.removeAt(shieldIndex);
        }
        _showBuffMessage('🛡️ ${target.player.name} blockt den Angriff! (${shield.remainingUses ?? 0} übrig)');
        return;
      }
    }

    // ✅ SCHADEN ANWENDEN
    setState(() {
      target.hp = (target.hp - damage).clamp(0, 100);
    });
    
    _showBuffMessage('💥 ${target.player.name} erleidet ${damage} Schaden!');

    // Check Game Over
    if (target.hp <= 0) {
      _checkGameOver();
    }
  }

  void _onMiss() {
    if (gameFinished || isSlotMachineActive) return;
    _saveState();

    // ✅ LUCKY SHOT (Fehlwurf zählt nicht)
    final luckyIndex = currentPlayer.activeBuffs.indexWhere((b) => b.type == BuffType.luckyShot);
    if (luckyIndex != -1) {
      currentPlayer.activeBuffs.removeAt(luckyIndex);
      _showBuffMessage('🍀 Glückswurf! Fehlwurf zählt nicht!');
      return; // Wurf zählt nicht, kein dartsThrown++
    }

    // ✅ CONFUSION (Fehlwurf macht -3 HP)
    final confusionIndex = currentPlayer.activeBuffs.indexWhere((b) => b.type == BuffType.confusion);
    if (confusionIndex != -1) {
      final confusion = currentPlayer.activeBuffs[confusionIndex];
      setState(() {
        currentPlayer.hp = (currentPlayer.hp - 3).clamp(0, 100);
      });
      _showBuffMessage('😵 Verwirrung: -3 HP durch Fehlwurf!');
      
      confusion.remainingUses = (confusion.remainingUses ?? 3) - 1;
      if (confusion.remainingUses! <= 0) {
        currentPlayer.activeBuffs.removeAt(confusionIndex);
      }
    }

    if (!mounted) return;
    setState(() {
      dartsThrown++;
    });

    if (dartsThrown >= maxDarts) {
      _layoutKey.currentState?.closeKeyboard();
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _nextPlayer();
      });
    }
  }

  void _nextPlayer() {
    if (!mounted) return;
  
    // ✅ Verarbeite Buffs/Debuffs AM ENDE der Runde des aktuellen Spielers
    _processTurnEndBuffs();
  
    // Berechne nächsten Spieler-Index
    int nextIndex = (currentPlayerIndex + 1) % playerData.length;
  
    // ✅ Prüfe Freezer NACHDEM der Index berechnet wurde
    final nextPlayer = playerData[nextIndex];
    final freezerIndex = nextPlayer.activeBuffs.indexWhere((b) => b.type == BuffType.freezer);
    
    if (freezerIndex != -1) {
      // ✅ Entferne Freezer SOFORT
      nextPlayer.activeBuffs.removeAt(freezerIndex);
      _showBuffMessage('❄️ ${nextPlayer.player.name} ist eingefroren! Wurf übersprungen!');
      
      // Springe zum übernächsten Spieler
      nextIndex = (nextIndex + 1) % playerData.length;
    }
  
    setState(() {
      dartsThrown = 0;
      currentPlayerIndex = nextIndex;
      if (currentPlayerIndex == 0) {
        roundNumber++;
      }
    });
  
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _startSlotMachine();
    });
  }


  // ✅ NEU: Wird nur für den aktuellen Spieler am Ende seiner Runde ausgeführt
  void _processTurnEndBuffs() {
    final player = currentPlayer;
    final buffsToRemove = <ActiveBuff>[];
  
    for (var buff in player.activeBuffs) {
      bool shouldRemove = false;
  
      // Rounds-based Buffs (nur für aktuellen Spieler)
      if (buff.remainingRounds != null) {
        // ✅ WICHTIG: Rundeneffekte ERST anwenden, DANN Counter runter
        // (außer bei Confusion, das ist Uses-basiert)
        if (buff.type == BuffType.regeneration) {
          player.hp = (player.hp + 3).clamp(0, player.maxHp);
          _showBuffMessage('💖 Regeneration: +3 HP');
        } else if (buff.type == BuffType.poison) {
          player.hp = (player.hp - 3).clamp(0, 100);
          _showBuffMessage('🧪 Gift: -3 HP');
        }
  
        // Counter runter zählen
        buff.remainingRounds = buff.remainingRounds! - 1;
        
        if (buff.remainingRounds! <= 0) {
          shouldRemove = true;
          
          // Entfernungsmeldung
          if (buff.type == BuffType.regeneration) {
            _showBuffMessage('💖 Regeneration abgelaufen');
          } else if (buff.type == BuffType.poison) {
            _showBuffMessage('🧪 Gift abgelaufen');
          } else if (buff.type == BuffType.reflect) {
            _showBuffMessage('🔄 Reflekt abgelaufen');
          } else if (buff.type == BuffType.weakness) {
            _showBuffMessage('💔 Schwäche abgelaufen');
          } else if (buff.type == BuffType.cursed) {
            _showBuffMessage('👿 Fluch abgelaufen');
          }
        }
      }
  
      // Uses-based Buffs werden separat gehandhabt (Confusion wird bei Miss reduziert)
      // Shield/BigShield werden bei Angriffen reduziert
      // dmg/crit werden bei Angriff verbraucht
  
      if (shouldRemove) {
        buffsToRemove.add(buff);
      }
    }
  
    player.activeBuffs.removeWhere((b) => buffsToRemove.contains(b));
    
    // Check Game Over nach Gift-Schaden
    if (player.hp <= 0) {
      _checkGameOver();
    }
  }



  void _checkGameOver() {
    final alivePlayers = playerData.where((p) => p.hp > 0).toList();
    
    if (alivePlayers.length == 1) {
      setState(() {
        gameFinished = true;
      });
      
      _showWinDialog(alivePlayers.first);
    }
  }

  void _showWinDialog(RPGPlayer winner) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('🎉 SIEG!'),
        content: Text(
          '${winner.player.name} hat gewonnen!\n\nVerbleibende HP: ${winner.hp}/${winner.maxHp}',
          style: const TextStyle(fontSize: 16),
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

  void _showBuffMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF2C3E50),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);
    return isMobile ? _buildMobileLayout() : _buildDesktopLayout(); // ✅ Jetzt mit Desktop
  }

  Widget _buildMobileLayout() {
    return MobileGameLayout(
      key: _layoutKey,
      title: 'RPG Darts',
      onInfoPressed: _showInfo,
      topInfo: _buildTopInfo(),
      centerContent: _buildBoard(),
      keyboard: DartInputKeyboard(
        onHit: _onHit,
        onMiss: _onMiss,
        onUndo: _history.isNotEmpty ? _undo : null,
        enabled: !gameFinished && !isSlotMachineActive,
        currentThrow: dartsThrown + 1,
      ),
    );
  }
  
  Widget _buildDesktopLayout() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RPG Darts'),
        backgroundColor: const Color(0xFF1A2C42),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showInfo,
          ),
        ],
      ),
      body: Row(
        children: [
          // LINKS: Board
          Expanded(
            flex: 3,
            child: Center(child: _buildBoard()),
          ),
          
          // RECHTS: Spieler-Grid + Tastatur
          Container(
            width: 320,
            color: const Color(0xFF0A1628),
            child: Column(
              children: [
                // Spieler-Grid oben
                Expanded(
                  child: _buildPlayerGrid(),
                ),
                // Tastatur unten
                DartInputKeyboard(
                  onHit: _onHit,
                  onMiss: _onMiss,
                  onUndo: _history.isNotEmpty ? _undo : null,
                  enabled: !gameFinished && !isSlotMachineActive,
                  dartsRemaining: maxDarts - dartsThrown,
                ),
              ],
            ),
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
          childAspectRatio: 2.08, // Rechteckig (breiter als hoch)
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
        ),
        itemCount: playerData.length,
        itemBuilder: (context, index) {
          final player = playerData[index];
          final isCurrentPlayer = index == currentPlayerIndex;
  
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: isCurrentPlayer 
                ? const Color(0xFF2D8659) 
                : const Color(0xFF1A2C42),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isCurrentPlayer ? Colors.greenAccent : Colors.white24,
                width: isCurrentPlayer ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                // Avatar links
                PlayerAvatar(
                  player: player.player,
                  radius: 14,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(width: 6),
                
                // Info rechts
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.player.name,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isCurrentPlayer ? FontWeight.bold : FontWeight.normal,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: player.hp / player.maxHp,
                            backgroundColor: Colors.transparent,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              player.hp > 50 ? Colors.green : 
                              player.hp > 25 ? Colors.orange : Colors.red,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 1),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${player.hp}/${player.maxHp}',
                            style: const TextStyle(
                              fontSize: 8,
                              color: Colors.white70,
                            ),
                          ),
                          if (player.activeBuffs.isNotEmpty)
                            Row(
                              children: player.activeBuffs.take(2).map((buff) {
                                final info = BuffInfo.getInfo(buff.type);
                                return Text(
                                  info?.icon ?? '',
                                  style: const TextStyle(fontSize: 8),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  
  Widget _buildCurrentPlayerBanner() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2D8659),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          PlayerAvatar(
            player: currentPlayer.player,
            radius: 30,
            backgroundColor: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            currentPlayer.player.name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${currentPlayer.hp}/${currentPlayer.maxHp} HP',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),
          if (currentPlayer.activeBuffs.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: currentPlayer.activeBuffs.map((buff) {
                final info = BuffInfo.getInfo(buff.type);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: info?.isDebuff == true 
                      ? Colors.red.withOpacity(0.3) 
                      : Colors.green.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: info?.isDebuff == true ? Colors.red : Colors.green,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        info?.icon ?? '',
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        info?.name ?? '',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }


  Widget _buildTopInfo() {
    return Container(
      color: const Color(0xFF1A2C42),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: playerData.map((p) => _buildPlayerCard(p)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerCard(RPGPlayer player) {
    final isCurrentPlayer = player == currentPlayer;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isCurrentPlayer 
            ? const Color(0xFF2C3E50) 
            : const Color(0xFF0A1628),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isCurrentPlayer ? Colors.greenAccent : Colors.white24,
            width: isCurrentPlayer ? 3 : 1,
          ),
        ),
        child: Column(
          children: [
            PlayerAvatar(player: player.player),
            const SizedBox(height: 4),
            Text(
              player.player.name,
              style: TextStyle(
                color: isCurrentPlayer ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: isCurrentPlayer ? FontWeight.bold : FontWeight.normal,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            _buildHealthBar(player),
            if (player.activeBuffs.isNotEmpty) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 2,
                children: player.activeBuffs.take(3).map((buff) {
                  final info = BuffInfo.getInfo(buff.type);
                  return Text(
                    info?.icon ?? '',
                    style: const TextStyle(fontSize: 12),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHealthBar(RPGPlayer player) {
    final percentage = player.hp / player.maxHp;
    final color = percentage > 0.5
        ? Colors.green
        : percentage > 0.25
            ? Colors.orange
            : Colors.red;

    return Column(
      children: [
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(4),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${player.hp}/${player.maxHp} HP',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildBoard() {
    return AspectRatio(
      aspectRatio: 1,
      child: RPGDartboardDisplay(
        boardBuffs: boardBuffs,
        opponentDoubles: opponentDoubles,
        opponentNames: _getOpponentNames(),
      ),
    );
  }

  void _showInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A2C42),
        title: const Text(
          'RPG Darts - Spielregeln',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRulesSection(),
              const SizedBox(height: 20),
              _buildBuffLegend(),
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

  Widget _buildRulesSection() {
    final rules = [
      'Jeder Spieler hat 100 HP',
      'Slot Machine zu Rundenbeginn generiert Buffs/Debuffs',
      'Buffs werden zufällig auf dem Board platziert',
      'Triffst du ein Buff-Feld, wird es aktiviert',
      'Opponent Doubles: Double-Felder schaden Gegnern (-10 HP)',
      '3 Würfe pro Runde, dann Spielerwechsel',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '📋 Spielregeln:',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 12),
        ...rules.map((rule) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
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
          _BuffLegendEntry('❄️', 'Freezer', 'Nächster Gegner muss aussetzen'),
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

// ✅ NEU: Slot Machine Dialog Widget
class SlotMachineDialog extends StatefulWidget {
  final BuffType finalResult;

  const SlotMachineDialog({
    Key? key,
    required this.finalResult,
  }) : super(key: key);

  @override
  State<SlotMachineDialog> createState() => _SlotMachineDialogState();
}

class _SlotMachineDialogState extends State<SlotMachineDialog> {
  BuffType? currentDisplay;
  bool isSpinning = true;

  @override
  void initState() {
    super.initState();
    _runAnimation();
  }

  Future<void> _runAnimation() async {
    final random = Random();
    
    // Schnelles Drehen
    for (int i = 0; i < 30; i++) {
      if (!mounted) return;
      
      setState(() {
        currentDisplay = BuffType.values[random.nextInt(BuffType.values.length)];
      });
      
      int delay = 50 + (i > 20 ? (i - 20) * 20 : 0);
      await Future.delayed(Duration(milliseconds: delay));
    }
    
    // Finales Ergebnis
    if (!mounted) return;
    setState(() {
      currentDisplay = widget.finalResult;
      isSpinning = false;
    });
    
    // Dialog automatisch schließen
    await Future.delayed(const Duration(milliseconds: 1500));
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = currentDisplay != null ? BuffInfo.getInfo(currentDisplay!) : null;
    
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2C42),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber, width: 3),
          boxShadow: const [
            BoxShadow(
              color: Colors.black87,
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isSpinning ? '🎰 SLOT MACHINE' : '🎉 ERGEBNIS',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.amber,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: Center(
                child: info != null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            info.icon,
                            style: const TextStyle(fontSize: 80),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            info.name,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: info.isDebuff ? Colors.red : Colors.green,
                            ),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(),
              ),
            ),
            if (!isSpinning && info != null) ...[
              const SizedBox(height: 16),
              Text(
                info.description,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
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

// RPG Player & State Classes
class RPGPlayer {
  final Player player;
  int hp;
  int maxHp;
  List<ActiveBuff> activeBuffs;

  RPGPlayer({
    required this.player,
    required this.hp,
    required this.maxHp,
    required this.activeBuffs,
  });
}

class RPGState {
  final List<RPGPlayer> playerData;
  final int currentPlayerIndex;
  final bool gameFinished;
  final List<BoardBuff> boardBuffs;
  final Map<String, int> opponentDoubles;
  final int dartsThrown;
  final int roundNumber;

  RPGState({
    required this.playerData,
    required this.currentPlayerIndex,
    required this.gameFinished,
    required this.boardBuffs,
    required this.opponentDoubles,
    required this.dartsThrown,
    required this.roundNumber,
  });
}

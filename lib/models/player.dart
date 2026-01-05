import 'game_record.dart';  // ✅ NEU: Import hinzufügen

class Player {
  final String? id;
  final String name;
  final PlayerStats stats;
  final String? avatarPath;
  final List<GameRecord> recentGames;  // ✅ NEU

  Player({
    this.id,
    required this.name,
    required this.stats,
    this.avatarPath,
    List<GameRecord>? recentGames,  // ✅ NEU
  }) : recentGames = recentGames ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'stats': stats.toJson(),
        'avatarPath': avatarPath,
        'recentGames': recentGames.map((g) => g.toJson()).toList(),  // ✅ NEU
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String?,
      name: json['name'] as String? ?? '',
      stats: json['stats'] != null
          ? PlayerStats.fromJson(json['stats'] as Map<String, dynamic>)
          : PlayerStats(),
      avatarPath: json['avatarPath'] as String?,
      recentGames: json['recentGames'] != null  // ✅ NEU
          ? (json['recentGames'] as List)
              .map((g) => GameRecord.fromJson(g))
              .toList()
          : [],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Player && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class PlayerStats {
  // X01 Stats
  int x01GamesPlayed;
  int x01GamesWon;
  int totalDartsThrown;
  int totalScore;
  int highest180s;
  int highest140Plus;
  int highestCheckout;
  int checkoutsAttempted;
  int checkoutsHit;
  int totalDartsOnDouble;

  // Cricket Stats
  int cricketGamesPlayed;
  int cricketGamesWon;
  int totalMarks;
  int cricketRounds;

  // Raid Boss Stats
  int raidBossesKilled;
  int totalDamageDealt;
  int sealsDestroyed;
  int raidBossGamesPlayed;
  int highestDamageInGame;
  int highestCombo;
  int totalCriticalHits;

  // RPG Stats
  int rpgGamesPlayed;
  int rpgGamesWon;

  // ✅ NEU: Best Ever Stats
  double bestX01Average;
  double bestMPR;
  int most180sInGame;
  int most140PlusInGame;

  PlayerStats({
    this.x01GamesPlayed = 0,
    this.x01GamesWon = 0,
    this.totalDartsThrown = 0,
    this.totalScore = 0,
    this.highest180s = 0,
    this.highest140Plus = 0,
    this.highestCheckout = 0,
    this.checkoutsAttempted = 0,
    this.checkoutsHit = 0,
    this.totalDartsOnDouble = 0,
    this.cricketGamesPlayed = 0,
    this.cricketGamesWon = 0,
    this.totalMarks = 0,
    this.cricketRounds = 0,
    this.raidBossesKilled = 0,
    this.totalDamageDealt = 0,
    this.sealsDestroyed = 0,
    this.raidBossGamesPlayed = 0,
    this.highestDamageInGame = 0,
    this.highestCombo = 0,
    this.totalCriticalHits = 0,
    this.rpgGamesPlayed = 0,
    this.rpgGamesWon = 0,
    // ✅ NEU: Best Ever
    this.bestX01Average = 0.0,
    this.bestMPR = 0.0,
    this.most180sInGame = 0,
    this.most140PlusInGame = 0,
  });

  // Berechnete Stats - Lifetime
  double get x01Average {
    if (totalDartsThrown == 0) return 0;
    return (totalScore / totalDartsThrown) * 3;
  }

  double get ppd {
    if (totalDartsThrown == 0) return 0;
    return totalScore / totalDartsThrown;
  }

  double get checkoutPercentage {
    if (checkoutsAttempted == 0) return 0;
    return (checkoutsHit / checkoutsAttempted) * 100;
  }

  double get x01WinRate {
    if (x01GamesPlayed == 0) return 0;
    return (x01GamesWon / x01GamesPlayed) * 100;
  }

  double get mpr {
    if (cricketRounds == 0) return 0;
    return totalMarks / cricketRounds;
  }

  double get cricketWinRate {
    if (cricketGamesPlayed == 0) return 0;
    return (cricketGamesWon / cricketGamesPlayed) * 100;
  }

  double get averageDartsPerDouble {
    if (checkoutsHit == 0) return 0;
    return totalDartsOnDouble / checkoutsHit;
  }

  double get averageDamagePerGame {
    if (raidBossGamesPlayed == 0) return 0;
    return totalDamageDealt / raidBossGamesPlayed;
  }

  double get raidBossWinRate {
    if (raidBossGamesPlayed == 0) return 0;
    return (raidBossesKilled / raidBossGamesPlayed) * 100;
  }

  // ✅ NEU: Recent Form Getter (Letzte 10 Spiele)
  double recentX01Average(List<GameRecord> recentGames) {
    final x01Games = recentGames
        .where((g) => g.gameType == 'x01' && g.average != null)
        .take(10)
        .toList();

    if (x01Games.isEmpty) return 0.0;

    final sum = x01Games.fold(0.0, (sum, game) => sum + game.average!);
    return sum / x01Games.length;
  }

  double recentCheckoutPercentage(List<GameRecord> recentGames) {
    final x01Games = recentGames
        .where((g) => g.gameType == 'x01')
        .take(10)
        .toList();

    if (x01Games.isEmpty) return 0.0;

    int totalAttempts = 0;
    int totalHits = 0;

    for (var game in x01Games) {
      totalAttempts += game.checkoutAttempts ?? 0;
      totalHits += game.checkoutsHit ?? 0;
    }

    if (totalAttempts == 0) return 0.0;
    return (totalHits / totalAttempts) * 100;
  }

  double recentMPR(List<GameRecord> recentGames) {
    final cricketGames = recentGames
        .where((g) => g.gameType == 'cricket' && g.mpr != null)
        .take(10)
        .toList();

    if (cricketGames.isEmpty) return 0.0;

    final sum = cricketGames.fold(0.0, (sum, game) => sum + game.mpr!);
    return sum / cricketGames.length;
  }

  Map<String, dynamic> toJson() => {
        'x01GamesPlayed': x01GamesPlayed,
        'x01GamesWon': x01GamesWon,
        'totalDartsThrown': totalDartsThrown,
        'totalScore': totalScore,
        'highest180s': highest180s,
        'highest140Plus': highest140Plus,
        'highestCheckout': highestCheckout,
        'checkoutsAttempted': checkoutsAttempted,
        'checkoutsHit': checkoutsHit,
        'totalDartsOnDouble': totalDartsOnDouble,
        'cricketGamesPlayed': cricketGamesPlayed,
        'cricketGamesWon': cricketGamesWon,
        'totalMarks': totalMarks,
        'cricketRounds': cricketRounds,
        'raidBossesKilled': raidBossesKilled,
        'totalDamageDealt': totalDamageDealt,
        'sealsDestroyed': sealsDestroyed,
        'raidBossGamesPlayed': raidBossGamesPlayed,
        'highestDamageInGame': highestDamageInGame,
        'highestCombo': highestCombo,
        'totalCriticalHits': totalCriticalHits,
        'rpgGamesPlayed': rpgGamesPlayed,
        'rpgGamesWon': rpgGamesWon,
        // ✅ NEU
        'bestX01Average': bestX01Average,
        'bestMPR': bestMPR,
        'most180sInGame': most180sInGame,
        'most140PlusInGame': most140PlusInGame,
      };

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    return PlayerStats(
      x01GamesPlayed: json['x01GamesPlayed'] as int? ?? 0,
      x01GamesWon: json['x01GamesWon'] as int? ?? 0,
      totalDartsThrown: json['totalDartsThrown'] as int? ?? 0,
      totalScore: json['totalScore'] as int? ?? 0,
      highest180s: json['highest180s'] as int? ?? 0,
      highest140Plus: json['highest140Plus'] as int? ?? 0,
      highestCheckout: json['highestCheckout'] as int? ?? 0,
      checkoutsAttempted: json['checkoutsAttempted'] as int? ?? 0,
      checkoutsHit: json['checkoutsHit'] as int? ?? 0,
      totalDartsOnDouble: json['totalDartsOnDouble'] as int? ?? 0,
      cricketGamesPlayed: json['cricketGamesPlayed'] as int? ?? 0,
      cricketGamesWon: json['cricketGamesWon'] as int? ?? 0,
      totalMarks: json['totalMarks'] as int? ?? 0,
      cricketRounds: json['cricketRounds'] as int? ?? 0,
      raidBossesKilled: json['raidBossesKilled'] as int? ?? 0,
      totalDamageDealt: json['totalDamageDealt'] as int? ?? 0,
      sealsDestroyed: json['sealsDestroyed'] as int? ?? 0,
      raidBossGamesPlayed: json['raidBossGamesPlayed'] as int? ?? 0,
      highestDamageInGame: json['highestDamageInGame'] as int? ?? 0,
      highestCombo: json['highestCombo'] as int? ?? 0,
      totalCriticalHits: json['totalCriticalHits'] as int? ?? 0,
      rpgGamesPlayed: json['rpgGamesPlayed'] as int? ?? 0,
      rpgGamesWon: json['rpgGamesWon'] as int? ?? 0,
      // ✅ NEU
      bestX01Average: (json['bestX01Average'] as num?)?.toDouble() ?? 0.0,
      bestMPR: (json['bestMPR'] as num?)?.toDouble() ?? 0.0,
      most180sInGame: json['most180sInGame'] as int? ?? 0,
      most140PlusInGame: json['most140PlusInGame'] as int? ?? 0,
    );
  }
}

class GameRecord {
  final DateTime timestamp;
  final String gameType;  // 'x01' oder 'cricket'
  
  // X01 Daten
  final int? dartsThrown;
  final int? scoreThrown;
  final double? average;
  final int? checkoutAttempts;
  final int? checkoutsHit;
  
  // Cricket Daten
  final int? marks;
  final double? mpr;
  
  GameRecord({
    required this.timestamp,
    required this.gameType,
    this.dartsThrown,
    this.scoreThrown,
    this.average,
    this.checkoutAttempts,
    this.checkoutsHit,
    this.marks,
    this.mpr,
  });
  
  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'gameType': gameType,
    'dartsThrown': dartsThrown,
    'scoreThrown': scoreThrown,
    'average': average,
    'checkoutAttempts': checkoutAttempts,
    'checkoutsHit': checkoutsHit,
    'marks': marks,
    'mpr': mpr,
  };
  
  factory GameRecord.fromJson(Map<String, dynamic> json) {
    return GameRecord(
      timestamp: DateTime.parse(json['timestamp']),
      gameType: json['gameType'],
      dartsThrown: json['dartsThrown'],
      scoreThrown: json['scoreThrown'],
      average: json['average']?.toDouble(),
      checkoutAttempts: json['checkoutAttempts'],
      checkoutsHit: json['checkoutsHit'],
      marks: json['marks'],
      mpr: json['mpr']?.toDouble(),
    );
  }
}

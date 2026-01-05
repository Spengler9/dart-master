enum BuffType {
  // Heilung
  heal5,
  heal10,
  heal15,
  regeneration,

  // Angriff
  dmg5,
  dmg10,
  criticalHit,

  // Defensive
  shield,
  bigShield,
  reflect,

  // Utility
  luckyShot,
  magnet,
  freezer,

  // Debuffs
  curse,
  poison,
  confusion,
  weakness,
  cursed,
}

class BuffInfo {
  final BuffType type;
  final String name;
  final String icon;
  final String description;
  final bool isDebuff;
  final int rarity;

  const BuffInfo({
    required this.type,
    required this.name,
    required this.icon,
    required this.description,
    required this.isDebuff,
    required this.rarity,
  });

  static const Map<BuffType, BuffInfo> buffData = {
    // Heilung
    BuffType.heal5: BuffInfo(
      type: BuffType.heal5,
      name: '+5 HP',
      icon: '💚',
      description: 'Heilt sofort 5 HP',
      isDebuff: false,
      rarity: 1,
    ),
    BuffType.heal10: BuffInfo(
      type: BuffType.heal10,
      name: '+10 HP',
      icon: '💚',
      description: 'Heilt sofort 10 HP',
      isDebuff: false,
      rarity: 2,
    ),
    BuffType.heal15: BuffInfo(
      type: BuffType.heal15,
      name: '+15 HP',
      icon: '💚',
      description: 'Heilt sofort 15 HP',
      isDebuff: false,
      rarity: 3,
    ),
    BuffType.regeneration: BuffInfo(
      type: BuffType.regeneration,
      name: 'Regeneration',
      icon: '💖',
      description: '+3 HP pro Runde (3 Runden)',
      isDebuff: false,
      rarity: 3,
    ),

    // Angriff
    BuffType.dmg5: BuffInfo(
      type: BuffType.dmg5,
      name: '+5 DMG',
      icon: '⚔️',
      description: 'Nächster Angriff +5 Schaden',
      isDebuff: false,
      rarity: 2,
    ),
    BuffType.dmg10: BuffInfo(
      type: BuffType.dmg10,
      name: '+10 DMG',
      icon: '⚔️',
      description: 'Nächster Angriff +10 Schaden',
      isDebuff: false,
      rarity: 3,
    ),
    BuffType.criticalHit: BuffInfo(
      type: BuffType.criticalHit,
      name: 'Kritschlag',
      icon: '💥',
      description: 'Nächster Angriff 2x Schaden',
      isDebuff: false,
      rarity: 4,
    ),

    // Defensive
    BuffType.shield: BuffInfo(
      type: BuffType.shield,
      name: 'Schild',
      icon: '🛡️',
      description: 'Blockt nächsten Angriff',
      isDebuff: false,
      rarity: 2,
    ),
    BuffType.bigShield: BuffInfo(
      type: BuffType.bigShield,
      name: 'Großer Schild',
      icon: '🛡️',
      description: 'Blockt 2 Angriffe',
      isDebuff: false,
      rarity: 3,
    ),
    BuffType.reflect: BuffInfo(
      type: BuffType.reflect,
      name: 'Reflekt',
      icon: '🔄',
      description: 'Spiegelt Angriffe (2 Runden)',
      isDebuff: false,
      rarity: 4,
    ),

    // Utility
    BuffType.luckyShot: BuffInfo(
      type: BuffType.luckyShot,
      name: 'Glückswurf',
      icon: '🍀',
      description: 'Nächster Fehlwurf zählt nicht',
      isDebuff: false,
      rarity: 2,
    ),
    BuffType.magnet: BuffInfo(
      type: BuffType.magnet,
      name: 'Magnet',
      icon: '🧲',
      description: 'Sammelt 1 zufälligen Buff',
      isDebuff: false,
      rarity: 3,
    ),
    BuffType.freezer: BuffInfo(
      type: BuffType.freezer,
      name: 'Freezer',
      icon: '❄️',
      description: 'Gegner verliert 1 Wurf',
      isDebuff: false,
      rarity: 3,
    ),

    // Debuffs
    BuffType.curse: BuffInfo(
      type: BuffType.curse,
      name: 'Fluch',
      icon: '☠️',
      description: '-5 HP sofort',
      isDebuff: true,
      rarity: 2,
    ),
    BuffType.poison: BuffInfo(
      type: BuffType.poison,
      name: 'Gift',
      icon: '🧪',
      description: '-3 HP pro Runde (2 Runden)',
      isDebuff: true,
      rarity: 2,
    ),
    BuffType.confusion: BuffInfo(
      type: BuffType.confusion,
      name: 'Verwirrung',
      icon: '😵',
      description: 'Fehlwürfe machen -3 HP (3 Würfe)',
      isDebuff: true,
      rarity: 3,
    ),
    BuffType.weakness: BuffInfo(
      type: BuffType.weakness,
      name: 'Schwäche',
      icon: '💔',
      description: 'Halber Schaden (2 Runden)',
      isDebuff: true,
      rarity: 2,
    ),
    BuffType.cursed: BuffInfo(
      type: BuffType.cursed,
      name: 'Verflucht',
      icon: '👿',
      description: 'Buffs werden zu Debuffs (2 Runden)',
      isDebuff: true,
      rarity: 3,
    ),
  };

  static BuffInfo? getInfo(BuffType type) => buffData[type];
}

class BoardBuff {
  final BuffType type;
  final int segment;
  final String ring;

  BoardBuff({
    required this.type,
    required this.segment,
    required this.ring,
  });
}

class ActiveBuff {
  final BuffType type;
  int? remainingRounds;
  int? remainingUses;

  ActiveBuff({
    required this.type,
    this.remainingRounds,
    this.remainingUses,
  });

  BuffInfo? get info => BuffInfo.getInfo(type);
}

import 'package:flutter/material.dart';

class AppColors {
  static const bgDeep = Color(0xFF0B1026);
  static const bgMid = Color(0xFF151E42);
  static const bgLight = Color(0xFF1E2B5C);
  static const cardDark = Color(0xFF172146);
  static const cardBorder = Color(0xFF2E407A);

  static const neonCyan = Color(0xFF2CF5FF);
  static const neonPink = Color(0xFFFF4D9E);
  static const neonGold = Color(0xFFFFD147);
  static const neonGreen = Color(0xFF42F58D);
  static const neonPurple = Color(0xFFB36BFF);
  static const neonOrange = Color(0xFFFF8C42);

  static const textPrimary = Color(0xFFF6F8FF);
  static const textSecondary = Color(0xFFA7B7E8);
}

enum AvatarId {
  astronaut('astronaut', 'Astronaut', 0, Color(0xFF4ECBFF)),
  dino('dino', 'Dino', 0, Color(0xFF53E686)),
  robot('robot', 'Roboter', 6, Color(0xFFFFB84D)),
  rocket('rocket', 'Rakete', 10, Color(0xFFFF5E9C)),
  cat('cat', 'Cyber-Katze', 14, Color(0xFFB478FF)),
  ninja('ninja', 'Blitz-Ninja', 18, Color(0xFF2CF5FF));

  final String id;
  final String label;
  final int cost;
  final Color accent;
  const AvatarId(this.id, this.label, this.cost, this.accent);

  static AvatarId fromId(String id) =>
      AvatarId.values.firstWhere((e) => e.id == id, orElse: () => AvatarId.astronaut);
}

enum CandyThemeId {
  sweets('sweets', 'Süßigkeiten', 0, Color(0xFF3E184E), Color(0xFFFF5E9C)),
  space('space', 'Weltraum', 8, Color(0xFF0A1438), Color(0xFF3EDBFF)),
  dinos('dinos', 'Dinos', 12, Color(0xFF163526), Color(0xFF6EF27E)),
  gems('gems', 'Edelsteine', 16, Color(0xFF1E1340), Color(0xFFFFD24A));

  final String id;
  final String label;
  final int cost;
  final Color bg;
  final Color accent;
  const CandyThemeId(this.id, this.label, this.cost, this.bg, this.accent);

  static CandyThemeId fromId(String id) =>
      CandyThemeId.values.firstWhere((e) => e.id == id, orElse: () => CandyThemeId.sweets);
}

enum BreakerSkinId {
  neonCyan('neonCyan', 'Neon-Cyan', 0, Color(0xFF2CF5FF), Color(0xFFFF4D9E)),
  fireDragon('fireDragon', 'Feuer-Drache', 8, Color(0xFFFF8C2B), Color(0xFFFF2E55)),
  galaxy('galaxy', 'Galaxie', 12, Color(0xFFB36BFF), Color(0xFF38E8FF)),
  goldStar('goldStar', 'Gold-Stern', 16, Color(0xFFFFD740), Color(0xFFFF7A00));

  final String id;
  final String label;
  final int cost;
  final Color primary;
  final Color secondary;
  const BreakerSkinId(this.id, this.label, this.cost, this.primary, this.secondary);

  static BreakerSkinId fromId(String id) =>
      BreakerSkinId.values.firstWhere((e) => e.id == id, orElse: () => BreakerSkinId.neonCyan);
}

enum BreakerDifficulty {
  easy('easy', 'Leicht'),
  normal('normal', 'Normal'),
  turbo('turbo', 'Turbo');

  final String id;
  final String label;
  const BreakerDifficulty(this.id, this.label);

  static BreakerDifficulty fromId(String id) =>
      BreakerDifficulty.values.firstWhere((e) => e.id == id, orElse: () => BreakerDifficulty.easy);
}

enum BalloonDifficulty {
  easy('easy', 'Leicht'),
  medium('medium', 'Mittel'),
  hard('hard', 'Schwer');

  final String id;
  final String label;
  const BalloonDifficulty(this.id, this.label);

  static BalloonDifficulty fromId(String id) =>
      BalloonDifficulty.values.firstWhere((e) => e.id == id, orElse: () => BalloonDifficulty.easy);
}

enum MeowSkinId {
  calico('calico', 'Glückskatze', 0, Color(0xFFFFA94D), Color(0xFFFF6B9D)),
  spaceCat('spaceCat', 'Astro-Katze', 6, Color(0xFF3CE8FF), Color(0xFF7B61FF)),
  tiger('tiger', 'Tiger', 10, Color(0xFFFF8C2B), Color(0xFFFFD147)),
  ninjaCat('ninjaCat', 'Ninja-Katze', 14, Color(0xFF42F58D), Color(0xFF2CF5FF));

  final String id;
  final String label;
  final int cost;
  final Color primary;
  final Color secondary;
  const MeowSkinId(this.id, this.label, this.cost, this.primary, this.secondary);

  static MeowSkinId fromId(String id) =>
      MeowSkinId.values.firstWhere((e) => e.id == id, orElse: () => MeowSkinId.calico);
}

enum DashSkinId {
  rexi('rexi', 'Rexi', 0, Color(0xFF55C95A), Color(0xFFFF9A3C)),
  trixi('trixi', 'Trixi', 6, Color(0xFFA97BF2), Color(0xFFFF8FB8)),
  drago('drago', 'Drago', 10, Color(0xFFF0564E), Color(0xFFFFD147)),
  robo('robo', 'Robo-Dino', 14, Color(0xFF6FA9D6), Color(0xFF3CF0FF));

  final String id;
  final String label;
  final int cost;
  final Color primary;
  final Color secondary;
  const DashSkinId(this.id, this.label, this.cost, this.primary, this.secondary);

  static DashSkinId fromId(String id) =>
      DashSkinId.values.firstWhere((e) => e.id == id, orElse: () => DashSkinId.rexi);
}

enum MonsterSkinId {
  fluffy('fluffy', 'Zottel-Monster', 0, Color(0xFFFF7A59), Color(0xFFFFC93C)),
  jelly('jelly', 'Wackelpudding', 6, Color(0xFF4CCB5F), Color(0xFF9BF0A8)),
  ghost('ghost', 'Geister', 10, Color(0xFFB08CFF), Color(0xFFE6DBFF)),
  robo('robo', 'Roboter', 14, Color(0xFF3D9BFF), Color(0xFF3CF0FF));

  final String id;
  final String label;
  final int cost;
  final Color primary;
  final Color secondary;
  const MonsterSkinId(this.id, this.label, this.cost, this.primary, this.secondary);

  static MonsterSkinId fromId(String id) =>
      MonsterSkinId.values.firstWhere((e) => e.id == id, orElse: () => MonsterSkinId.fluffy);
}

enum BlockSkinId {
  neonCube('neonCube', 'Neon-Würfel', 0, Color(0xFFFF8C2B), Color(0xFFFF4D9E)),
  woodBlocks('woodBlocks', 'Holz-Klötze', 6, Color(0xFFD99A5B), Color(0xFF9C5E2B)),
  crystal('crystal', 'Kristall', 10, Color(0xFF3CE8FF), Color(0xFFB36BFF)),
  legoBricks('legoBricks', 'Bau-Steine', 14, Color(0xFFFF3B6B), Color(0xFFFFD147));

  final String id;
  final String label;
  final int cost;
  final Color primary;
  final Color secondary;
  const BlockSkinId(this.id, this.label, this.cost, this.primary, this.secondary);

  static BlockSkinId fromId(String id) =>
      BlockSkinId.values.firstWhere((e) => e.id == id, orElse: () => BlockSkinId.neonCube);
}

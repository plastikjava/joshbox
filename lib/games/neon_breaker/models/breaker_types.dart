import '../../../core/app_theme.dart';

enum BrickType {
  normal,
  armored,
  tnt,
  metal,
  mystery,
  moving,
}

enum PowerUpType {
  multiBall('Multi-Ball', 'x3'),
  widePaddle('Riesen-Schläger', '↔'),
  fireball('Feuerball', '🔥'),
  laser('Laser', '⚡'),
  shield('Schild', '🛡'),
  magnet('Magnet', '🧲'),
  slowMo('Zeitlupe', '⏱');

  final String label;
  final String symbol;
  const PowerUpType(this.label, this.symbol);
}

class BreakerBrick {
  final int id;
  double x;
  double y;
  final double w;
  final double h;
  final BrickType type;
  int hp;
  final int maxHp;
  final int colorIndex;
  bool alive;
  // Moving brick parameters
  double moveVx;
  final double minX;
  final double maxX;

  BreakerBrick({
    required this.id,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.type,
    required this.hp,
    required this.colorIndex,
    this.alive = true,
    this.moveVx = 0,
    this.minX = 0,
    this.maxX = 0,
  }) : maxHp = hp;
}

class TrailPoint {
  final double x;
  final double y;
  TrailPoint(this.x, this.y);
}

class BreakerBall {
  double x;
  double y;
  double vx;
  double vy;
  final double radius;
  bool docked; // stuck on paddle (start or magnet)
  double dockOffsetX;
  final List<TrailPoint> trail = [];

  BreakerBall({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.radius,
    this.docked = false,
    this.dockOffsetX = 0,
  });
}

class FallingPowerUp {
  final PowerUpType type;
  double x;
  double y;
  double vy;
  final double radius;

  FallingPowerUp({
    required this.type,
    required this.x,
    required this.y,
    this.vy = 190,
    this.radius = 18,
  });
}

class LaserBolt {
  double x;
  double y;
  final double vy;
  LaserBolt({required this.x, required this.y, this.vy = -760});
}

class BreakerParticle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final double size;
  final int colorArgb;

  BreakerParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.maxLife,
    required this.size,
    required this.colorArgb,
  }) : life = maxLife;
}

class BossHazard {
  double x;
  double y;
  final double vx;
  final double vy;
  final double radius;
  BossHazard({required this.x, required this.y, this.vx = 0, this.vy = 155, this.radius = 13});
}

class BreakerBoss {
  double x;
  double y;
  final double w;
  final double h;
  int hp;
  final int maxHp;
  double vx;
  double flashTimer = 0;
  double fireCooldown = 3.2;

  BreakerBoss({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.hp,
    required this.vx,
  }) : maxHp = hp;

  bool get alive => hp > 0;
}

class BreakerLevel {
  final int number;
  final String title;
  final bool isBoss;
  final int bossHp;

  /// Shots the boss fires at once.
  final int bossShots;
  final List<String> layout; // 11 cols per row
  final List<int> starThresholds;

  const BreakerLevel({
    required this.number,
    required this.title,
    this.isBoss = false,
    this.bossHp = 0,
    this.bossShots = 1,
    required this.layout,
    required this.starThresholds,
  });
}

enum BreakerEventType {
  paddleHit,
  brickHit,
  brickBreak,
  metalHit,
  explosion,
  powerUp,
  laser,
  shieldSave,
  loseBall,
  bossHit,
  bossShot,
  paddleZap,
  win,
  fail,
}

class BreakerEvent {
  final BreakerEventType type;
  final int combo;
  const BreakerEvent(this.type, {this.combo = 1});
}

class BreakerConfig {
  final double ballSpeed;
  final double paddleWidth;
  final int startLives;
  final bool startWithShield;

  const BreakerConfig({
    required this.ballSpeed,
    required this.paddleWidth,
    required this.startLives,
    required this.startWithShield,
  });

  static BreakerConfig forDifficulty(BreakerDifficulty diff) {
    switch (diff) {
      case BreakerDifficulty.easy:
        return const BreakerConfig(
          ballSpeed: 400,
          paddleWidth: 196,
          startLives: 4,
          startWithShield: true,
        );
      case BreakerDifficulty.normal:
        return const BreakerConfig(
          ballSpeed: 490,
          paddleWidth: 158,
          startLives: 3,
          startWithShield: false,
        );
      case BreakerDifficulty.turbo:
        return const BreakerConfig(
          ballSpeed: 590,
          paddleWidth: 132,
          startLives: 3,
          startWithShield: false,
        );
    }
  }
}

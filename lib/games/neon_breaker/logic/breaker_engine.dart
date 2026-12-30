import 'dart:math';
import '../../../core/app_theme.dart';
import '../models/breaker_types.dart';

/// Pure Dart Breakout engine in normalized logical coordinates [worldW x worldH].
class BreakerEngine {
  static const double worldW = 1000.0;
  static const double worldH = 600.0;
  static const double paddleY = 532.0;
  static const double paddleH = 20.0;
  static const double ballRadius = 11.0;

  final BreakerLevel level;
  final BreakerDifficulty difficulty;
  final BreakerConfig config;
  final Random _rng;

  final List<BreakerBrick> bricks = [];
  final List<BreakerBall> balls = [];
  final List<FallingPowerUp> powerUps = [];
  final List<LaserBolt> lasers = [];
  final List<BreakerParticle> particles = [];
  final List<BossHazard> hazards = [];
  final List<BreakerEvent> events = [];

  BreakerBoss? boss;

  double paddleX = worldW / 2;
  double paddleTargetX = worldW / 2;
  double basePaddleW = 160;
  int lives = 3;
  int score = 0;
  int combo = 0;
  bool won = false;
  bool failed = false;
  double shakeMag = 0;

  // Active power-up timers (seconds remaining)
  double wideTimer = 0;
  double fireballTimer = 0;
  double laserTimer = 0;
  double magnetTimer = 0;
  double slowTimer = 0;

  /// The paddle was hit by a boss and is small for this long.
  double zapTimer = 0;
  double _zapPause = 0; // no second hit right after the first one
  bool shieldActive = false;

  double _laserFireCooldown = 0;
  int _nextBrickId = 1;

  // Aim direction angle for docked launch (radians, straight up = -pi/2)
  double aimAngle = -pi / 2 + 0.25;
  double _aimDir = 1;

  BreakerEngine(this.level, this.difficulty, {Random? rng})
      : config = BreakerConfig.forDifficulty(difficulty),
        _rng = rng ?? Random() {
    reset();
  }

  static const double zapTime = 4.5;

  double get currentPaddleW => wideTimer > 0
      ? min(320.0, config.paddleWidth * 1.48)
      : config.paddleWidth * (zapTimer > 0 ? 0.6 : 1);

  double get currentBallSpeed =>
      slowTimer > 0 ? config.ballSpeed * 0.68 : config.ballSpeed;

  bool get hasDockedBall => balls.any((b) => b.docked);

  int currentStars() {
    var s = 0;
    for (final t in level.starThresholds) {
      if (score >= t) s++;
    }
    return s;
  }

  void reset() {
    bricks.clear();
    balls.clear();
    powerUps.clear();
    lasers.clear();
    particles.clear();
    hazards.clear();
    events.clear();

    paddleX = worldW / 2;
    paddleTargetX = worldW / 2;
    basePaddleW = config.paddleWidth;
    lives = config.startLives;
    score = 0;
    combo = 0;
    won = false;
    failed = false;
    shakeMag = 0;

    wideTimer = 0;
    fireballTimer = 0;
    laserTimer = 0;
    magnetTimer = 0;
    slowTimer = 0;
    zapTimer = 0;
    _zapPause = 0;
    shieldActive = config.startWithShield;
    _laserFireCooldown = 0;
    _nextBrickId = 1;

    _buildBricks();
    if (level.isBoss) {
      boss = BreakerBoss(
        x: worldW / 2,
        y: 122,
        w: 170,
        h: 82,
        hp: level.bossHp,
        vx: difficulty == BreakerDifficulty.easy ? 115 : (difficulty == BreakerDifficulty.normal ? 155 : 195),
      );
    } else {
      boss = null;
    }

    _spawnDockedBall();
  }

  void _buildBricks() {
    const cols = 11;
    const marginX = 56.0;
    const gap = 8.0;
    const topY = 58.0;
    const brickH = 30.0;
    final usableW = worldW - marginX * 2;
    final brickW = (usableW - gap * (cols - 1)) / cols;

    for (var r = 0; r < level.layout.length; r++) {
      final row = level.layout[r].padRight(cols, '.');
      for (var c = 0; c < cols; c++) {
        final ch = row[c];
        if (ch == '.') continue;
        final x = marginX + c * (brickW + gap);
        final y = topY + r * (brickH + gap);

        if (ch == 'A') {
          bricks.add(BreakerBrick(
            id: _nextBrickId++, x: x, y: y, w: brickW, h: brickH,
            type: BrickType.armored, hp: 2, colorIndex: 5,
          ));
        } else if (ch == 'B') {
          bricks.add(BreakerBrick(
            id: _nextBrickId++, x: x, y: y, w: brickW, h: brickH,
            type: BrickType.armored, hp: 3, colorIndex: 6,
          ));
        } else if (ch == 'T') {
          bricks.add(BreakerBrick(
            id: _nextBrickId++, x: x, y: y, w: brickW, h: brickH,
            type: BrickType.tnt, hp: 1, colorIndex: 7,
          ));
        } else if (ch == 'M') {
          bricks.add(BreakerBrick(
            id: _nextBrickId++, x: x, y: y, w: brickW, h: brickH,
            type: BrickType.metal, hp: 999, colorIndex: 8,
          ));
        } else if (ch == '?') {
          bricks.add(BreakerBrick(
            id: _nextBrickId++, x: x, y: y, w: brickW, h: brickH,
            type: BrickType.mystery, hp: 1, colorIndex: 9,
          ));
        } else if (ch == 'V') {
          bricks.add(BreakerBrick(
            id: _nextBrickId++, x: x, y: y, w: brickW, h: brickH,
            type: BrickType.moving, hp: 1, colorIndex: 2,
            moveVx: c.isEven ? 95 : -95,
            minX: max(marginX, x - brickW * 1.4),
            maxX: min(worldW - marginX - brickW, x + brickW * 1.4),
          ));
        } else {
          final idx = (int.tryParse(ch) ?? 1) - 1;
          bricks.add(BreakerBrick(
            id: _nextBrickId++, x: x, y: y, w: brickW, h: brickH,
            type: BrickType.normal, hp: 1, colorIndex: idx.clamp(0, 4),
          ));
        }
      }
    }
  }

  void _spawnDockedBall() {
    balls.add(BreakerBall(
      x: paddleX,
      y: paddleY - paddleH / 2 - ballRadius - 2,
      vx: 0,
      vy: 0,
      radius: ballRadius,
      docked: true,
      dockOffsetX: 0,
    ));
  }

  void setPaddleTarget(double x) {
    final halfW = currentPaddleW / 2;
    paddleTargetX = x.clamp(halfW + 14, worldW - halfW - 14);
  }

  void launchDockedBalls() {
    for (final b in balls) {
      if (b.docked) {
        b.docked = false;
        final speed = currentBallSpeed;
        b.vx = cos(aimAngle) * speed;
        b.vy = sin(aimAngle) * speed;
        if (b.vy > -speed * 0.4) b.vy = -speed * 0.4;
        events.add(const BreakerEvent(BreakerEventType.paddleHit));
      }
    }
  }

  List<BreakerEvent> update(double rawDt) {
    events.clear();
    if (won || failed) return events;

    final dt = rawDt.clamp(0.0, 0.04);

    // Smooth responsive paddle tracking
    paddleX += (paddleTargetX - paddleX) * min(1.0, dt * 28.0);
    final halfW = currentPaddleW / 2;
    paddleX = paddleX.clamp(halfW + 14, worldW - halfW - 14);

    // Aim oscillation while waiting to launch
    if (hasDockedBall) {
      aimAngle += _aimDir * dt * 1.15;
      if (aimAngle > -pi * 0.25) {
        aimAngle = -pi * 0.25;
        _aimDir = -1;
      } else if (aimAngle < -pi * 0.75) {
        aimAngle = -pi * 0.75;
        _aimDir = 1;
      }
    }

    // Timers
    if (wideTimer > 0) wideTimer = max(0, wideTimer - dt);
    if (fireballTimer > 0) fireballTimer = max(0, fireballTimer - dt);
    if (laserTimer > 0) {
      laserTimer = max(0, laserTimer - dt);
      _laserFireCooldown -= dt;
      if (_laserFireCooldown <= 0 && !hasDockedBall) {
        _laserFireCooldown = 0.42;
        lasers.add(LaserBolt(x: paddleX - halfW + 16, y: paddleY - paddleH / 2));
        lasers.add(LaserBolt(x: paddleX + halfW - 16, y: paddleY - paddleH / 2));
        events.add(const BreakerEvent(BreakerEventType.laser));
      }
    }
    if (magnetTimer > 0) magnetTimer = max(0, magnetTimer - dt);
    if (slowTimer > 0) slowTimer = max(0, slowTimer - dt);
    if (zapTimer > 0) zapTimer = max(0, zapTimer - dt);
    if (_zapPause > 0) _zapPause = max(0, _zapPause - dt);

    // Screen shake decay
    if (shakeMag > 0.1) {
      shakeMag *= pow(0.02, dt).toDouble();
    } else {
      shakeMag = 0;
    }

    // Moving bricks
    for (final br in bricks) {
      if (!br.alive || br.type != BrickType.moving) continue;
      br.x += br.moveVx * dt;
      if (br.x <= br.minX) {
        br.x = br.minX;
        br.moveVx = br.moveVx.abs();
      } else if (br.x >= br.maxX) {
        br.x = br.maxX;
        br.moveVx = -br.moveVx.abs();
      }
    }

    // Boss patrol & shots
    if (boss != null && boss!.alive) {
      final b = boss!;
      b.x += b.vx * dt;
      if (b.x - b.w / 2 < 46) {
        b.x = 46 + b.w / 2;
        b.vx = b.vx.abs();
      } else if (b.x + b.w / 2 > worldW - 46) {
        b.x = worldW - 46 - b.w / 2;
        b.vx = -b.vx.abs();
      }
      if (b.flashTimer > 0) b.flashTimer = max(0, b.flashTimer - dt);

      b.fireCooldown -= dt;
      if (b.fireCooldown <= 0 && !hasDockedBall) {
        b.fireCooldown = difficulty == BreakerDifficulty.easy ? 4.4 : (difficulty == BreakerDifficulty.normal ? 3.4 : 2.6);
        // Several shots spread out, followed by a longer break
        if (level.bossShots > 1) b.fireCooldown += 2;
        for (var i = 0; i < level.bossShots; i++) {
          final side = i - (level.bossShots - 1) / 2;
          hazards.add(BossHazard(x: b.x + side * 46, y: b.y + b.h / 2, vx: side * 95));
        }
        events.add(const BreakerEvent(BreakerEventType.bossShot));
      }
    }

    // Boss shots: better dodge them
    for (var i = hazards.length - 1; i >= 0; i--) {
      final h = hazards[i];
      h.x += h.vx * dt;
      h.y += h.vy * dt;
      if (h.y > worldH + 20 || h.x < 12 || h.x > worldW - 12) {
        hazards.removeAt(i);
        continue;
      }
      if ((h.y + h.radius >= paddleY - paddleH / 2 && h.y - h.radius <= paddleY + paddleH / 2) &&
          (h.x - paddleX).abs() <= halfW + h.radius) {
        hazards.removeAt(i);
        _hitPaddle(h.x, h.y);
        if (failed) return events;
      }
    }

    // Lasers
    for (var i = lasers.length - 1; i >= 0; i--) {
      final l = lasers[i];
      l.y += l.vy * dt;
      if (l.y < 0) {
        lasers.removeAt(i);
        continue;
      }
      var hit = false;
      for (final br in bricks) {
        if (!br.alive) continue;
        if (l.x >= br.x && l.x <= br.x + br.w && l.y >= br.y && l.y <= br.y + br.h) {
          _damageBrick(br, fromExplosion: false);
          hit = true;
          break;
        }
      }
      if (!hit && boss != null && boss!.alive) {
        final b = boss!;
        if (l.x >= b.x - b.w / 2 && l.x <= b.x + b.w / 2 && l.y >= b.y - b.h / 2 && l.y <= b.y + b.h / 2) {
          _damageBoss();
          hit = true;
        }
      }
      if (hit) lasers.removeAt(i);
    }

    // Balls with anti-tunneling sub-stepping
    for (var i = balls.length - 1; i >= 0; i--) {
      final ball = balls[i];
      if (ball.docked) {
        ball.x = (paddleX + ball.dockOffsetX).clamp(paddleX - halfW + 14, paddleX + halfW - 14);
        ball.y = paddleY - paddleH / 2 - ball.radius - 2;
        ball.trail.clear();
        continue;
      }

      // Normalize speed smoothly towards current target speed
      final sp = sqrt(ball.vx * ball.vx + ball.vy * ball.vy);
      final target = currentBallSpeed;
      if (sp > 1e-3) {
        final factor = (sp + (target - sp) * min(1.0, dt * 6.0)) / sp;
        ball.vx *= factor;
        ball.vy *= factor;
      }

      final totalDist = sqrt(ball.vx * ball.vx + ball.vy * ball.vy) * dt;
      final subSteps = max(1, (totalDist / (ball.radius * 0.45)).ceil());
      final subDt = dt / subSteps;

      var lost = false;
      for (var s = 0; s < subSteps; s++) {
        ball.x += ball.vx * subDt;
        ball.y += ball.vy * subDt;

        // Walls
        if (ball.x - ball.radius < 12) {
          ball.x = 12 + ball.radius;
          ball.vx = ball.vx.abs();
          events.add(const BreakerEvent(BreakerEventType.metalHit));
        } else if (ball.x + ball.radius > worldW - 12) {
          ball.x = worldW - 12 - ball.radius;
          ball.vx = -ball.vx.abs();
          events.add(const BreakerEvent(BreakerEventType.metalHit));
        }
        if (ball.y - ball.radius < 12) {
          ball.y = 12 + ball.radius;
          ball.vy = ball.vy.abs();
          events.add(const BreakerEvent(BreakerEventType.metalHit));
        }

        // Bottom shield / lose ball
        if (ball.y + ball.radius >= worldH - 12) {
          if (shieldActive) {
            shieldActive = false;
            ball.y = worldH - 12 - ball.radius;
            ball.vy = -ball.vy.abs();
            shakeMag = max(shakeMag, 5);
            _spawnParticles(ball.x, worldH - 14, 0xFF2CF5FF, 16);
            events.add(const BreakerEvent(BreakerEventType.shieldSave));
          } else {
            lost = true;
            break;
          }
        }

        // Paddle collision
        if (ball.vy > 0 &&
            ball.y + ball.radius >= paddleY - paddleH / 2 &&
            ball.y - ball.radius <= paddleY + paddleH / 2 &&
            ball.x + ball.radius >= paddleX - halfW &&
            ball.x - ball.radius <= paddleX + halfW) {
          combo = 0;
          final hitNorm = ((ball.x - paddleX) / halfW).clamp(-1.0, 1.0);
          final angle = -pi / 2 + hitNorm * (65 * pi / 180);
          final speed = currentBallSpeed;
          ball.vx = cos(angle) * speed;
          ball.vy = sin(angle) * speed;
          ball.y = paddleY - paddleH / 2 - ball.radius - 0.5;
          if (magnetTimer > 0) {
            ball.docked = true;
            ball.dockOffsetX = ball.x - paddleX;
          }
          events.add(const BreakerEvent(BreakerEventType.paddleHit));
        }

        // Brick collisions
        for (final br in bricks) {
          if (!br.alive) continue;
          if (_circleRectHit(ball, br.x, br.y, br.w, br.h, bounce: fireballTimer <= 0 || br.type == BrickType.metal)) {
            _damageBrick(br, fromExplosion: false);
            if (fireballTimer <= 0 || br.type == BrickType.metal) {
              break;
            }
          }
        }

        // Boss collision
        if (boss != null && boss!.alive) {
          final b = boss!;
          if (_circleRectHit(ball, b.x - b.w / 2, b.y - b.h / 2, b.w, b.h, bounce: true)) {
            _damageBoss();
          }
        }

        // Anti-horizontal-loop guard
        final curSp = sqrt(ball.vx * ball.vx + ball.vy * ball.vy);
        final minVy = curSp * 0.22;
        if (curSp > 1e-3 && ball.vy.abs() < minVy) {
          final signY = ball.vy >= 0 ? 1.0 : -1.0;
          final signX = ball.vx >= 0 ? 1.0 : -1.0;
          ball.vy = signY * minVy;
          ball.vx = signX * sqrt(max(0.0, curSp * curSp - minVy * minVy));
        }
      }

      if (lost) {
        balls.removeAt(i);
        continue;
      }

      // Record trail
      ball.trail.add(TrailPoint(ball.x, ball.y));
      if (ball.trail.length > 10) ball.trail.removeAt(0);
    }

    if (balls.isEmpty) {
      lives--;
      combo = 0;
      events.add(const BreakerEvent(BreakerEventType.loseBall));
      if (lives <= 0) {
        failed = true;
        events.add(const BreakerEvent(BreakerEventType.fail));
      } else {
        hazards.clear();
        _spawnDockedBall();
        if (difficulty == BreakerDifficulty.easy) shieldActive = true;
      }
    }

    // Power-up capsules
    for (var i = powerUps.length - 1; i >= 0; i--) {
      final pu = powerUps[i];
      pu.y += pu.vy * dt;
      if (pu.y > worldH + 30) {
        powerUps.removeAt(i);
        continue;
      }
      if ((pu.y + pu.radius >= paddleY - paddleH / 2 && pu.y - pu.radius <= paddleY + paddleH / 2) &&
          (pu.x - paddleX).abs() <= halfW + pu.radius) {
        _activatePowerUp(pu.type);
        _spawnParticles(pu.x, pu.y, 0xFFFFD147, 14);
        powerUps.removeAt(i);
        events.add(const BreakerEvent(BreakerEventType.powerUp));
      }
    }

    // Particles
    for (var i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        particles.removeAt(i);
      } else {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vy += 320 * dt;
      }
    }

    // Check win condition
    if (!won) {
      final winNow = level.isBoss
          ? (boss != null && !boss!.alive)
          : bricks.every((b) => !b.alive || b.type == BrickType.metal);
      if (winNow) {
        won = true;
        score += lives * 300;
        events.add(const BreakerEvent(BreakerEventType.win));
      }
    }

    return events;
  }

  bool _circleRectHit(
    BreakerBall ball,
    double rx,
    double ry,
    double rw,
    double rh, {
    required bool bounce,
  }) {
    final closestX = ball.x.clamp(rx, rx + rw);
    final closestY = ball.y.clamp(ry, ry + rh);
    final dx = ball.x - closestX;
    final dy = ball.y - closestY;
    final distSq = dx * dx + dy * dy;
    if (distSq > ball.radius * ball.radius) return false;

    if (bounce) {
      final overlapLeft = (ball.x + ball.radius) - rx;
      final overlapRight = (rx + rw) - (ball.x - ball.radius);
      final overlapTop = (ball.y + ball.radius) - ry;
      final overlapBottom = (ry + rh) - (ball.y - ball.radius);
      final minOverlapX = min(overlapLeft, overlapRight);
      final minOverlapY = min(overlapTop, overlapBottom);
      if (minOverlapX < minOverlapY) {
        ball.vx = overlapLeft < overlapRight ? -ball.vx.abs() : ball.vx.abs();
        ball.x += overlapLeft < overlapRight ? -minOverlapX : minOverlapX;
      } else {
        ball.vy = overlapTop < overlapBottom ? -ball.vy.abs() : ball.vy.abs();
        ball.y += overlapTop < overlapBottom ? -minOverlapY : minOverlapY;
      }
    }
    return true;
  }

  /// A shot takes the wide paddle away, then makes the paddle small. While it
  /// is small the next hit costs a heart, except on the easy difficulty.
  void _hitPaddle(double x, double y) {
    _spawnParticles(x, y, 0xFFFF9800, 18);
    if (_zapPause > 0) return;
    _zapPause = 1;
    shakeMag = max(shakeMag, 9);
    events.add(const BreakerEvent(BreakerEventType.paddleZap));
    if (wideTimer > 0) {
      wideTimer = 0;
      return;
    }
    if (zapTimer > 0 && difficulty != BreakerDifficulty.easy) {
      lives--;
      _spawnParticles(x, y, 0xFFFF4D6D, 24);
      if (lives <= 0) {
        failed = true;
        events.add(const BreakerEvent(BreakerEventType.fail));
        return;
      }
    }
    zapTimer = zapTime;
  }

  void _damageBoss() {
    final b = boss;
    if (b == null || !b.alive) return;
    b.hp--;
    b.flashTimer = 0.14;
    shakeMag = max(shakeMag, 6);
    score += 120;
    _spawnParticles(b.x + (_rng.nextDouble() - 0.5) * b.w * 0.6, b.y, 0xFFFF4D9E, 10);
    events.add(const BreakerEvent(BreakerEventType.bossHit));
    if (b.hp <= 0) {
      shakeMag = 16;
      _spawnParticles(b.x, b.y, 0xFFFFD147, 40);
      _spawnParticles(b.x, b.y, 0xFFFF4D9E, 30);
      events.add(const BreakerEvent(BreakerEventType.explosion));
      score += 800;
    }
  }

  void _damageBrick(BreakerBrick br, {required bool fromExplosion, Set<int>? visited}) {
    if (!br.alive) return;
    if (br.type == BrickType.metal) {
      if (!fromExplosion) events.add(const BreakerEvent(BreakerEventType.metalHit));
      return;
    }

    br.hp--;
    final cx = br.x + br.w / 2;
    final cy = br.y + br.h / 2;

    if (br.hp > 0) {
      score += 40;
      _spawnParticles(cx, cy, 0xFFFFFFFF, 6);
      events.add(BreakerEvent(BreakerEventType.brickHit, combo: max(1, combo)));
      return;
    }

    // Destroyed!
    br.alive = false;
    combo++;
    score += 100 + min(combo, 10) * 15;
    _spawnParticles(cx, cy, _brickColorArgb(br.colorIndex), 12);

    if (br.type == BrickType.tnt) {
      shakeMag = max(shakeMag, 12);
      _spawnParticles(cx, cy, 0xFFFF8C2B, 24);
      events.add(const BreakerEvent(BreakerEventType.explosion));
      final seen = visited ?? <int>{};
      seen.add(br.id);
      for (final other in bricks) {
        if (!other.alive || seen.contains(other.id) || other.type == BrickType.metal) continue;
        final ox = other.x + other.w / 2;
        final oy = other.y + other.h / 2;
        if ((ox - cx).abs() < br.w * 1.45 && (oy - cy).abs() < br.h * 2.2) {
          seen.add(other.id);
          _damageBrick(other, fromExplosion: true, visited: seen);
        }
      }
    } else if (br.type == BrickType.mystery) {
      _spawnPowerUp(cx, cy);
      events.add(BreakerEvent(BreakerEventType.brickBreak, combo: combo));
    } else {
      if (_rng.nextDouble() < 0.14) _spawnPowerUp(cx, cy);
      events.add(BreakerEvent(BreakerEventType.brickBreak, combo: combo));
    }
  }

  void _spawnPowerUp(double x, double y) {
    final type = PowerUpType.values[_rng.nextInt(PowerUpType.values.length)];
    powerUps.add(FallingPowerUp(type: type, x: x, y: y));
  }

  void _activatePowerUp(PowerUpType type) {
    score += 150;
    switch (type) {
      case PowerUpType.multiBall:
        final src = balls.isNotEmpty ? balls.first : null;
        if (src != null) {
          final speed = currentBallSpeed;
          for (final dAngle in [-0.38, 0.38]) {
            if (balls.length >= 9) break;
            final baseAngle = src.docked ? -pi / 2 : atan2(src.vy, src.vx);
            final a = baseAngle + dAngle;
            balls.add(BreakerBall(
              x: src.x,
              y: src.y,
              vx: cos(a) * speed,
              vy: sin(a) * speed,
              radius: ballRadius,
            ));
          }
          if (src.docked) launchDockedBalls();
        }
        break;
      case PowerUpType.widePaddle:
        wideTimer = 15.0;
        break;
      case PowerUpType.fireball:
        fireballTimer = 10.0;
        break;
      case PowerUpType.laser:
        laserTimer = 10.0;
        break;
      case PowerUpType.shield:
        shieldActive = true;
        break;
      case PowerUpType.magnet:
        magnetTimer = 12.0;
        break;
      case PowerUpType.slowMo:
        slowTimer = 10.0;
        break;
    }
  }

  void _spawnParticles(double x, double y, int colorArgb, int count) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final sp = 70 + _rng.nextDouble() * 220;
      particles.add(BreakerParticle(
        x: x,
        y: y,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 40,
        maxLife: 0.38 + _rng.nextDouble() * 0.3,
        size: 3 + _rng.nextDouble() * 4.5,
        colorArgb: colorArgb,
      ));
    }
  }

  int _brickColorArgb(int idx) {
    const colors = [
      0xFFFF4D9E,
      0xFF2CF5FF,
      0xFF42F58D,
      0xFFFFD147,
      0xFFB36BFF,
      0xFF7090C8,
      0xFF4E6294,
      0xFFFF5E2E,
      0xFF9FB0CC,
      0xFFFFD740,
    ];
    return colors[idx.clamp(0, colors.length - 1)];
  }
}

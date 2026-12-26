import 'dart:math';
import '../logic/monster_engine.dart';
import '../models/monster_types.dart';

enum ScenePhase { idle, blasting, falling }

/// Where a piece is drawn right now, in cells from the top of the board.
class PieceMotion {
  double y;
  double speed = 0;
  double landedAt = -10;
  PieceMotion(this.y);
}

class ActiveFx {
  final BlastFx fx;
  final double born;
  bool announced = false;
  ActiveFx(this.fx, this.born);
}

/// Things the screen reacts to with sounds, vibration and flying goals.
sealed class SceneEvent {
  const SceneEvent();
}

class FxStarted extends SceneEvent {
  final BlastFx fx;
  const FxStarted(this.fx);
}

class PieceLeft extends SceneEvent {
  final MonsterPiece piece;
  final int column;
  final double row;
  const PieceLeft(this.piece, this.column, this.row);
}

class Landed extends SceneEvent {
  const Landed();
}

class Shuffled extends SceneEvent {
  const Shuffled();
}

/// The board is still again: time to look whether the level is over.
class TurnOver extends SceneEvent {
  const TurnOver();
}

/// Plays the results of the engine as an animation.
class MonsterScene {
  static const double fxLife = 0.75;
  static const double removeSeconds = 0.16;
  static const double _gravity = 46;

  final MonsterEngine engine;
  final Map<int, PieceMotion> motion = {};
  final List<ActiveFx> fx = [];
  final Set<RemovedPiece> _left = {};

  ScenePhase phase = ScenePhase.idle;
  double time = 0;
  BlastResult? result;
  double resultTime = 0;

  /// Booster that each cube would turn into.
  final Map<int, PieceKind> badges = {};

  /// Pieces that wiggle to show a good move.
  Set<int> hint = {};
  double idleTime = 0;

  int? nudgedId;
  double nudgedAt = -10;
  double shake = 0;

  MonsterScene(this.engine) {
    for (var r = 0; r < engine.size; r++) {
      for (var c = 0; c < engine.size; c++) {
        final p = engine.grid[r][c];
        // The level starts with everything raining down, crates excepted.
        if (p != null) motion[p.id] = PieceMotion(p.isFixed ? r.toDouble() : r - engine.size - (engine.size - r) * 0.12 - c * 0.18);
      }
    }
    phase = ScenePhase.falling;
    _updateBadges();
  }

  double rowOf(MonsterPiece p, int r) => motion[p.id]?.y ?? r.toDouble();

  /// Starts playing [next]; the engine has already taken the pieces away.
  void play(BlastResult next) {
    result = next;
    resultTime = 0;
    phase = ScenePhase.blasting;
    hint = {};
    idleTime = 0;
    badges.clear();
    _left.clear();
    for (final f in next.fx) {
      fx.add(ActiveFx(f, time + f.delay));
    }
    final made = next.created;
    if (made != null) motion[made.id] = PieceMotion(next.createdAt!.r.toDouble());
  }

  void nudge(MonsterPiece p) {
    nudgedId = p.id;
    nudgedAt = time;
  }

  List<SceneEvent> update(double dt) {
    final events = <SceneEvent>[];
    time += dt;
    shake = max(0, shake - dt * 3);
    for (final f in fx) {
      if (f.announced || time < f.born) continue;
      f.announced = true;
      events.add(FxStarted(f.fx));
      if (f.fx.kind == BlastFxKind.bomb) shake = max(shake, 0.6);
      if (f.fx.kind == BlastFxKind.bigBomb) shake = 1;
    }
    fx.removeWhere((f) => time - f.born > fxLife);

    switch (phase) {
      case ScenePhase.idle:
        idleTime += dt;
      case ScenePhase.blasting:
        resultTime += dt;
        final now = result!;
        for (final x in now.removed) {
          if (resultTime >= x.delay && _left.add(x)) {
            events.add(PieceLeft(x.piece, x.at.c, x.at.r.toDouble()));
          }
        }
        if (resultTime >= now.duration) _startFalling(events);
      case ScenePhase.falling:
        _fall(dt, events);
    }
    return events;
  }

  void _startFalling(List<SceneEvent> events) {
    for (final x in result!.removed) {
      motion.remove(x.piece.id);
    }
    result = null;
    phase = ScenePhase.falling;
    for (final s in engine.settle()) {
      motion[s.piece.id] = PieceMotion(-s.above.toDouble());
    }
    for (final x in engine.rescued) {
      final from = motion.remove(x.piece.id)?.y ?? x.at.r.toDouble();
      events.add(PieceLeft(x.piece, x.at.c, max(0, from)));
    }
    if (engine.shuffled) events.add(const Shuffled());
  }

  void _fall(double dt, List<SceneEvent> events) {
    var moving = false, landed = false;
    for (var c = 0; c < engine.size; c++) {
      for (var r = 0; r < engine.size; r++) {
        final p = engine.grid[r][c];
        if (p == null) continue;
        final m = motion.putIfAbsent(p.id, () => PieceMotion(r.toDouble()));
        if (m.y >= r) continue;
        m.speed = min(m.speed + _gravity * dt, 24);
        m.y += m.speed * dt;
        if (m.y >= r) {
          m
            ..y = r.toDouble()
            ..speed = 0
            ..landedAt = time;
          landed = true;
        } else {
          moving = true;
        }
      }
    }
    if (landed) events.add(const Landed());
    if (moving) return;
    phase = ScenePhase.idle;
    idleTime = 0;
    _updateBadges();
    events.add(const TurnOver());
  }

  void _updateBadges() {
    badges.clear();
    final seen = <Cell>{};
    for (var r = 0; r < engine.size; r++) {
      for (var c = 0; c < engine.size; c++) {
        if (seen.contains((r: r, c: c))) continue;
        final cells = engine.group(r, c);
        seen.addAll(cells);
        final booster = MonsterEngine.boosterFor(cells.length);
        if (booster == null) continue;
        for (final x in cells) {
          badges[engine.grid[x.r][x.c]!.id] = booster;
        }
      }
    }
  }

  void showHint() {
    final at = engine.suggest();
    final p = engine.grid[at.r][at.c];
    if (p == null) return;
    hint = p.isCube ? {for (final x in engine.group(at.r, at.c)) engine.grid[x.r][x.c]!.id} : {p.id};
  }
}

import 'dart:math';
import '../models/zot_save.dart';
import '../models/zot_species.dart';
import 'zot_growth.dart';

enum ZotMove { paw, element, special }

enum BattlePhase { choose, swap, won, caught, lost }

enum StepKind { attack, tired, dizzy, enter, bubble, yawn, end }

/// One thing the screen shows. The rules are already done with it, so every
/// step carries the health that has to be seen afterwards.
class BattleStep {
  final StepKind kind;
  final bool mine; // who acts, or who is meant
  final ZotMove move;
  final double effect; // 1.6 strong, 0.7 weak
  final bool big; // the blow after a yawn
  final bool caught;
  final double mineHealth, wildHealth;
  const BattleStep(this.kind, this.mineHealth, this.wildHealth, {this.mine = true, this.move = ZotMove.paw, this.effect = 1, this.big = false, this.caught = false});
}

double effectOf(ZotElement attacker, ZotElement target) =>
    attacker.beats == target ? 1.6 : (target.beats == attacker ? 0.7 : 1);

/// The rules of a fight, without any screen.
class ZotBattle {
  static const int maxEnergy = 3;

  final List<ZotMon> team;
  final ZotKind wild;
  final int wildLevel;
  final bool boss;
  final Random rng;

  late final int wildMax;
  late double wildHp;
  late final double wildAttack;
  int _wildEnergy = 1, _round = 0, fails = 0;

  /// The first blow that would end the fight only makes a wild figure dizzy.
  /// So there is always a good moment for the bubble.
  bool dizzy = false;

  /// Brummstumpf yawns and hits hard after that.
  bool yawning = false;

  int active;
  final Map<ZotMon, int> _energy = {};
  final Map<ZotMon, double> _charge = {};
  BattlePhase phase = BattlePhase.choose;

  ZotBattle({required this.team, required this.wild, required this.wildLevel, this.boss = false, Random? rng})
      : rng = rng ?? Random(),
        active = max(0, team.indexWhere((m) => !m.tired)) {
    wildMax = (ZotGrowth.hp(wild, wildLevel) * (boss ? 2.8 : 0.95)).round();
    wildHp = wildMax.toDouble();
    wildAttack = ZotGrowth.attack(wild, wildLevel) * (boss ? 0.88 : 1.0);
  }

  ZotMon get mine => team[active];
  int get energy => _energy[mine] ?? 2;
  double get charge => _charge[mine] ?? 0;
  double get wildHealth => wildHp / wildMax;
  bool get finished => phase != BattlePhase.choose && phase != BattlePhase.swap;
  double get effect => effectOf(mine.kind.element, wild.element);

  /// How likely the next bubble works, also shown as the ring.
  double get catchChance {
    if (boss) return 0;
    if (dizzy) return fails > 0 ? 1 : 0.88;
    if (wildHealth <= 0.35 && fails >= 3) return 1;
    return (0.08 + (1 - wildHealth) * 0.72 + fails * 0.08).clamp(0.0, 0.92);
  }

  bool can(ZotMove m) =>
      phase == BattlePhase.choose &&
      switch (m) {
        ZotMove.paw => true,
        ZotMove.element => energy > 0,
        ZotMove.special => mine.kind.grown && charge >= 1,
      };

  bool canSwap(int i) => !finished && i >= 0 && i < team.length && i != active && !team[i].tired;

  BattleStep _step(StepKind kind, {bool mine = true, ZotMove move = ZotMove.paw, double effect = 1, bool big = false, bool caught = false}) =>
      BattleStep(kind, this.mine.health, wildHealth, mine: mine, move: move, effect: effect, big: big, caught: caught);

  double _luck() => 0.9 + rng.nextDouble() * 0.2;

  List<BattleStep> attack(ZotMove move) {
    if (!can(move)) return const [];
    final k = move == ZotMove.paw ? 1.0 : (move == ZotMove.special ? max(1.0, effect) : effect);
    final power = switch (move) { ZotMove.paw => 1.0, ZotMove.element => 1.5, ZotMove.special => 2.4 };
    if (move == ZotMove.paw) _energy[mine] = min(maxEnergy, energy + 1);
    if (move == ZotMove.element) _energy[mine] = energy - 1;
    _charge[mine] = move == ZotMove.special ? 0 : min(1, charge + 0.25);
    final wasDizzy = dizzy;
    wildHp -= mine.attack * power * k * _luck();
    if (wildHp <= 0) {
      if (boss || wasDizzy) {
        wildHp = 0;
        phase = BattlePhase.won;
        return [_step(StepKind.attack, move: move, effect: k), _step(StepKind.end)];
      }
      wildHp = max(1, wildMax * 0.06);
      dizzy = true;
      return [_step(StepKind.attack, move: move, effect: k), _step(StepKind.dizzy, mine: false)];
    }
    return [_step(StepKind.attack, move: move, effect: k), ..._answer()];
  }

  List<BattleStep> throwBubble() {
    if (phase != BattlePhase.choose || boss) return const [];
    if (rng.nextDouble() < catchChance) {
      phase = BattlePhase.caught;
      return [_step(StepKind.bubble, caught: true), _step(StepKind.end)];
    }
    fails++;
    return [_step(StepKind.bubble), if (!dizzy) ..._answer()];
  }

  /// Costs the turn, except when the last one fell asleep.
  List<BattleStep> swap(int i) {
    if (!canSwap(i)) return const [];
    final free = phase == BattlePhase.swap;
    active = i;
    phase = BattlePhase.choose;
    return [_step(StepKind.enter), if (!free && !dizzy) ..._answer()];
  }

  List<BattleStep> _answer() {
    _round++;
    if (boss && !yawning && _round % 3 == 2) {
      yawning = true;
      return [_step(StepKind.yawn, mine: false)];
    }
    final big = yawning;
    yawning = false;
    final elemental = big || (_wildEnergy > 0 && rng.nextDouble() < 0.4);
    if (!big) _wildEnergy = elemental ? _wildEnergy - 1 : min(maxEnergy, _wildEnergy + 1);
    final k = elemental ? effectOf(wild.element, mine.kind.element) : 1.0;
    mine.health = max(0, mine.health - wildAttack * (big ? 2.1 : (elemental ? 1.35 : 1)) * k * _luck() / mine.maxHp);
    if (mine.health < 0.005) mine.health = 0;
    final hit = _step(StepKind.attack, mine: false, move: elemental ? ZotMove.element : ZotMove.paw, effect: k, big: big);
    if (!mine.tired) return [hit];
    phase = team.any((m) => !m.tired) ? BattlePhase.swap : BattlePhase.lost;
    return [hit, _step(StepKind.tired), if (phase == BattlePhase.lost) _step(StepKind.end)];
  }
}

/// What a fight brings home.
class BattleReward {
  final int berries;
  final CatchGift? gift;
  final Map<ZotMon, int> levels; // only those that gained some
  const BattleReward(this.berries, this.gift, this.levels);
}

/// Writes the result into the save. Everybody at home learns half, and even a
/// lost fight teaches something.
BattleReward settle(ZotSave save, ZotBattle b) {
  final base = ZotGrowth.xpForWin(b.wildLevel) * (b.boss ? 3 : 1);
  final points = switch (b.phase) { BattlePhase.lost => base * 0.4, BattlePhase.won || BattlePhase.caught => base.toDouble(), _ => 0.0 };
  final levels = <ZotMon, int>{};
  for (final m in save.mons.values) {
    final up = m.learn((points * (identical(m, b.mine) ? 1 : 0.5)).round());
    if (up > 0) levels[m] = up;
  }
  var berries = 0;
  CatchGift? gift;
  switch (b.phase) {
    case BattlePhase.won:
      berries = b.boss ? 12 : 2 + b.wildLevel ~/ 3;
      if (b.boss) save.stumpWins++;
    case BattlePhase.caught:
      gift = save.welcome(b.wild, b.wildLevel);
      berries = 1;
    case BattlePhase.lost:
      save.heal(); // they wake up at the campfire
    default:
  }
  save.berries += berries;
  return BattleReward(berries, gift, levels);
}

/// Feeding: one berry, returns the gained levels or null if nothing was eaten.
int? feed(ZotSave save, ZotMon m) {
  if (save.berries <= 0 || m.level >= ZotGrowth.maxLevel) return null;
  save.berries--;
  return m.learn(ZotGrowth.berryXp);
}

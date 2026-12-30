import 'dart:math';
import '../models/zot_save.dart';
import '../models/zot_species.dart';
import 'zot_growth.dart';

enum ZotMove { paw, element, trick, special }

enum BattlePhase { choose, swap, won, caught, lost }

enum StepKind { attack, trick, apple, burn, nap, shell, tired, dizzy, enter, bubble, yawn, end }

/// How well something fits right now. Shown as a thumb on every button.
enum ZotRating { bad, okay, good, great }

/// Everything that sticks to the two for a while.
class BattleStatus {
  final int mineShield, wildShield, mineBurn, wildBurn, nap, heat;
  final bool mineBoost, wildBoost, shell;
  final ZotElement? element; // of the wild one, if it is not its own
  const BattleStatus({this.element, this.mineShield = 0, this.wildShield = 0, this.mineBurn = 0, this.wildBurn = 0, this.nap = 0, this.heat = 0, this.mineBoost = false, this.wildBoost = false, this.shell = false});
}

/// One thing the screen shows. The rules are already done with it, so every
/// step carries what has to be seen afterwards.
class BattleStep {
  final StepKind kind;
  final bool mine; // who acts, or who is meant
  final ZotMove move;
  final ZotTrick? trick;
  final double effect; // 1.6 strong, 0.7 weak, 0 = only broke the shell
  final bool big; // the blow after a warning
  final bool caught;
  final double mineHealth, wildHealth;
  final BattleStatus status;
  const BattleStep(this.kind, this.mineHealth, this.wildHealth, this.status, {this.mine = true, this.move = ZotMove.paw, this.trick, this.effect = 1, this.big = false, this.caught = false});
}

double effectOf(ZotElement attacker, ZotElement target) =>
    attacker.strong.contains(target) ? 1.6 : (target.strong.contains(attacker) ? 0.7 : 1);

/// What one figure of the team carries through the fight.
class _Side {
  int energy, shield, burn = 0;
  double charge = 0;
  bool boost = false, woken = false;
  _Side(this.energy, this.shield);
}

/// The rules of a fight, without any screen.
class ZotBattle {
  static const int maxEnergy = 3, burnRounds = 3, napRounds = 2, shieldHits = 2, maxHeat = 3;
  static const double _shieldLets = 0.3, _boostBy = 2.3, _burnBy = 0.8, _healBy = 0.38;

  final List<ZotMon> team;
  final ZotKind wild;
  final int wildLevel;
  final ZotBoss? boss;
  final Random rng;

  /// Lost fights against this boss: he gets a little tired of it each time.
  final int mercy;

  /// Treasures of the player that help here.
  final Set<ZotTreasure> gear;

  late final int wildMax;
  late double wildHp;
  late final double wildAttack;
  final _Side _foe = _Side(1, 0);
  int _round = 0, fails = 0;
  int nap = 0, _napRest = 0;

  /// The first blow that would end the fight only makes a wild figure dizzy.
  /// So there is always a good moment for the bubble.
  bool dizzy = false;

  /// Brummstumpf yawns and hits hard after that.
  bool yawning = false;

  /// Brüllarm holds a shell in front of him: the next hit only breaks it. The
  /// owl is high up in the clouds, and the dinosaur hides behind rocks.
  bool shell = false;

  /// Grollberg gets hotter every round and erupts at [maxHeat]. The dragon does
  /// the same and has another element after that.
  int heat = 0;
  bool get _heats => boss == ZotBoss.volcano || boss == ZotBoss.dragon;

  late ZotElement wildElement = wild.element;

  int apples;
  int strongHits = 0, tricks = 0, applesEaten = 0;
  int active;
  final Map<ZotMon, _Side> _sides = {};
  BattlePhase phase = BattlePhase.choose;

  ZotBattle({required this.team, required this.wild, required this.wildLevel, this.boss, this.apples = 0, this.mercy = 0, this.gear = const {}, Random? rng})
      : rng = rng ?? Random(),
        active = max(0, team.indexWhere((m) => !m.tired)) {
    wildMax = (ZotGrowth.hp(wild, wildLevel) * (boss?.hp ?? 0.95)).round();
    wildHp = wildMax.toDouble();
    wildAttack = ZotGrowth.attack(wild, wildLevel) * (boss?.power ?? 1 + wildLevel * 0.08) * (1 - 0.08 * mercy.clamp(0, 4));
  }

  _Side get _me => _sides[mine] ??= _Side(mine.charm == ZotCharm.spark || gear.contains(ZotTreasure.battery) ? maxEnergy : 2, mine.charm == ZotCharm.shell ? 1 : 0);
  ZotMon get mine => team[active];
  int get energy => _me.energy;
  double get charge => _me.charge;
  double get wildHealth => wildHp / wildMax;
  bool get finished => phase != BattlePhase.choose && phase != BattlePhase.swap;
  double get effect => effectOf(mine.kind.element, wildElement);

  /// A very hard blow comes next.
  bool get warning => yawning || heat >= maxHeat;
  bool get _danger => warning || (boss != null && _foe.boost);

  BattleStatus get status => BattleStatus(
        mineShield: _me.shield, wildShield: _foe.shield, mineBurn: _me.burn, wildBurn: _foe.burn,
        element: wildElement, nap: nap, heat: heat, mineBoost: _me.boost, wildBoost: _foe.boost, shell: shell,
      );

  /// How likely the next bubble works, also shown as the ring.
  double get catchChance {
    if (boss != null) return 0;
    if (dizzy) return fails > 0 ? 1 : 0.88;
    if (wildHealth <= 0.35 && fails >= 3) return 1;
    return (0.08 + (1 - wildHealth) * 0.72 + fails * 0.08 + (nap > 0 ? 0.15 : 0) + (gear.contains(ZotTreasure.wand) ? 0.15 : 0) + (mine.charm == ZotCharm.magnet ? 0.15 : 0)).clamp(0.0, 0.95);
  }

  bool can(ZotMove m) =>
      phase == BattlePhase.choose &&
      switch (m) {
        ZotMove.paw => true,
        ZotMove.element => energy > 0,
        ZotMove.trick => mine.knowsTrick && (energy > 0 || mine.charm == ZotCharm.book),
        ZotMove.special => mine.kind.grown && charge >= 1,
      };

  bool canSwap(int i) => !finished && i >= 0 && i < team.length && i != active && !team[i].tired;
  bool get canEat => phase == BattlePhase.choose && apples > 0 && mine.health < 1;

  // --- How good is it now? ---------------------------------------------------

  ZotRating rate(ZotMove m) => switch (m) {
        ZotMove.paw => shell ? ZotRating.great : ZotRating.okay,
        ZotMove.element => shell ? ZotRating.bad : _byEffect(effect),
        ZotMove.special => shell ? ZotRating.bad : (effect > 1 ? ZotRating.great : ZotRating.good),
        ZotMove.trick => _rateTrick(),
      };

  static ZotRating _byEffect(double e) => e > 1 ? ZotRating.great : (e < 1 ? ZotRating.bad : ZotRating.okay);
  static ZotRating _byHealth(double h) => h > 0.8 ? ZotRating.bad : (h > 0.55 ? ZotRating.okay : (h > 0.3 ? ZotRating.good : ZotRating.great));

  ZotRating _rateTrick() => switch (mine.kind.trick) {
        ZotTrick.burn => _foe.burn > 0 || dizzy ? ZotRating.bad : _byEffect(effect),
        ZotTrick.nap => nap > 0 || _napRest > 0 || dizzy ? ZotRating.bad : (_danger ? ZotRating.great : ZotRating.good),
        ZotTrick.heal => _byHealth(mine.health),
        ZotTrick.shield => _me.shield > 0 || dizzy || nap > 0 ? ZotRating.bad : (_danger ? ZotRating.great : (wildHealth < 0.25 ? ZotRating.okay : ZotRating.good)),
        ZotTrick.boost => _me.boost || dizzy || _danger ? ZotRating.bad : (wildHealth < 0.25 ? ZotRating.okay : ZotRating.good),
      };

  ZotRating get rateApple => _byHealth(mine.health);
  ZotRating get rateBubble => catchChance > 0.8 ? ZotRating.great : (catchChance > 0.55 ? ZotRating.good : (catchChance > 0.3 ? ZotRating.okay : ZotRating.bad));

  /// Someone else from the team against this one.
  ZotRating rateSwap(int i) {
    if (team[i].tired) return ZotRating.bad;
    final r = _byEffect(effectOf(team[i].kind.element, wildElement));
    return r != ZotRating.bad && team[i].health < 0.3 ? ZotRating.okay : r;
  }

  // --- The turns -------------------------------------------------------------

  BattleStep _step(StepKind kind, {bool mine = true, ZotMove move = ZotMove.paw, ZotTrick? trick, double effect = 1, bool big = false, bool caught = false}) =>
      BattleStep(kind, this.mine.health, wildHealth, status, mine: mine, move: move, trick: trick, effect: effect, big: big, caught: caught);

  double get _power => mine.attack * (gear.contains(ZotTreasure.crown) ? 1.08 : 1);
  double get _loading => gear.contains(ZotTreasure.fang) ? 0.34 : 0.25;
  double _luck() => 0.9 + rng.nextDouble() * 0.2;

  /// Takes health from the wild one. Returns the steps if this decided something.
  List<BattleStep>? _hurtWild(double damage, BattleStep Function() show) {
    final wasDizzy = dizzy;
    wildHp -= damage;
    if (wildHp > 0) return null;
    if (boss != null || wasDizzy) {
      wildHp = 0;
      phase = BattlePhase.won;
      return [show(), _step(StepKind.end)];
    }
    wildHp = max(1, wildMax * 0.06);
    dizzy = true;
    return [show(), _step(StepKind.dizzy, mine: false)];
  }

  List<BattleStep> attack(ZotMove move) {
    if (!can(move)) return const [];
    if (move == ZotMove.trick) return _trick();
    final k = move == ZotMove.paw ? 1.0 : (move == ZotMove.special ? max(1.0, effect) : effect);
    var damage = _power * switch (move) { ZotMove.paw => 1.0, ZotMove.element => mine.charm == ZotCharm.prism ? 1.85 : 1.5, _ => 2.4 } * k * _luck();
    if (k > 1 && gear.contains(ZotTreasure.rainbow)) damage *= 1.15;
    if (move == ZotMove.paw) _me.energy = min(maxEnergy, energy + 1);
    if (move == ZotMove.element) _me.energy--;
    _me.charge = move == ZotMove.special ? 0 : min(1, charge + _loading);
    if (shell) {
      shell = false;
      return [_step(StepKind.attack, move: move, effect: 0), ..._answer()];
    }
    if (k > 1) {
      strongHits++;
      heat = max(0, heat - 2);
    }
    if (_me.boost) damage *= _boostBy;
    _me.boost = false;
    if (_foe.shield > 0) {
      _foe.shield--;
      damage *= _shieldLets;
    }
    BattleStep show() => _step(StepKind.attack, move: move, effect: k);
    return _hurtWild(damage, show) ?? [show(), ..._answer()];
  }

  List<BattleStep> _trick() {
    if (mine.charm != ZotCharm.book) _me.energy--;
    _me.charge = min(1, charge + _loading);
    tricks++;
    final t = mine.kind.trick;
    switch (t) {
      case ZotTrick.burn:
        _foe.burn = burnRounds;
      case ZotTrick.nap:
        // Nobody falls asleep again right away
        if (_napRest == 0) {
          nap = napRounds;
          _napRest = napRounds + 3;
        }
      case ZotTrick.heal:
        mine.health = min(1, mine.health + _healBy);
        _me.burn = 0;
      case ZotTrick.shield:
        _me.shield = shieldHits;
      case ZotTrick.boost:
        _me.boost = true;
    }
    final e = t == ZotTrick.nap && nap == 0 ? 0.0 : 1.0;
    return [_step(StepKind.trick, trick: t, effect: e), if (!dizzy) ..._answer()];
  }

  List<BattleStep> eatApple() {
    if (!canEat) return const [];
    apples--;
    applesEaten++;
    mine.health = min(1, mine.health + (gear.contains(ZotTreasure.honey) ? 1 : ZotGrowth.apple));
    _me.burn = 0;
    return [_step(StepKind.apple), if (!dizzy) ..._answer()];
  }

  List<BattleStep> throwBubble() {
    if (phase != BattlePhase.choose || boss != null) return const [];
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
    final free = phase == BattlePhase.swap || team[i].charm == ZotCharm.feather;
    active = i;
    phase = BattlePhase.choose;
    return [_step(StepKind.enter), if (!free && !dizzy) ..._answer()];
  }

  List<BattleStep> _answer() {
    _round++;
    final steps = <BattleStep>[];
    _napRest = max(0, _napRest - 1);
    if (_foe.burn > 0) {
      _foe.burn--;
      final done = _hurtWild(_power * _burnBy * effectOf(ZotElement.fire, wildElement), () => _step(StepKind.burn, mine: false));
      if (done != null) return done;
      steps.add(_step(StepKind.burn, mine: false));
    }
    if (_me.burn > 0) {
      // Hurts, but nobody falls asleep from it
      _me.burn--;
      mine.health = max(min(mine.health, 0.02), mine.health - 0.06);
      steps.add(_step(StepKind.burn));
    }
    if (mine.charm == ZotCharm.drop) mine.health = min(1, mine.health + 0.05);
    if (nap > 0) {
      nap--;
      yawning = false;
      return steps..add(_step(StepKind.nap, mine: false));
    }
    if (boss == ZotBoss.stump && !yawning && _round % 3 == 2) {
      yawning = true;
      return steps..add(_step(StepKind.yawn, mine: false));
    }
    if (boss == ZotBoss.rex && !_foe.boost && _round % 4 == 3) {
      _foe.boost = true;
      return steps..add(_step(StepKind.trick, mine: false, trick: ZotTrick.boost));
    }
    if ((boss == ZotBoss.kraken || boss == ZotBoss.owl || boss == ZotBoss.rex) && !shell && _round % (boss == ZotBoss.rex ? 5 : 4) == 2) {
      shell = true;
      return steps..add(_step(StepKind.shell, mine: false));
    }
    final big = warning;
    yawning = false;
    if (_heats) heat = big ? 0 : heat + 1;
    if (boss == null && wildLevel >= 9 && _foe.energy > 0 && wild.trick != ZotTrick.nap && rng.nextDouble() < 0.16) {
      final t = wild.trick;
      if (!(t == ZotTrick.heal && wildHealth > 0.7)) {
        _foe.energy--;
        switch (t) {
          case ZotTrick.burn:
            _me.burn = burnRounds;
          case ZotTrick.heal:
            wildHp = min(wildMax.toDouble(), wildHp + wildMax * 0.25);
          case ZotTrick.shield:
            _foe.shield = 1;
          default:
            _foe.boost = true;
        }
        return steps..add(_step(StepKind.trick, mine: false, trick: t));
      }
    }
    final elemental = big || (_foe.energy > 0 && rng.nextDouble() < 0.4);
    if (!big) _foe.energy = elemental ? _foe.energy - 1 : min(maxEnergy, _foe.energy + 1);
    final k = elemental ? effectOf(wildElement, mine.kind.element) : 1.0;
    var damage = wildAttack * (big ? 2.1 : (elemental ? 1.35 : 1)) * (_foe.boost ? 1.7 : 1) * k * _luck();
    if (gear.contains(ZotTreasure.umbrella)) damage *= 0.88;
    _foe.boost = false;
    if (_me.shield > 0) {
      _me.shield--;
      damage *= _shieldLets;
    }
    mine.health = max(0, mine.health - damage / mine.maxHp);
    if (mine.health < 0.005) mine.health = 0;
    steps.add(_step(StepKind.attack, mine: false, move: elemental ? ZotMove.element : ZotMove.paw, effect: k, big: big));
    // The dragon shines in another color after every big blow
    if (big && boss == ZotBoss.dragon) wildElement = ZotElement.values[(wildElement.index + 1 + rng.nextInt(ZotElement.values.length - 1)) % ZotElement.values.length];
    if (mine.tired && mine.charm == ZotCharm.bell && !_me.woken) {
      _me.woken = true;
      mine.health = 0.4;
      return steps..add(_step(StepKind.apple));
    }
    if (!mine.tired) return steps;
    _me
      ..burn = 0
      ..boost = false;
    phase = team.any((m) => !m.tired) ? BattlePhase.swap : BattlePhase.lost;
    return steps..addAll([_step(StepKind.tired), if (phase == BattlePhase.lost) _step(StepKind.end)]);
  }
}

/// What a fight brings home.
class BattleReward {
  final int berries;
  final CatchGift? gift;
  final Map<ZotMon, int> levels; // only those that gained some
  final List<ZotMon> learned; // these know their trick now
  const BattleReward(this.berries, this.gift, this.levels, this.learned);
}

/// Writes the result into the save. Everybody at home learns half, and even a
/// lost fight teaches something.
BattleReward settle(ZotSave save, ZotBattle b) {
  final base = ZotGrowth.xpForWin(b.wildLevel) * (b.boss != null ? 3 : 1);
  final points = switch (b.phase) { BattlePhase.lost => base * 0.4, BattlePhase.won || BattlePhase.caught => base.toDouble(), _ => 0.0 };
  final levels = <ZotMon, int>{}, learned = <ZotMon>[];
  for (final m in save.mons.values) {
    final knew = m.knowsTrick;
    final up = m.learn((points * (identical(m, b.mine) ? 1 : 0.5) * ZotGrowth.catchUp(m.level, b.wildLevel) * (m.charm == ZotCharm.medal ? 2 : 1) * (save.has(ZotTreasure.drum) ? 1.2 : 1)).round());
    if (up > 0) levels[m] = up;
    if (!knew && m.knowsTrick) learned.add(m);
  }
  save
    ..apples = b.apples
    ..add('strong', b.strongHits)
    ..add('trick', b.tricks)
    ..add('apple', b.applesEaten);
  var berries = 0;
  CatchGift? gift;
  switch (b.phase) {
    case BattlePhase.won:
      berries = b.boss != null ? 12 : 2 + b.wildLevel ~/ 3;
      save.add('won');
      if (b.boss case final boss?) {
        save.bossWins[boss] = save.winsOver(boss) + 1;
        save.counts.remove('lost:${boss.name}');
      }
    case BattlePhase.caught:
      gift = save.welcome(b.wild, b.wildLevel);
      berries = 1;
      save.add('caught');
    case BattlePhase.lost:
      save.heal(); // they wake up at the campfire
      if (b.boss case final boss?) save.add('lost:${boss.name}');
    default:
  }
  final good = b.phase == BattlePhase.won || b.phase == BattlePhase.caught;
  if (good && save.has(ZotTreasure.coin)) berries += 3;
  if (good && save.has(ZotTreasure.stone)) {
    for (final m in save.teamMons) {
      m.health = min(1, m.health + 0.25);
    }
  }
  if (b.mine.charm == ZotCharm.clover) berries *= 2;
  save.berries += berries;
  return BattleReward(berries, gift, levels, learned);
}

/// Feeding: one berry, returns the gained levels or null if nothing was eaten.
int? feed(ZotSave save, ZotMon m) {
  if (save.berries <= 0 || m.level >= ZotGrowth.maxLevel) return null;
  save
    ..berries -= 1
    ..add('fed');
  return m.learn((ZotGrowth.berryXp(m.level) * (save.has(ZotTreasure.spoon) ? 1.3 : 1)).round());
}

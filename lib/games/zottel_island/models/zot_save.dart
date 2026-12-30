import '../logic/zot_growth.dart';
import 'zot_species.dart';

/// A figure that lives with the player. There is one of every species.
class ZotMon {
  ZotKind kind;
  int level, xp, stars;

  /// Share of its health from 0 to 1. Everybody is fit after an app start.
  double health = 1;
  ZotMon(this.kind, {this.level = 1, this.xp = 0, this.stars = 0});

  int get maxHp => ZotGrowth.hp(kind, level, stars);
  double get attack => ZotGrowth.attack(kind, level, stars);
  bool get tired => health <= 0;
  bool get canGrow => !kind.grown && level >= ZotGrowth.evolveLevel;
  double get progress => level >= ZotGrowth.maxLevel ? 1 : xp / ZotGrowth.xpFor(level);

  /// Returns how many levels were gained.
  int learn(int points) {
    final before = level;
    if (level < ZotGrowth.maxLevel) xp += points;
    while (level < ZotGrowth.maxLevel && xp >= ZotGrowth.xpFor(level)) {
      xp -= ZotGrowth.xpFor(level);
      level++;
    }
    if (level >= ZotGrowth.maxLevel) xp = 0;
    return level - before;
  }

  bool grow() {
    if (!canGrow) return false;
    kind = kind.big;
    health = 1;
    return true;
  }
}

/// Everything about Zottel Insel that is kept. Unknown entries, for example
/// from a newer version, are carried along unchanged.
class ZotSave {
  final Map<ZotKind, ZotMon> mons = {}; // by the small kind
  final List<ZotKind> team = []; // small kinds, up to three, the first one leads
  int berries = 0;
  int stumpWins = 0; // victories over Brummstumpf, up to 3 count as stars
  final Set<String> hints = {}; // hints that worked and need no hand any more
  Map<String, dynamic> _unknownMons = {};

  static const int teamSize = 3;

  bool get started => mons.isNotEmpty;
  ZotMon? get lead => team.isEmpty ? null : mons[team.first];
  List<ZotMon> get teamMons => [for (final k in team) mons[k]!];
  bool get anyTired => mons.values.any((m) => m.health < 1);
  bool get anyCanGrow => mons.values.any((m) => m.canGrow);
  int get stars => mons.length + mons.values.where((m) => m.kind.grown).length + stumpWins.clamp(0, 3);
  static int get maxStars => ZotKind.values.length + 3;

  void heal() {
    for (final m in mons.values) {
      m.health = 1;
    }
  }

  /// A new friend, or a star for the one that is already here.
  /// Full stars give berries instead.
  CatchGift welcome(ZotKind kind, int level) {
    final old = mons[kind.small];
    if (old == null) {
      mons[kind.small] = ZotMon(kind, level: level);
      if (team.length < teamSize) team.add(kind.small);
      return CatchGift.friend;
    }
    if (old.stars < ZotGrowth.maxStars) {
      old.stars++;
      return CatchGift.star;
    }
    berries += 5;
    return CatchGift.berries;
  }

  /// Puts a figure on a place in the team; two members swap places.
  void setTeam(int place, ZotKind kind) {
    final small = kind.small;
    if (!mons.containsKey(small)) return;
    final from = team.indexOf(small);
    if (place >= team.length) {
      if (from < 0) team.add(small);
    } else if (from >= 0) {
      team[from] = team[place];
      team[place] = small;
    } else {
      team[place] = small;
    }
  }

  void clear() {
    mons.clear();
    team.clear();
    hints.clear();
    _unknownMons = {};
    berries = stumpWins = 0;
  }

  Map<String, dynamic> toJson() => {
        'mons': {
          ..._unknownMons,
          for (final MapEntry(:key, value: m) in mons.entries) key.id: {'kind': m.kind.id, 'level': m.level, 'xp': m.xp, 'stars': m.stars},
        },
        'team': [for (final k in team) k.id],
        'berries': berries,
        'stump': stumpWins,
        'hints': hints.toList(),
      };

  /// Damaged entries are skipped one by one.
  void load(Object? json) {
    clear();
    if (json is! Map<String, dynamic>) return;
    int number(Object? v, int from, int to) => v is num && v.isFinite ? v.toInt().clamp(from, to) : from;
    final list = json['mons'];
    if (list is Map<String, dynamic>) {
      for (final MapEntry(:key, :value) in list.entries) {
        final small = ZotKind.fromId(key);
        if (small == null || small.grown || value is! Map<String, dynamic>) {
          if (small == null) _unknownMons[key] = value;
          continue;
        }
        final kind = ZotKind.fromId(value['kind']);
        mons[small] = ZotMon(
          kind?.small == small ? kind! : small,
          level: number(value['level'], 1, ZotGrowth.maxLevel),
          xp: number(value['xp'], 0, 100000),
          stars: number(value['stars'], 0, ZotGrowth.maxStars),
        )..learn(0);
      }
    }
    if (json['team'] case final List<dynamic> ids) {
      for (final id in ids) {
        final k = ZotKind.fromId(id);
        if (k != null && mons.containsKey(k) && !team.contains(k) && team.length < teamSize) team.add(k);
      }
    }
    if (team.isEmpty) team.addAll(mons.keys.take(teamSize));
    berries = number(json['berries'], 0, 9999);
    stumpWins = number(json['stump'], 0, 999);
    if (json['hints'] case final List<dynamic> h) hints.addAll(h.whereType<String>());
  }
}

enum CatchGift { friend, star, berries }

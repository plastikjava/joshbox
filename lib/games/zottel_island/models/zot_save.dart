import '../logic/zot_growth.dart';
import 'zot_book.dart';
import 'zot_species.dart';

/// A figure that lives with the player. There is one of every species.
class ZotMon {
  ZotKind kind;
  int level, xp, stars;
  ZotCharm? charm;

  /// Share of its health from 0 to 1. Everybody is fit after an app start.
  double health = 1;
  ZotMon(this.kind, {this.level = 1, this.xp = 0, this.stars = 0});

  int get maxHp => (ZotGrowth.hp(kind, level, stars) * (charm == ZotCharm.heart ? 1.2 : 1)).round();
  double get attack => ZotGrowth.attack(kind, level, stars) * (charm == ZotCharm.claw ? 1.15 : 1);
  bool get knowsTrick => level >= ZotTrick.level;
  bool get tired => health <= 0;
  bool get canGrow => !kind.top && level >= ZotGrowth.evolveLevels[kind.stage];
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
    kind = kind.next;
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
  int apples = 0;
  final Map<ZotBoss, int> bossWins = {}; // up to 3 count as stars
  int area = 0; // where the hero is

  /// Everything met so far, for the book: 'zot:', 'trick:', 'thing:', 'charm:', 'boss:', 'area:'.
  final Set<String> known = {};
  final Set<String> fresh = {}; // of these not looked at yet
  final Set<ZotCharm> charms = {};
  final Set<ZotTreasure> treasures = {};
  final Set<String> found = {}; // ids of the secrets that are done
  final Map<String, int> counts = {}; // for the tasks
  final Set<String> rewarded = {}; // tasks whose present was taken
  final Set<String> hints = {}; // hints that worked and need no hand any more
  Map<String, dynamic> _unknownMons = {};

  static const int teamSize = 3;

  bool has(ZotTreasure t) => treasures.contains(t);
  int get maxApples => has(ZotTreasure.bag) ? ZotGrowth.bagApples : ZotGrowth.maxApples;

  int winsOver(ZotBoss b) => bossWins[b] ?? 0;
  int count(String what) => counts[what] ?? 0;
  void add(String what, [int n = 1]) => counts[what] = count(what) + n;

  /// A new page for the book. Returns false if it is known already.
  bool discover(String id) {
    assert(zotBook.values.any((l) => l.any((e) => e.id == id)), 'no page for $id');
    if (!known.add(id)) return false;
    fresh.add(id);
    return true;
  }

  /// Heals with one apple, returns false if that makes no sense.
  bool useApple(ZotMon m) {
    if (apples <= 0 || m.health >= 1) return false;
    apples--;
    m.health = has(ZotTreasure.honey) ? 1 : (m.health + ZotGrowth.apple).clamp(0, 1);
    add('apple');
    return true;
  }

  /// Who needs an apple most, team first.
  ZotMon? get weakest {
    final list = teamMons.where((m) => m.health < 1).toList()..sort((a, b) => a.health.compareTo(b.health));
    return list.firstOrNull;
  }

  void wear(ZotCharm c, ZotMon m) {
    if (!charms.contains(c)) return;
    if (m.charm == c) {
      m.charm = null;
      return;
    }
    for (final o in mons.values) {
      if (o.charm == c) o.charm = null;
    }
    m.charm = c;
  }

  bool get started => mons.isNotEmpty;
  ZotMon? get lead => team.isEmpty ? null : mons[team.first];
  List<ZotMon> get teamMons => [for (final k in team) mons[k]!];
  bool get anyTired => mons.values.any((m) => m.health < 1);
  bool get anyCanGrow => mons.values.any((m) => m.canGrow);
  int get stars => mons.values.fold(0, (a, m) => a + 1 + m.kind.stage) + ZotBoss.values.fold(0, (a, b) => a + winsOver(b).clamp(0, 3));
  static int get maxStars => ZotKind.values.length + ZotBoss.values.length * 3;

  void heal() {
    for (final m in mons.values) {
      m.health = 1;
    }
  }

  /// A new friend, or a star for the one that is already here.
  /// Full stars give berries instead.
  CatchGift welcome(ZotKind kind, int level) {
    discover('zot:${kind.id}');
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
    bossWins.clear();
    known.clear();
    fresh.clear();
    charms.clear();
    treasures.clear();
    found.clear();
    counts.clear();
    rewarded.clear();
    berries = apples = area = 0;
  }

  Map<String, dynamic> toJson() => {
        'mons': {
          ..._unknownMons,
          for (final MapEntry(:key, value: m) in mons.entries) key.id: {'kind': m.kind.id, 'level': m.level, 'xp': m.xp, 'stars': m.stars, if (m.charm != null) 'charm': m.charm!.name},
        },
        'team': [for (final k in team) k.id],
        'berries': berries,
        'apples': apples,
        'area': area,
        for (final b in ZotBoss.values) b.name: winsOver(b),
        'known': known.toList(),
        'fresh': fresh.toList(),
        'charms': [for (final c in charms) c.name],
        'treasures': [for (final t in treasures) t.name],
        'found': found.toList(),
        'counts': counts,
        'rewarded': rewarded.toList(),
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
    if (json['treasures'] case final List<dynamic> l) treasures.addAll(l.map(ZotTreasure.fromId).whereType<ZotTreasure>());
    apples = number(json['apples'], 0, maxApples);
    for (final b in ZotBoss.values) {
      final n = number(json[b.name], 0, 999);
      if (n > 0) bossWins[b] = n;
    }
    // Only as far as the bosses let through
    area = number(json['area'], 0, ZotBoss.values.length - 1);
    while (area > 0 && winsOver(ZotBoss.values[area - 1]) == 0) {
      area--;
    }
    void strings(Object? from, Set<String> to) {
      if (from is List<dynamic>) to.addAll(from.whereType<String>());
    }

    strings(json['known'], known);
    strings(json['fresh'], fresh);
    strings(json['rewarded'], rewarded);
    strings(json['found'], found);
    if (json['charms'] case final List<dynamic> l) charms.addAll(l.map(ZotCharm.fromId).whereType<ZotCharm>());
    if (json['counts'] case final Map<String, dynamic> m) {
      for (final e in m.entries) {
        counts[e.key] = number(e.value, 0, 999999);
      }
    }
    final worn = <ZotCharm>{};
    for (final MapEntry(:key, value: m) in mons.entries) {
      final c = list is Map<String, dynamic> ? ZotCharm.fromId((list[key.id] as Map<String, dynamic>)['charm']) : null;
      if (c != null && charms.contains(c) && worn.add(c)) m.charm = c;
      // Saves from before the book
      for (final k in m.kind.family.take(m.kind.stage + 1)) {
        known.add('zot:${k.id}');
      }
    }
    if (json['hints'] case final List<dynamic> h) hints.addAll(h.whereType<String>());
  }
}

enum CatchGift { friend, star, berries }

import 'dart:math';
import '../models/zot_area.dart';
import '../models/zot_secrets.dart';
import '../models/zot_species.dart';

/// Which places can be walked on, and the way around everything else.
class ZotGrid {
  static const double cell = 0.5;
  final ZotArea area;
  final int cols, rows;
  final List<bool> _blocked;

  ZotGrid(this.area, {bool bossBlocks = true})
      : cols = (area.width / cell).round(),
        rows = (area.height / cell).round(),
        _blocked = List.filled((area.width / cell).round() * (area.height / cell).round(), false) {
    void block(double x, double y, double rx, double ry) {
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final dx = ((c + 0.5) * cell - x) / rx, dy = ((r + 0.5) * cell - y) / ry;
          if (dx * dx + dy * dy < 1) _blocked[r * cols + c] = true;
        }
      }
    }

    for (final t in area.trees) {
      block(t.x, t.y - 0.1, 0.75 * t.s, 0.5 * t.s);
    }
    for (final t in area.bushes) {
      block(t.x, t.y - 0.15, 0.85 * t.s, 0.5 * t.s);
    }
    for (final t in area.stones) {
      block(t.x, t.y - 0.1, 0.65 * t.s, 0.4 * t.s);
    }
    block(area.pond.x, area.pond.y, 2.15 * area.pond.s, 1.12 * area.pond.s);
    block(area.camp.x, area.camp.y - 0.1, 0.85, 0.55);
    for (final o in ZotSecret.of(area)) {
      if (o.solid) block(o.x, o.y - 0.1, o.kind == SecretKind.cave ? 1.15 : 0.7, 0.45);
    }
    final b = bossBlocks ? area.boss : area.bossAside;
    block(b.x, b.y - 0.3, 1.5 * b.s, 0.8 * b.s);
    for (final (x, y, _) in area.chests) {
      block(x, y - 0.1, 0.6, 0.4);
    }
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final x = (c + 0.5) * cell, y = (r + 0.5) * cell;
        // Beyond the stump the next area is still being built
        final end = area.cave ? area.width - 0.6 : bossBlocks ? b.x - 0.6 : area.width - (area.last ? 2.2 : 0.3);
        if (x < (area.cave || area.index > 0 ? 0.3 : 0.6) || x > end || y < 1.6 || y > area.height - 0.4) _blocked[r * cols + c] = true;
      }
    }
  }

  int _index(double x, double y) => (y / cell).floor().clamp(0, rows - 1) * cols + (x / cell).floor().clamp(0, cols - 1);
  bool free(double x, double y) => !_blocked[_index(x, y)];
  Point<double> _center(int i) => Point((i % cols + 0.5) * cell, (i ~/ cols + 0.5) * cell);

  int _nearestFree(int i) {
    if (!_blocked[i]) return i;
    var best = i, bestD = double.infinity;
    final p = _center(i);
    for (var k = 0; k < _blocked.length; k++) {
      if (_blocked[k]) continue;
      final d = _center(k).squaredDistanceTo(p);
      if (d < bestD) (best, bestD) = (k, d);
    }
    return best;
  }

  bool _clear(Point<double> a, Point<double> b) {
    final n = max(1, (a.distanceTo(b) / 0.02).ceil());
    for (var i = 0; i <= n; i++) {
      if (!free(a.x + (b.x - a.x) * i / n, a.y + (b.y - a.y) * i / n)) return false;
    }
    return true;
  }

  /// Corner points from [from] to [to] or as near as possible, without the start.
  List<Point<double>> way(Point<double> from, Point<double> to) {
    final start = _nearestFree(_index(from.x, from.y)), wanted = _index(to.x, to.y);
    final n = _blocked.length, dist = List.filled(n, double.infinity), before = List.filled(n, -1);
    // Everything is small enough to simply spread out from the start
    final buckets = <List<int>>[[start]];
    dist[start] = 0;
    for (var level = 0; level < buckets.length; level++) {
      for (var q = 0; q < buckets[level].length; q++) {
        final i = buckets[level][q];
        if (dist[i].round() != level) continue;
        final c = i % cols, r = i ~/ cols;
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nc = c + dc, nr = r + dr;
            if ((dr == 0 && dc == 0) || nc < 0 || nr < 0 || nc >= cols || nr >= rows) continue;
            final k = nr * cols + nc;
            if (_blocked[k] || (dr != 0 && dc != 0 && (_blocked[r * cols + nc] || _blocked[nr * cols + c]))) continue;
            final d = dist[i] + (dr != 0 && dc != 0 ? 7 : 5);
            if (d >= dist[k]) continue;
            dist[k] = d;
            before[k] = i;
            while (buckets.length <= d) {
              buckets.add([]);
            }
            buckets[d.round()].add(k);
          }
        }
      }
    }
    // The reachable cell that is nearest to the wish
    var goal = start, best = double.infinity;
    final wish = _center(wanted);
    for (var k = 0; k < n; k++) {
      if (dist[k].isInfinite) continue;
      final d = _center(k).squaredDistanceTo(wish) + dist[k] * 1e-6;
      if (d < best) (goal, best) = (k, d);
    }
    final cells = <Point<double>>[];
    for (var i = goal; i >= 0; i = before[i]) {
      cells.add(_center(i));
    }
    final list = cells.reversed.toList();
    if (goal == wanted) list.last = to;
    // Leave out corners that are not needed
    final out = <Point<double>>[];
    var at = from;
    for (var i = 0; i < list.length;) {
      var j = list.length - 1;
      while (j > i && !_clear(at, list[j])) {
        j--;
      }
      out.add(list[j]);
      at = list[j];
      i = j + 1;
    }
    return out;
  }
}

class WildZot {
  final ZotKind kind;
  final int level;
  final ZotZone zone;
  Point<double> pos, goal;
  double wait;
  bool left = false;
  double born = 0; // seconds since it appeared
  WildZot(this.kind, this.level, this.zone, this.pos, this.wait) : goal = pos;
}

enum WorldEventKind { berry, apple, flower, chest, secret, glitter, wild, boss, camp, end, next, back }

class WorldEvent {
  final WorldEventKind kind;
  final WildZot? wild;
  final Point<double>? at;
  final int berries;
  final ZotCharm? charm;
  final ZotSecret? secret;
  const WorldEvent(this.kind, {this.wild, this.at, this.berries = 0, this.charm, this.secret});
}

/// The walk through an area, without any screen.
class ZotWorld {
  static const double speed = 3.7, touch = 0.95;
  static const double berryTime = 45, spawnTime = 9, appleTime = 80, flowerTime = 90, glitterTime = 50;

  final ZotArea area;
  final Random rng;
  int bossWins;
  late ZotGrid grid;
  late Point<double> hero;
  late Point<double> buddy;
  bool left = false, buddyLeft = false, walking = false;
  List<Point<double>> route = [];
  Point<double>? goal;
  WildZot? chased;
  bool toBoss = false;
  ZotSecret? wanted; // a stone, gate or cave the hero walks to

  final List<WildZot> wilds = [];
  final List<double> _spawnIn; // per zone
  final List<double> berryIn, bushIn, treeIn; // seconds until they are back, 0 = there
  double flowerIn = 0;
  final Set<ZotCharm> opened; // chests

  /// Secrets that are done. The save owns this set.
  final Set<String> found;
  List<ZotSecret> get secrets => ZotSecret.of(area);

  /// Something shiny that shows up again and again somewhere else.
  Point<double>? glitter;
  double _glitterIn = 12;

  /// With treasures the hero is faster and gets more out of a bush.
  double pace = 1;
  int bushBerries = 3, glitterBerries = 4;

  /// How much faster berries and apples grow again.
  double growth = 1;

  /// Whether the trees may give apples, there is a limit for the bag.
  bool wantsApples = true;

  /// Seconds in which no wild figure starts a fight, also right after arriving.
  double _peace = 3;
  void rest() => _peace = 3;
  bool _atCamp = false, _atEnd = false;

  /// [fromRight]: the hero comes back from the next area. [start]: he stands
  /// somewhere else, like in front of a cave.
  ZotWorld(this.area, {this.bossWins = 0, Set<ZotCharm>? opened, Set<String>? found, bool fromRight = false, Point<double>? start, Random? rng})
      : rng = rng ?? Random(),
        opened = {...?opened},
        found = found ?? {},
        treeIn = List.filled(area.trees.length, 0),
        _spawnIn = List.filled(area.zones.length, 0),
        berryIn = List.filled(area.berries.length, 0),
        bushIn = List.filled(area.bushes.length, 0) {
    grid = ZotGrid(area, bossBlocks: bossWins == 0);
    hero = start ?? (fromRight ? Point(area.width - 2.4, area.path.last.$2 + 0.4) : campPlace);
    left = fromRight;
    buddy = Point(hero.x + (fromRight ? 1 : -1), hero.y + 0.1);
    _atCamp = !fromRight && start == null;
    for (var i = 0; i < area.zones.length; i++) {
      _spawn(i);
    }
  }

  Point<double> get campPlace => Point(area.camp.x + 1.2, area.camp.y + 1.5);
  Spot get bossSpot => bossWins == 0 ? area.boss : area.bossAside;

  void _spawn(int i) {
    final z = area.zones[i];
    wilds.add(WildZot(z.kinds[rng.nextInt(z.kinds.length)], z.level(rng, bossWins), z, _inZone(z), rng.nextDouble() * 2));
  }

  Point<double> _inZone(ZotZone z) {
    if (z.water) return Point(z.x + (rng.nextDouble() - 0.5) * z.w * 0.8, z.y + (rng.nextDouble() - 0.3) * 1.1);
    for (var i = 0; i < 20; i++) {
      final p = Point(z.x + (rng.nextDouble() - 0.5) * z.w, z.y + (rng.nextDouble() - 0.5) * 1.8);
      if (grid.free(p.x, p.y)) return p;
    }
    return Point(z.x, z.y);
  }

  /// A tap: on a wild figure it is followed, everywhere else the hero goes there.
  void tap(double x, double y) {
    final p = Point(x, y);
    chased = null;
    toBoss = false;
    wanted = null;
    for (final w in wilds) {
      // Figures are about 1.3 high and drawn above their feet
      if ((w.pos.x - x).abs() < 0.9 && y < w.pos.y + 0.4 && y > w.pos.y - 1.9) {
        if (chased == null || w.pos.distanceTo(p) < chased!.pos.distanceTo(p)) chased = w;
      }
    }
    for (final (cx, cy, _) in area.chests) {
      if (chased == null && (x - cx).abs() < 0.9 && y < cy + 0.6 && y > cy - 1.4) {
        _go(Point(cx, cy + 0.8));
        return;
      }
    }
    for (final o in secrets) {
      final big = o.kind == SecretKind.cave;
      if (chased == null && o.solid && (x - o.x).abs() < (big ? 1.3 : 0.9) && y < o.y + 0.6 && y > o.y - (big ? 2.7 : 2)) {
        wanted = o;
        _go(placeAt(o));
        return;
      }
    }
    final b = bossSpot;
    if (chased == null && (x - b.x).abs() < 1.5 * b.s && y < b.y + 0.5 && y > b.y - 2.6 * b.s) toBoss = true;
    _go(chased?.pos ?? (toBoss ? Point(b.x - 2.3 * b.s, b.y + 0.2) : p));
    _peace = min(_peace, 0.3);
  }

  /// Where the hero stands to use it.
  Point<double> placeAt(ZotSecret o) => o.solid ? Point(o.x, o.y + 0.75) : Point(o.x, o.y);

  void _go(Point<double> p) {
    route = grid.way(hero, p);
    goal = route.isEmpty ? null : route.last;
  }

  void stop() {
    route = [];
    goal = null;
    chased = null;
    toBoss = false;
    wanted = null;
    walking = false;
  }

  /// The one the hero ran away from. It waits until the hero was gone or taps it.
  WildZot? spared;

  /// After a fight: the wild one is gone, or it leaves the hero alone for a while.
  void afterFight({WildZot? gone, WildZot? fled, bool lost = false}) {
    stop();
    spared = fled;
    _peace = 3;
    if (gone != null && wilds.remove(gone)) _spawnIn[area.zones.indexOf(gone.zone)] = spawnTime;
    if (lost) {
      hero = campPlace;
      buddy = Point(hero.x - 1, hero.y + 0.1);
      _atCamp = true;
    }
  }

  void bossMoved(int wins) {
    bossWins = wins;
    grid = ZotGrid(area, bossBlocks: wins == 0);
  }

  double _chaseIn = 0;

  /// The nearest thing nobody has found yet. A cave counts until it is empty.
  Point<double>? get nextSecret {
    final open = [
      for (final o in secrets)
        if (!found.contains(o.id) || (o.kind == SecretKind.cave && ZotSecret.of(ZotArea.caves[area.index]).any((x) => !found.contains(x.id)))) Point(o.x, o.y),
      for (final (x, y, c) in area.chests)
        if (!opened.contains(c)) Point(x, y),
    ]..sort((a, b) => a.distanceTo(hero).compareTo(b.distanceTo(hero)));
    return open.firstOrNull;
  }

  List<WorldEvent> update(double dt) {
    final events = <WorldEvent>[];
    _peace = max(0, _peace - dt);
    walking = route.isNotEmpty;
    _chaseIn -= dt;
    if (chased != null && _chaseIn <= 0) {
      _chaseIn = 0.4;
      _go(chased!.pos);
    }
    var step = speed * pace * dt;
    while (route.isNotEmpty && step > 0) {
      final d = route.first - hero, far = d.magnitude;
      if (d.x.abs() > 0.05) left = d.x < 0;
      if (far <= step) {
        hero = route.removeAt(0);
        step -= far;
      } else {
        hero += d * (step / far);
        step = 0;
      }
    }
    if (route.isEmpty) goal = null;
    // The friend trots behind
    final gap = hero - buddy;
    if (gap.magnitude > 1.15) {
      buddy += gap * min(1, (gap.magnitude - 1.1) / gap.magnitude * min(1, dt * 7));
      if (gap.x.abs() > 0.1) buddyLeft = gap.x < 0;
    }

    for (var i = 0; i < berryIn.length; i++) {
      berryIn[i] = max(0, berryIn[i] - dt);
      final p = Point(area.berries[i].$1, area.berries[i].$2);
      if (berryIn[i] == 0 && hero.distanceTo(p) < 0.85) {
        berryIn[i] = berryTime / growth;
        events.add(WorldEvent(WorldEventKind.berry, at: p, berries: 1));
      }
    }
    for (var i = 0; i < bushIn.length; i++) {
      bushIn[i] = max(0, bushIn[i] - dt);
      final b = area.bushes[i];
      if (bushIn[i] == 0 && hero.distanceTo(Point(b.x, b.y)) < 1.55 * b.s) {
        bushIn[i] = berryTime * 1.5 / growth;
        events.add(WorldEvent(WorldEventKind.berry, at: Point(b.x, b.y - 0.6), berries: bushBerries));
      }
    }

    for (var i = 0; i < treeIn.length; i++) {
      treeIn[i] = max(0, treeIn[i] - dt);
      final t = area.trees[i];
      if (wantsApples && treeIn[i] == 0 && hero.distanceTo(Point(t.x, t.y)) < 1.35 * t.s) {
        treeIn[i] = appleTime / growth;
        events.add(WorldEvent(WorldEventKind.apple, at: Point(t.x, t.y - 1.2)));
      }
    }
    flowerIn = max(0, flowerIn - dt);
    if (flowerIn == 0 && hero.distanceTo(Point(area.flower.x, area.flower.y)) < 1.0) {
      events.add(WorldEvent(WorldEventKind.flower, at: Point(area.flower.x, area.flower.y)));
    }
    for (final (x, y, charm) in area.chests) {
      if (!opened.contains(charm) && hero.distanceTo(Point(x, y)) < 1.25) {
        opened.add(charm);
        events.add(WorldEvent(WorldEventKind.chest, at: Point(x, y), charm: charm));
      }
    }

    for (final o in secrets) {
      if (!o.solid && !found.contains(o.id) && hero.distanceTo(Point(o.x, o.y)) < 0.8) {
        found.add(o.id);
        events.add(WorldEvent(WorldEventKind.secret, at: Point(o.x, o.y), secret: o));
      }
    }
    if (wanted case final o? when route.isEmpty) {
      stop();
      if (hero.distanceTo(placeAt(o)) < 1.2) events.add(WorldEvent(WorldEventKind.secret, at: Point(o.x, o.y), secret: o));
    }
    if (glitter case final g?) {
      if (hero.distanceTo(g) < 0.85) {
        glitter = null;
        _glitterIn = glitterTime;
        events.add(WorldEvent(WorldEventKind.glitter, at: g, berries: glitterBerries));
      }
    } else if ((_glitterIn -= dt) <= 0) {
      final p = Point(1.5 + rng.nextDouble() * (area.width - 3), 2.5 + rng.nextDouble() * (area.height - 3.5));
      // Not beside the hero, and only where he can go
      if (grid.free(p.x, p.y) && hero.distanceTo(p) > 4 && grid.way(hero, p).last.distanceTo(p) < 0.5) glitter = p;
      _glitterIn = glitter == null ? 1 : 0;
    }

    for (var i = 0; i < _spawnIn.length; i++) {
      if (_spawnIn[i] <= 0) continue;
      _spawnIn[i] -= dt;
      if (_spawnIn[i] <= 0) _spawn(i);
    }
    for (final w in wilds) {
      w.born += dt;
      w.wait -= dt;
      if (w.wait > 0) continue;
      final d = w.goal - w.pos, far = d.magnitude;
      if (far < 0.05) {
        w.goal = _inZone(w.zone);
        w.wait = 1 + rng.nextDouble() * 2.5;
        if (!_straight(w)) w.goal = w.pos;
      } else {
        if (d.x.abs() > 0.05) w.left = d.x < 0;
        w.pos += d * min(1, 0.8 * dt / far);
      }
    }

    final atCamp = hero.distanceTo(Point(area.camp.x, area.camp.y)) < 2.4;
    if (atCamp && !_atCamp) events.add(const WorldEvent(WorldEventKind.camp));
    _atCamp = atCamp;

    if (spared case final w? when identical(w, chased) || hero.distanceTo(w.pos) > touch + 1) spared = null;
    if (_peace == 0) {
      for (final w in wilds) {
        if (identical(w, spared)) continue;
        // Out of the pond they reach a bit further
        if (w.born > 1 && hero.distanceTo(w.pos) < (w.zone.water ? (identical(w, chased) ? 2.9 : 0) : touch)) {
          stop();
          return events..add(WorldEvent(WorldEventKind.wild, wild: w));
        }
      }
      final b = bossSpot;
      if (toBoss && route.isEmpty && (hero.x - b.x).abs() < 3.2 * b.s) {
        stop();
        return events..add(const WorldEvent(WorldEventKind.boss));
      }
    }
    final atEnd = !area.cave && hero.x > area.width - (area.last ? 3.4 : 1.1);
    if (atEnd && !_atEnd) events.add(WorldEvent(area.last ? WorldEventKind.end : WorldEventKind.next));
    if ((area.cave || area.index > 0) && hero.x < 1.0 && left) events.add(const WorldEvent(WorldEventKind.back));
    _atEnd = atEnd;
    return events;
  }

  bool _straight(WildZot w) {
    if (w.zone.water) return true;
    for (var i = 1; i <= 8; i++) {
      final p = w.pos + (w.goal - w.pos) * (i / 8);
      if (!grid.free(p.x, p.y)) return false;
    }
    return true;
  }
}

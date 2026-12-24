import 'candy_types.dart';

class CandyLevels {
  static Map<String, int> _iceBox(int r1, int c1, int r2, int c2, {int layers = 1}) {
    final m = <String, int>{};
    for (var r = r1; r <= r2; r++) {
      for (var c = c1; c <= c2; c++) {
        m['$r,$c'] = layers;
      }
    }
    return m;
  }

  static Map<String, int> _iceCross(int rows, int cols, {int layers = 1}) {
    final m = <String, int>{};
    final mr = rows ~/ 2;
    final mc = cols ~/ 2;
    for (var c = 1; c < cols - 1; c++) {
      m['$mr,$c'] = layers;
      if (rows.isEven) m['${mr - 1},$c'] = layers;
    }
    for (var r = 1; r < rows - 1; r++) {
      m['$r,$mc'] = layers;
      if (cols.isEven) m['$r,${mc - 1}'] = layers;
    }
    return m;
  }

  static Map<String, int> _iceChecker(int r1, int c1, int r2, int c2, {int layers = 1}) {
    final m = <String, int>{};
    for (var r = r1; r <= r2; r++) {
      for (var c = c1; c <= c2; c++) {
        if ((r + c).isEven) m['$r,$c'] = layers;
      }
    }
    return m;
  }

  static Map<String, int> _iceFrame(int rows, int cols, {int layers = 1}) {
    final m = <String, int>{};
    for (var c = 1; c < cols - 1; c++) {
      m['1,$c'] = layers;
      m['${rows - 2},$c'] = layers;
    }
    for (var r = 1; r < rows - 1; r++) {
      m['$r,1'] = layers;
      m['$r,${cols - 2}'] = layers;
    }
    return m;
  }

  static final List<CandyLevel> all = List.unmodifiable(_buildAll());

  static List<CandyLevel> _buildAll() {
    final list = <CandyLevel>[];

    // Level 1: Gentle Score Intro (6x6, 5 colors)
    list.add(const CandyLevel(
      number: 1,
      rows: 6,
      cols: 6,
      numColors: 5,
      maxMoves: 16,
      goals: [CandyGoal.score(900)],
      starThresholds: [900, 1600, 2500],
      title: 'Erster Start',
    ));

    // Level 2: Simple Ice
    final ice2 = _iceBox(2, 2, 3, 3, layers: 1);
    list.add(CandyLevel(
      number: 2,
      rows: 6,
      cols: 6,
      numColors: 5,
      maxMoves: 18,
      goals: [CandyGoal.ice(ice2.length)],
      starThresholds: [1000, 1800, 2800],
      initialIce: ice2,
      title: 'Eis brechen',
    ));

    // Level 3: First Color Hunt
    list.add(const CandyLevel(
      number: 3,
      rows: 7,
      cols: 7,
      numColors: 5,
      maxMoves: 20,
      goals: [CandyGoal.collect(GemColor.red, 16), CandyGoal.collect(GemColor.blue, 16)],
      starThresholds: [1200, 2200, 3400],
      title: 'Farbjagd',
    ));

    // Level 4: Treasure Drop Intro
    list.add(const CandyLevel(
      number: 4,
      rows: 7,
      cols: 7,
      numColors: 5,
      maxMoves: 20,
      goals: [CandyGoal.treasure(2)],
      starThresholds: [1200, 2400, 3600],
      initialTreasures: 2,
      title: 'Goldene Krone',
    ));

    // Level 5: Cross Ice
    final ice5 = _iceCross(7, 7, layers: 1);
    list.add(CandyLevel(
      number: 5,
      rows: 7,
      cols: 7,
      numColors: 5,
      maxMoves: 22,
      goals: [CandyGoal.ice(ice5.length)],
      starThresholds: [1500, 2600, 3900],
      initialIce: ice5,
      title: 'Eiskreuz',
    ));

    // Levels 6..30 procedurally varied & balanced
    for (var lvl = 6; lvl <= 30; lvl++) {
      final rows = lvl < 10 ? 7 : 8;
      final cols = lvl < 10 ? 7 : 8;
      final numColors = lvl < 14 ? 5 : 6;
      final mod = lvl % 5;

      if (mod == 1) {
        final target = 1800 + (lvl * 220);
        list.add(CandyLevel(
          number: lvl,
          rows: rows,
          cols: cols,
          numColors: numColors,
          maxMoves: 18 + (lvl ~/ 10),
          goals: [CandyGoal.score(target)],
          starThresholds: [target, (target * 1.45).round(), (target * 2.0).round()],
          title: 'Punkte-Jagd $lvl',
        ));
      } else if (mod == 2) {
        final layers = lvl >= 17 ? 2 : 1;
        final ice = (lvl % 2 == 0)
            ? _iceChecker(1, 1, rows - 2, cols - 2, layers: layers)
            : _iceBox(2, 2, rows - 3, cols - 3, layers: layers);
        final totalIceLayers = ice.values.fold(0, (a, b) => a + b);
        list.add(CandyLevel(
          number: lvl,
          rows: rows,
          cols: cols,
          numColors: numColors,
          maxMoves: 22 + (lvl >= 17 ? 4 : 0),
          goals: [CandyGoal.ice(totalIceLayers)],
          starThresholds: [1800 + lvl * 130, 2900 + lvl * 180, 4200 + lvl * 240],
          initialIce: ice,
          title: layers == 2 ? 'Doppel-Eis' : 'Frostfeld',
        ));
      } else if (mod == 3) {
        final c1 = GemColor.values[(lvl) % numColors];
        final c2 = GemColor.values[(lvl + 2) % numColors];
        final amount = 18 + (lvl ~/ 4) * 2;
        list.add(CandyLevel(
          number: lvl,
          rows: rows,
          cols: cols,
          numColors: numColors,
          maxMoves: 22,
          goals: [CandyGoal.collect(c1, amount), CandyGoal.collect(c2, amount)],
          starThresholds: [1700 + lvl * 130, 2800 + lvl * 180, 4000 + lvl * 230],
          title: 'Sammel-Spaß',
        ));
      } else if (mod == 4) {
        final treasures = (lvl >= 19) ? 4 : (lvl >= 12 ? 3 : 2);
        final ice = lvl >= 14 ? _iceBox(rows - 2, 1, rows - 2, cols - 2, layers: 1) : const <String, int>{};
        list.add(CandyLevel(
          number: lvl,
          rows: rows,
          cols: cols,
          numColors: numColors,
          maxMoves: 22 + treasures * 2,
          goals: [
            CandyGoal.treasure(treasures),
            if (ice.isNotEmpty) CandyGoal.ice(ice.length),
          ],
          starThresholds: [1800 + lvl * 140, 3000 + lvl * 190, 4400 + lvl * 260],
          initialIce: ice,
          initialTreasures: treasures,
          title: 'Schatzsuche',
        ));
      } else {
        // Boss / Milestone mix level every 5
        final ice = _iceFrame(rows, cols, layers: lvl >= 20 ? 2 : 1);
        final iceCount = ice.values.fold(0, (a, b) => a + b);
        final col = GemColor.values[(lvl ~/ 5) % numColors];
        list.add(CandyLevel(
          number: lvl,
          rows: rows,
          cols: cols,
          numColors: numColors,
          maxMoves: 26 + (lvl >= 20 ? 4 : 0),
          goals: [
            CandyGoal.ice(iceCount),
            CandyGoal.collect(col, 18 + (lvl ~/ 3)),
          ],
          starThresholds: [2200 + lvl * 160, 3500 + lvl * 220, 5000 + lvl * 290],
          initialIce: ice,
          title: 'Mega-Challenge',
        ));
      }
    }

    return list;
  }
}

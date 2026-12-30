import 'package:flutter/material.dart';

/// Fire burns leaf, leaf drinks water and its roots crack stone, water puts
/// out fire, a bolt runs through water, stone swallows the bolt.
enum ZotElement {
  fire(Color(0xFFFF7A2F)),
  leaf(Color(0xFF58B947)),
  water(Color(0xFF35A7F0)),
  bolt(Color(0xFFF2B90F)),
  stone(Color(0xFFA9805C));

  final Color color;
  const ZotElement(this.color);

  /// Who it hits hard.
  List<ZotElement> get strong => switch (this) { fire => const [leaf], leaf => const [water, stone], water => const [fire], bolt => const [water], stone => const [bolt] };

  /// Who hits it hard.
  List<ZotElement> get weak => [for (final e in values) if (e.strong.contains(this)) e];
}

/// What a figure can do besides hitting. Learned at level [ZotTrick.level].
enum ZotTrick {
  burn('Glut', 'Der Gegner brennt drei Runden lang und verliert jedes Mal Kraft.'),
  nap('Schlummer', 'Der Gegner schläft ein und verpasst zwei Runden.'),
  heal('Herz', 'Das Zottel wird wieder fitter und eine Glut geht aus.'),
  shield('Schild', 'Die nächsten zwei Treffer tun kaum weh.'),
  boost('Muskeln', 'Der nächste Angriff trifft mehr als doppelt so stark.');

  static const int level = 4;
  final String label, text;
  const ZotTrick(this.label, this.text);
}

/// Lucky charms from treasure chests. Every figure can wear one.
enum ZotCharm {
  heart('Herzkette', 'Mehr Lebenskraft.'),
  claw('Kralle', 'Alle Angriffe sind stärker.'),
  spark('Funkelstein', 'Beginnt den Kampf mit voller Kraft.'),
  shell('Panzerknopf', 'Beginnt den Kampf mit einem Schild.'),
  feather('Feder', 'Wer sie trägt, darf hereinspringen, ohne dass der Gegner zuschlägt.'),
  clover('Kleeblatt', 'Gewinnt doppelt so viele Beeren.'),
  bell('Weckglocke', 'Schläft es im Kampf ein, wacht es einmal wieder auf.'),
  drop('Tautropfen', 'Wird im Kampf jede Runde ein bisschen fitter.'),
  magnet('Magnet', 'Seifenblasen fangen besser.'),
  book('Zauberbuch', 'Tricks kosten kein Licht.'),
  prism('Prisma', 'Angriffe mit dem Element sind stärker.'),
  medal('Orden', 'Lernt aus jedem Kampf doppelt so viel.');

  final String label, text;
  const ZotCharm(this.label, this.text);

  static ZotCharm? fromId(Object? id) {
    for (final c in values) {
      if (c.name == id) return c;
    }
    return null;
  }
}

/// Things that help forever, hidden all over the island.
enum ZotTreasure {
  boots('Windstiefel', 'Du läufst viel schneller.'),
  basket('Beerenkorb', 'Aus jedem Busch holst du fünf Beeren statt drei.'),
  bag('Apfelsack', 'Du kannst 15 Äpfel tragen statt neun.'),
  wand('Silberring', 'Seifenblasen fangen viel besser.'),
  lens('Zauberlupe', 'Ein goldener Pfeil zeigt dir das nächste Versteck.'),
  spoon('Goldlöffel', 'Jede Beere macht noch mehr stark.'),
  stone('Herzstein', 'Nach jedem Sieg wird dein Team ein bisschen fitter.'),
  coin('Glücksmünze', 'Nach jedem Sieg gibt es drei Beeren mehr.'),
  crown('Mutkrone', 'Dein ganzes Team greift stärker an.'),
  umbrella('Zauberschirm', 'Gegner treffen dein Team nicht mehr so hart.'),
  battery('Zauberbatterie', 'Alle beginnen den Kampf mit einem Licht mehr.'),
  honey('Honigtopf', 'Ein Apfel macht wieder ganz fit.'),
  shovel('Goldschaufel', 'Im Glitzern findest du doppelt so viele Beeren.'),
  drum('Siegestrommel', 'Dein Team lernt mehr aus jedem Sieg.'),
  fang('Dinozahn', 'Der Super-Angriff lädt schneller auf.'),
  pillow('Wolkenkissen', 'Beim Laufen wird dein Team langsam wieder fit.'),
  clock('Zauberuhr', 'Beeren und Äpfel wachsen doppelt so schnell nach.'),
  rainbow('Regenbogenstab', 'Was gut passt, trifft noch stärker.');

  final String label, text;
  const ZotTreasure(this.label, this.text);

  static ZotTreasure? fromId(Object? id) {
    for (final t in values) {
      if (t.name == id) return t;
    }
    return null;
  }
}

/// The big ones at the end of an area. [body] lends element and strength.
enum ZotBoss {
  stump('Brummstumpf', ZotKind.moosbart, 10, 3.2, 1.05, 'Er gähnt, bevor er kräftig zuschlägt. Dann hilft ein Schild oder Tauschen. Feuer mag er gar nicht.'),
  kraken('Brüllarm', ZotKind.burgkrabbe, 20, 3.4, 1.35, 'Er hält eine Muschel vor sich. Zerbrich sie mit der Pfote und greif erst danach stark an. Blatt mag er gar nicht.'),
  volcano('Grollberg', ZotKind.glutbrocken, 27, 3.2, 1.23, 'Er wird immer röter, dann kracht es. Starke Wasser-Treffer kühlen ihn ab.'),
  owl('Donnerkauz', ZotKind.grummelwolk, 40, 3.5, 1.4, 'Er fliegt hoch in die Wolken. Hol ihn mit der Pfote herunter und greif dann stark an. Stein mag er gar nicht.'),
  rex('Brockosaurus', ZotKind.stampfosaurus, 55, 3.6, 1.56, 'Erst brüllt er, dann schlägt er sehr fest zu. Ein Schild hilft. Felsen vor ihm zerbricht die Pfote. Blatt mag er gar nicht.'),
  dragon('Schillerdrache', ZotKind.sturmdrachen, 65, 3.4, 1.43, 'Er wird immer heller, dann kracht es, und er wechselt sein Element. Schau jedes Mal neu auf die Daumen.');

  final String label, text;
  final ZotKind body;
  final int base;
  final double hp, power;
  const ZotBoss(this.label, this.body, this.base, this.hp, this.power, this.text);

  /// Stronger with every visit.
  int level(int wins) => base + wins.clamp(0, 4) * 4;
}

/// One figure, in groups: small and grown in turns, then the third steps of the
/// same families, and the star figures of all at the very end. The [id] goes into the save, so it never changes.
enum ZotKind {
  loewi('loewi', 'Löwi', ZotElement.leaf, ZotTrick.boost),
  pusteloew('pusteloew', 'Pustelöw', ZotElement.leaf, ZotTrick.boost),
  erbsi('erbsi', 'Erbsi', ZotElement.leaf, ZotTrick.nap),
  erbsenbande('erbsenbande', 'Erbsenbande', ZotElement.leaf, ZotTrick.nap),
  moosel('moosel', 'Moosel', ZotElement.leaf, ZotTrick.heal),
  moosbart('moosbart', 'Moosbart', ZotElement.leaf, ZotTrick.heal),
  fackli('fackli', 'Fackli', ZotElement.fire, ZotTrick.burn),
  fackelfalter('fackelfalter', 'Fackelfalter', ZotElement.fire, ZotTrick.burn),
  pfuetzel('pfuetzel', 'Pfützel', ZotElement.water, ZotTrick.heal),
  regenriese('regenriese', 'Regenriese', ZotElement.water, ZotTrick.heal),
  russel('russel', 'Rußel', ZotElement.fire, ZotTrick.boost),
  rauchbaer('rauchbaer', 'Rauchbär', ZotElement.fire, ZotTrick.boost),
  blubbi('blubbi', 'Blubbi', ZotElement.water, ZotTrick.shield),
  blubberwal('blubberwal', 'Blubberwal', ZotElement.water, ZotTrick.shield),
  eimerich('eimerich', 'Eimerich', ZotElement.water, ZotTrick.shield),
  burgkrabbe('burgkrabbe', 'Burgkrabbe', ZotElement.water, ZotTrick.shield),
  quietschi('quietschi', 'Quietschi', ZotElement.water, ZotTrick.boost),
  kaeptn('kaeptn', 'Käpt’n Quietsch', ZotElement.water, ZotTrick.boost),
  ananasel('ananasel', 'Ananasel', ZotElement.leaf, ZotTrick.nap),
  ananashorn('ananashorn', 'Ananashorn', ZotElement.leaf, ZotTrick.nap),
  poppel('poppel', 'Poppel', ZotElement.fire, ZotTrick.burn),
  popcorno('popcorno', 'Popcorno', ZotElement.fire, ZotTrick.burn),
  glimmi('glimmi', 'Glimmi', ZotElement.fire, ZotTrick.shield),
  glutbrocken('glutbrocken', 'Glutbrocken', ZotElement.fire, ZotTrick.shield),
  zuendli('zuendli', 'Zündli', ZotElement.fire, ZotTrick.burn),
  flammeise('flammeise', 'Flammeise', ZotElement.fire, ZotTrick.burn),
  radi('radi', 'Radi', ZotElement.leaf, ZotTrick.heal),
  radieska('radieska', 'Radieska', ZotElement.leaf, ZotTrick.heal),
  qualli('qualli', 'Qualli', ZotElement.water, ZotTrick.nap),
  quallala('quallala', 'Quallala', ZotElement.water, ZotTrick.nap),

  // The third step of each, in the same order
  sturmloewe('sturmloewe', 'Sturmlöwe', ZotElement.leaf, ZotTrick.boost),
  erbsenkoenig('erbsenkoenig', 'Erbsenkönig', ZotElement.leaf, ZotTrick.nap),
  waldfuerst('waldfuerst', 'Waldfürst', ZotElement.leaf, ZotTrick.heal),
  sonnenfalter('sonnenfalter', 'Sonnenfalter', ZotElement.fire, ZotTrick.burn),
  wolkenkoenig('wolkenkoenig', 'Wolkenkönig', ZotElement.water, ZotTrick.heal),
  vulkanbaer('vulkanbaer', 'Vulkanbär', ZotElement.fire, ZotTrick.boost),
  himmelswal('himmelswal', 'Himmelswal', ZotElement.water, ZotTrick.shield),
  schlosskrabbe('schlosskrabbe', 'Schlosskrabbe', ZotElement.water, ZotTrick.shield),
  admiral('admiral', 'Admiral Quietsch', ZotElement.water, ZotTrick.boost),
  goldhorn('goldhorn', 'Goldnashorn', ZotElement.leaf, ZotTrick.nap),
  popcornado('popcornado', 'Popcornado', ZotElement.fire, ZotTrick.burn),
  glutgigant('glutgigant', 'Glutgigant', ZotElement.fire, ZotTrick.shield),
  feuerkaiserin('feuerkaiserin', 'Feuerkaiserin', ZotElement.fire, ZotTrick.burn),
  primaradi('primaradi', 'Primaradi', ZotElement.leaf, ZotTrick.heal),
  quallissima('quallissima', 'Quallissima', ZotElement.water, ZotTrick.nap),

  birni('birni', 'Birni', ZotElement.bolt, ZotTrick.heal),
  laterno('laterno', 'Funzel', ZotElement.bolt, ZotTrick.heal),
  wolki('wolki', 'Wolki', ZotElement.bolt, ZotTrick.nap),
  grummelwolk('grummelwolk', 'Grummelwolk', ZotElement.bolt, ZotTrick.nap),
  kribbli('kribbli', 'Kribbli', ZotElement.bolt, ZotTrick.burn),
  kribbelaal('kribbelaal', 'Kribbelaal', ZotElement.bolt, ZotTrick.burn),
  sumsi('sumsi', 'Sumsi', ZotElement.bolt, ZotTrick.boost),
  brummblitz('brummblitz', 'Brummblitz', ZotElement.bolt, ZotTrick.boost),
  flatti('flatti', 'Flatti', ZotElement.bolt, ZotTrick.shield),
  sturmdrachen('sturmdrachen', 'Sturmdrachen', ZotElement.bolt, ZotTrick.shield),
  schnecki('schnecki', 'Schnirkel', ZotElement.stone, ZotTrick.shield),
  kristallschneck('kristallschneck', 'Kristallschneck', ZotElement.stone, ZotTrick.shield),
  buddli('buddli', 'Buddli', ZotElement.stone, ZotTrick.boost),
  bohrwurf('bohrwurf', 'Bohrwurf', ZotElement.stone, ZotTrick.boost),
  boeckli('boeckli', 'Böckli', ZotElement.stone, ZotTrick.nap),
  steinbock('steinbock', 'Steinbock', ZotElement.stone, ZotTrick.nap),
  schluepfi('schluepfi', 'Schlüpfi', ZotElement.stone, ZotTrick.burn),
  stampfosaurus('stampfosaurus', 'Stampfosaurus', ZotElement.stone, ZotTrick.burn),
  juwelchen('juwelchen', 'Juwelchen', ZotElement.stone, ZotTrick.heal),
  diamanto('diamanto', 'Diamanto', ZotElement.stone, ZotTrick.heal),

  leuchtturmo('leuchtturmo', 'Leuchtturmo', ZotElement.bolt, ZotTrick.heal),
  gewitterich('gewitterich', 'Gewitterich', ZotElement.bolt, ZotTrick.nap),
  donneraal('donneraal', 'Donneraal', ZotElement.bolt, ZotTrick.burn),
  blitzkoenigin('blitzkoenigin', 'Blitzkönigin', ZotElement.bolt, ZotTrick.boost),
  gewitterdrache('gewitterdrache', 'Gewitterdrache', ZotElement.bolt, ZotTrick.shield),
  palastschneck('palastschneck', 'Palastschneck', ZotElement.stone, ZotTrick.shield),
  tunnelkoenig('tunnelkoenig', 'Tunnelkönig', ZotElement.stone, ZotTrick.boost),
  gipfelbock('gipfelbock', 'Gipfelbock', ZotElement.stone, ZotTrick.nap),
  koenigsosaurus('koenigsosaurus', 'Königsosaurus', ZotElement.stone, ZotTrick.burn),
  schatzwaechter('schatzwaechter', 'Schatzwächter', ZotElement.stone, ZotTrick.heal),

  // The star figures, one for every family in the order above
  sternLoewe('stern_loewi', 'Sternenlöwe', ZotElement.leaf, ZotTrick.boost),
  sternErbse('stern_erbsi', 'Sternenerbse', ZotElement.leaf, ZotTrick.nap),
  sternWald('stern_moosel', 'Sternenwald', ZotElement.leaf, ZotTrick.heal),
  sternFalter('stern_fackli', 'Sternenfalter', ZotElement.fire, ZotTrick.burn),
  sternRegen('stern_pfuetzel', 'Sternenregen', ZotElement.water, ZotTrick.heal),
  sternBaer('stern_russel', 'Sternenbär', ZotElement.fire, ZotTrick.boost),
  sternWal('stern_blubbi', 'Sternenwal', ZotElement.water, ZotTrick.shield),
  sternKrabbe('stern_eimerich', 'Sternenkrabbe', ZotElement.water, ZotTrick.shield),
  sternEnte('stern_quietschi', 'Sternenente', ZotElement.water, ZotTrick.boost),
  sternHorn('stern_ananasel', 'Sternennashorn', ZotElement.leaf, ZotTrick.nap),
  sternPopcorn('stern_poppel', 'Sternenpopcorn', ZotElement.fire, ZotTrick.burn),
  sternGlut('stern_glimmi', 'Sternenglut', ZotElement.fire, ZotTrick.shield),
  sternAmeise('stern_zuendli', 'Sternenameise', ZotElement.fire, ZotTrick.burn),
  sternRadi('stern_radi', 'Sternenradi', ZotElement.leaf, ZotTrick.heal),
  sternQualle('stern_qualli', 'Sternenqualle', ZotElement.water, ZotTrick.nap),
  sternLicht('stern_birni', 'Sternenlicht', ZotElement.bolt, ZotTrick.heal),
  sternWolke('stern_wolki', 'Sternenwolke', ZotElement.bolt, ZotTrick.nap),
  sternAal('stern_kribbli', 'Sternenaal', ZotElement.bolt, ZotTrick.burn),
  sternBiene('stern_sumsi', 'Sternenbiene', ZotElement.bolt, ZotTrick.boost),
  sternDrache('stern_flatti', 'Sternendrache', ZotElement.bolt, ZotTrick.shield),
  sternSchnecke('stern_schnecki', 'Sternenschnecke', ZotElement.stone, ZotTrick.shield),
  sternGraeber('stern_buddli', 'Sternengräber', ZotElement.stone, ZotTrick.boost),
  sternBock('stern_boeckli', 'Sternenbock', ZotElement.stone, ZotTrick.nap),
  sternSaurus('stern_schluepfi', 'Sternensaurus', ZotElement.stone, ZotTrick.burn),
  sternJuwel('stern_juwelchen', 'Sternenjuwel', ZotElement.stone, ZotTrick.heal);

  final String id;
  final String label;
  final ZotElement element;
  final ZotTrick trick;
  const ZotKind(this.id, this.label, this.element, this.trick);

  static const int steps = 4, families = 25;

  // Where the groups begin
  static const int _old = 15, _third = 30, _new = 45, _newThird = 65, _star = 75;

  /// 0 = small, 1 = grown, 2 = strong, 3 = star.
  int get stage => index >= _star ? 3 : (index < _third ? index & 1 : (index >= _new && index < _newThird ? (index - _new) & 1 : 2));
  int get familyIndex => switch (index) {
        < _third => index ~/ 2,
        < _new => index - _third,
        < _newThird => _old + (index - _new) ~/ 2,
        < _star => _old + index - _newThird,
        _ => index - _star,
      };
  bool get grown => stage > 0;
  bool get top => stage == steps - 1;

  static ZotKind of(int family, int stage) => values[switch (stage) {
        3 => _star + family,
        2 => family < _old ? _third + family : _newThird + family - _old,
        _ => (family < _old ? family * 2 : _new + (family - _old) * 2) + stage,
      }];

  ZotKind get small => of(familyIndex, 0);

  /// What it grows into, itself at the end.
  ZotKind get next => top ? this : of(familyIndex, stage + 1);
  List<ZotKind> get family => [for (var s = 0; s < steps; s++) of(familyIndex, s)];

  static final List<ZotKind> smallOnes = [for (final k in values) if (!k.grown) k];

  static ZotKind? fromId(Object? id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}

enum ZotMood { normal, hurt, tired, joy, scared }

import 'package:flutter/material.dart';

/// Fire burns leaf, leaf drinks water, water puts out fire.
enum ZotElement {
  fire(Color(0xFFFF7A2F)),
  leaf(Color(0xFF58B947)),
  water(Color(0xFF35A7F0));

  final Color color;
  const ZotElement(this.color);

  ZotElement get beats => values[(index + 1) % 3];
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
  clover('Kleeblatt', 'Gewinnt doppelt so viele Beeren.');

  final String label, text;
  const ZotCharm(this.label, this.text);

  static ZotCharm? fromId(Object? id) {
    for (final c in values) {
      if (c.name == id) return c;
    }
    return null;
  }
}

/// The big ones at the end of an area. [body] lends element and strength.
enum ZotBoss {
  stump('Brummstumpf', ZotKind.moosbart, 10, 3.2, 1.05, 'Er gähnt, bevor er kräftig zuschlägt. Dann hilft ein Schild oder Tauschen. Feuer mag er gar nicht.'),
  kraken('Brüllarm', ZotKind.burgkrabbe, 20, 3.4, 1.35, 'Er hält eine Muschel vor sich. Zerbrich sie mit der Pfote und greif erst danach stark an. Blatt mag er gar nicht.'),
  volcano('Grollberg', ZotKind.glutbrocken, 27, 3.1, 1.15, 'Er wird immer röter, dann kracht es. Starke Wasser-Treffer kühlen ihn ab.');

  final String label, text;
  final ZotKind body;
  final int base;
  final double hp, power;
  const ZotBoss(this.label, this.body, this.base, this.hp, this.power, this.text);

  /// Stronger with every visit.
  int level(int wins) => base + wins.clamp(0, 4) * 4;
}

/// One figure. Every small one has a grown one right behind it. The [id] goes
/// into the save, so it never changes.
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
  quallala('quallala', 'Quallala', ZotElement.water, ZotTrick.nap);

  final String id;
  final String label;
  final ZotElement element;
  final ZotTrick trick;
  const ZotKind(this.id, this.label, this.element, this.trick);

  bool get grown => index.isOdd;
  ZotKind get small => values[index & ~1];
  ZotKind get big => values[index | 1];

  static final List<ZotKind> smallOnes = [for (final k in values) if (!k.grown) k];

  static ZotKind? fromId(Object? id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}

enum ZotMood { normal, hurt, tired, joy, scared }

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

/// One figure. Every small one has a grown one right behind it. The [id] goes
/// into the save, so it never changes.
enum ZotKind {
  loewi('loewi', 'Löwi', ZotElement.leaf),
  pusteloew('pusteloew', 'Pustelöw', ZotElement.leaf),
  erbsi('erbsi', 'Erbsi', ZotElement.leaf),
  erbsenbande('erbsenbande', 'Erbsenbande', ZotElement.leaf),
  moosel('moosel', 'Moosel', ZotElement.leaf),
  moosbart('moosbart', 'Moosbart', ZotElement.leaf),
  fackli('fackli', 'Fackli', ZotElement.fire),
  fackelfalter('fackelfalter', 'Fackelfalter', ZotElement.fire),
  pfuetzel('pfuetzel', 'Pfützel', ZotElement.water),
  regenriese('regenriese', 'Regenriese', ZotElement.water),
  russel('russel', 'Rußel', ZotElement.fire),
  rauchbaer('rauchbaer', 'Rauchbär', ZotElement.fire);

  final String id;
  final String label;
  final ZotElement element;
  const ZotKind(this.id, this.label, this.element);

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

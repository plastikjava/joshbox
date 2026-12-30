import 'gang_perks.dart';
import 'gang_types.dart';

String _number(double v) {
  final text = v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return text.replaceAll('.', ',');
}

/// What an improvement means in words, with the real numbers of the game.
String perkText(Perk perk, GuardKind kind, GuardStats before, GuardStats after) {
  final from = _number(perk.of(before)), to = _number(perk.of(after));
  final (one, many) = switch (kind) {
    GuardKind.hedgehog => ('Jeder Stachel', 'Stacheln'),
    GuardKind.octopus => ('Jeder Tropfen', 'Tintentropfen'),
    GuardKind.squirrel => ('Jede Nuss', 'Nüsse'),
    GuardKind.rat => ('Jeder Biss', 'Ballons nacheinander'),
    GuardKind.penguin => ('Der Eiswind', ''),
    GuardKind.raccoon => ('Jede Farbbombe', ''),
    GuardKind.elephant => ('Jeder Wasserstrahl', ''),
    GuardKind.owl => ('Jede Feder', ''),
    GuardKind.sheep => ('Jeder Blitz', ''),
    GuardKind.chicken => ('Jedes Ei', ''),
  };
  return switch (perk) {
    Perk.faster => 'Schneller: greift alle ${_number(after.cooldown)} statt ${_number(before.cooldown)} Sekunden an.',
    Perk.farther => 'Weiter: erreicht Ballons bis $to statt $from Felder weit weg.',
    Perk.stronger when before.damage == 0 => 'Stärker: $one tut jetzt auch weh und macht $to Schaden.',
    Perk.stronger => 'Stärker: $one macht $to statt $from Schaden.',
    Perk.pierce => 'Fliegt durch: $one trifft bis zu $to statt $from Ballons.',
    Perk.shots when kind == GuardKind.rat => 'Mehr Bisse: beißt $to $many statt nur $from.',
    Perk.shots => 'Mehr auf einmal: $to $many statt $from.',
    Perk.splash => 'Größerer Klecks: trifft alle Ballons im Umkreis von $to statt $from Feldern.',
    Perk.slow => 'Länger langsam: Ballons bleiben $to statt $from Sekunden gebremst.',
    Perk.freeze => 'Friert ein: Ballons bleiben $to Sekunden ganz stehen. Zeppeline nicht.',
    Perk.coins => 'Mehr Münzen: $one bringt $to statt $from Münzen.',
    Perk.push => 'Schiebt weiter: spült Ballons $to statt $from Felder zurück. Steinballons nur halb so weit, Zeppeline gar nicht.',
    Perk.chain => 'Springt weiter: $one trifft bis zu $to statt $from Ballons.',
    Perk.gnaw => 'Nagt stärker: $one macht an Steinballons und Zeppelinen $to statt $from Schaden.',
    Perk.hearts => 'Mehr Herzen.',
  };
}

/// Everything that is better in [after], in the order of [Perk].
List<Perk> perksBetween(GuardStats before, GuardStats after) =>
    [for (final p in Perk.values) if (p.of(after) > p.of(before) + 0.001) p];

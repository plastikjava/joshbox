import 'zot_area.dart';
import 'zot_save.dart';
import 'zot_species.dart';

enum BookChapter {
  zottel('Zottel'),
  tricks('Tricks'),
  things('Dinge'),
  places('Orte und Bosse'),
  tasks('Aufgaben');

  final String label;
  const BookChapter(this.label);
}

/// One picture in the book. It opens as soon as [id] was discovered.
class BookEntry {
  final String id, label, text;
  final Object? what; // ZotKind, ZotTrick, ZotCharm, ZotTreasure, ZotBoss or ZotArea
  const BookEntry(this.id, this.label, this.text, [this.what]);

  bool known(ZotSave s) => s.known.contains(id);
  bool isNew(ZotSave s) => s.fresh.contains(id);

  /// Met, but not a friend yet.
  bool seen(ZotSave s) => what is ZotKind && s.known.contains('seen:${(what! as ZotKind).id}');
}

const _elementNames = {ZotElement.fire: 'Feuer', ZotElement.leaf: 'Blatt', ZotElement.water: 'Wasser'};
String elementName(ZotElement e) => _elementNames[e]!;

final Map<BookChapter, List<BookEntry>> zotBook = {
  BookChapter.zottel: [for (final small in ZotKind.smallOnes) for (final k in small.family) BookEntry('zot:${k.id}', k.label, _about[k]!, k)],
  BookChapter.tricks: [
    const BookEntry('rule:thumb', 'Daumen', 'Der Daumen zeigt, was jetzt gut hilft. Grün mit Stern ist super, Gelb geht so, Rot bringt wenig.'),
    const BookEntry('rule:wheel', 'Feuer, Blatt, Wasser', 'Feuer verbrennt Blatt. Blatt trinkt Wasser. Wasser löscht Feuer.'),
    const BookEntry('rule:energy', 'Kraft-Lichter', 'Element und Trick kosten ein Licht. Jeder Hieb mit der Pfote bringt eins zurück.'),
    const BookEntry('rule:super', 'Super-Angriff', 'Große Zottel laden sich im Kampf auf. Ist der Kreis voll, kommt der stärkste Angriff.'),
    for (final t in ZotTrick.values) BookEntry('trick:${t.name}', t.label, t.text, t),
  ],
  BookChapter.things: [
    const BookEntry('thing:berry', 'Beere', 'Beeren machen Zottel stärker. Sie wachsen am Weg und in Büschen.'),
    const BookEntry('thing:apple', 'Apfel', 'Ein Apfel heilt ein Zottel, im Kampf und unterwegs. Äpfel fallen von den Bäumen. Neun passen in die Tasche, mit dem Apfelsack 15.'),
    const BookEntry('thing:flower', 'Herzblume', 'Sie macht alle Zottel wieder fit. Danach schläft sie eine Weile.'),
    const BookEntry('thing:camp', 'Lagerfeuer', 'Hier werden alle Zottel wieder fit, so oft du willst.'),
    const BookEntry('thing:bubble', 'Seifenblase', 'Damit fängst du müde Zottel. Je größer und grüner der Ring, desto besser klappt es.'),
    const BookEntry('thing:star', 'Stern', 'Fängst du ein Zottel noch einmal, bekommt es einen Stern und wird stärker. Fünf sind möglich.'),
    const BookEntry('thing:chest', 'Schatzkiste', 'In jeder Kiste liegt ein Glücksbringer. Beim Füttern kannst du ihn einem Zottel geben.'),
    const BookEntry('thing:dig', 'Kreuz am Boden', 'Hier glitzert die Erde. Lauf hin und grab aus, was darunter liegt.'),
    const BookEntry('thing:puzzle', 'Rätselstein', 'Tippe ihn an und löse das kleine Rätsel. Du kannst es so oft versuchen, wie du willst.'),
    const BookEntry('thing:gate', 'Versperrtes Versteck', 'Das Zeichen zeigt, wer helfen kann: Feuer verbrennt Dornen, Wasser löscht Flammen, Blatt hebt Steine weg.'),
    const BookEntry('thing:glitter', 'Glitzern', 'Es taucht immer wieder woanders auf. Wer schnell hinläuft, bekommt Beeren.'),
    for (final c in ZotCharm.values) BookEntry('charm:${c.name}', c.label, c.text, c),
    for (final t in ZotTreasure.values) BookEntry('treasure:${t.name}', t.label, t.text, t),
  ],
  BookChapter.places: [
    for (final a in ZotArea.all) ...[
      BookEntry('area:${a.id}', a.label, a.text, a),
      BookEntry('boss:${a.guard.name}', a.guard.label, a.guard.text, a.guard),
      BookEntry('area:${ZotArea.caves[a.index].id}', ZotArea.caves[a.index].label, ZotArea.caves[a.index].text, ZotArea.caves[a.index]),
    ],
  ],
};

const _about = {
  ZotKind.loewi: 'Sein Fell ist eine Löwenzahn-Blüte. Er brüllt sehr leise.',
  ZotKind.pusteloew: 'Wenn er niest, fliegen überall Pusteblumen herum.',
  ZotKind.erbsi: 'Schaukelt gern in der Schote und schläft dabei ein.',
  ZotKind.erbsenbande: 'Drei Freunde in einer Schote. Einer von ihnen kichert immer.',
  ZotKind.moosel: 'Weich wie ein Kissen. Käfer machen gern Pause auf ihm.',
  ZotKind.moosbart: 'In seinem langen Moosbart findet er jeden Tag etwas Neues.',
  ZotKind.fackli: 'Leuchtet nachts und verläuft sich trotzdem.',
  ZotKind.fackelfalter: 'Seine Flügel glühen. Er wärmt kalte Nasen.',
  ZotKind.pfuetzel: 'Springt in jede Pfütze, auch in sich selbst.',
  ZotKind.regenriese: 'Bringt Regen mit und immer auch einen Regenbogen.',
  ZotKind.russel: 'Klettert durch jeden Schornstein und wird nie sauber.',
  ZotKind.rauchbaer: 'Sein Schnarchen macht kleine Rauchwolken.',
  ZotKind.blubbi: 'Wohnt in einer Luftblase. Beim Lachen wird er kugelrund.',
  ZotKind.blubberwal: 'Spritzt so hoch, dass die Möwen duschen können.',
  ZotKind.eimerich: 'Hat seinen Sandeimer immer dabei und teilt ihn nicht gern.',
  ZotKind.burgkrabbe: 'Trägt eine ganze Sandburg. Bei Flut baut sie eine neue.',
  ZotKind.quietschi: 'Guckt böse, aber quietscht, wenn man es drückt.',
  ZotKind.kaeptn: 'Fährt über alle Meere. Am liebsten in der Badewanne.',
  ZotKind.ananasel: 'Riecht süß und bleibt stehen, wenn es keine Lust hat.',
  ZotKind.ananashorn: 'Sein Panzer ist stachelig, sein Herz ist weich.',
  ZotKind.poppel: 'Ist sehr nervös. Gleich macht es Popp!',
  ZotKind.popcorno: 'Groß, luftig und knusprig. Es riecht nach Kino.',
  ZotKind.glimmi: 'Wird warm, wenn man es lobt.',
  ZotKind.glutbrocken: 'Stark wie ein Fels. In seinem Bauch brennt ein Feuer.',
  ZotKind.zuendli: 'Trägt Zweige, die zehnmal so groß sind, und zündet Laternen an.',
  ZotKind.flammeise: 'Die Königin der Ameisen. Ihre Krone geht nie aus.',
  ZotKind.radi: 'Friert immer, sogar neben der Lava. Zum Glück hat es einen Schal.',
  ZotKind.radieska: 'Tanzt den ganzen Tag. Ihr Blätterrock raschelt im Takt.',
  ZotKind.qualli: 'Badet am liebsten in heißen Quellen.',
  ZotKind.quallala: 'Singt so schön, dass alle einschlafen.',
  ZotKind.sturmloewe: 'Er fliegt mit dem Wind. Wenn er brüllt, wackeln die Bäume.',
  ZotKind.erbsenkoenig: 'Regiert das Gemüsebeet. Jeden Tag gibt es Erbsensuppe.',
  ZotKind.waldfuerst: 'Auf seinem Geweih wachsen Blätter. Alle Tiere hören auf ihn.',
  ZotKind.sonnenfalter: 'Bringt die Sonne mit, sogar mitten in der Nacht.',
  ZotKind.wolkenkoenig: 'Er macht das Wetter. Heute mag er Regenbogen.',
  ZotKind.vulkanbaer: 'In ihm brodelt ein Vulkan. Marshmallows grillt er mit dem Schwanz.',
  ZotKind.himmelswal: 'Schwimmt nachts zwischen den Sternen und zählt sie.',
  ZotKind.schlosskrabbe: 'In ihrem Schloss ist immer noch ein Zimmer frei.',
  ZotKind.admiral: 'Alle Badeenten der Welt hören auf ihr Quietschen.',
  ZotKind.goldhorn: 'Ganz aus Gold. Trotzdem riecht es noch nach Ananas.',
  ZotKind.popcornado: 'Ein Wirbelsturm aus Popcorn. Süß oder salzig, je nach Laune.',
  ZotKind.glutgigant: 'Groß wie ein Berg. Er passt auf die Kleinen auf.',
  ZotKind.feuerkaiserin: 'Mit ihren Flügeln aus Feuer fliegt sie höher als alle Funken.',
  ZotKind.primaradi: 'Der Star der Insel. Beim letzten Tanz regnet es Blüten.',
  ZotKind.quallissima: 'Wenn sie singt, tanzen die Lichter am Himmel mit.',
};

import 'breaker_types.dart';

/// Legend for 11-column level layout strings:
/// '.' = empty
/// '1'..'5' = normal brick (color index 0..4)
/// 'A' = armored brick (2 HP)
/// 'B' = heavy armored brick (3 HP)
/// 'T' = TNT explosion brick (3x3)
/// 'M' = indestructible metal block
/// '?' = mystery brick (guaranteed power-up)
/// 'V' = moving brick
class BreakerLevels {
  static final List<BreakerLevel> all = List.unmodifiable(_buildLevels());

  static List<BreakerLevel> _buildLevels() => [
        // 1: Rainbow Welcome
        const BreakerLevel(
          number: 1,
          title: 'Neon Start',
          starThresholds: [600, 1100, 1600],
          layout: [
            '.1111?1111.',
            '.222222222.',
            '.3333T3333.',
          ],
        ),
        // 2: Smiley
        const BreakerLevel(
          number: 2,
          title: 'Smiley',
          starThresholds: [800, 1400, 2000],
          layout: [
            '..3333333..',
            '.3.4...4.3.',
            '.3...2...3.',
            '.3.1...1.3.',
            '.3..111..3.',
            '..333?333..',
          ],
        ),
        // 3: Heart
        const BreakerLevel(
          number: 3,
          title: 'Herz',
          starThresholds: [900, 1500, 2200],
          layout: [
            '..11...11..',
            '.1111.1111.',
            '.11?1T1?11.',
            '..1111111..',
            '...11111...',
            '....111....',
          ],
        ),
        // 4: First Armor & TNT
        const BreakerLevel(
          number: 4,
          title: 'Kettenreaktion',
          starThresholds: [1100, 1800, 2600],
          layout: [
            'AAA22T22AAA',
            '222.T?T.222',
            '33333333333',
            '.44..M..44.',
          ],
        ),
        // 5: BOSS 1
        const BreakerLevel(
          number: 5,
          title: 'Boss: Robo-1',
          isBoss: true,
          bossHp: 14,
          starThresholds: [1500, 2400, 3400],
          layout: [
            '...........',
            '...........',
            '...........',
            '..2?2.2?2..',
            '.111T.T111.',
          ],
        ),
        // 6: Rocket
        const BreakerLevel(
          number: 6,
          title: 'Rakete',
          starThresholds: [1100, 1900, 2700],
          layout: [
            '.....1.....',
            '....111....',
            '....4?4....',
            '...44444...',
            '...3T3T3...',
            '..2222222..',
            '.2...5...2.',
          ],
        ),
        // 7: Castle
        const BreakerLevel(
          number: 7,
          title: 'Burg',
          starThresholds: [1300, 2100, 3000],
          layout: [
            'A.A.A.A.A.A',
            'AAAAAAAAAAA',
            '.222?T?222.',
            '.2M2...2M2.',
            '.333333333.',
          ],
        ),
        // 8: Diamond
        const BreakerLevel(
          number: 8,
          title: 'Diamant',
          starThresholds: [1200, 2000, 2900],
          layout: [
            '.....4.....',
            '....444....',
            '...4A?A4...',
            '..4ATBTA4..',
            '...4A?A4...',
            '....444....',
            '.....4.....',
          ],
        ),
        // 9: Moving Guards
        const BreakerLevel(
          number: 9,
          title: 'Gleiter',
          starThresholds: [1400, 2300, 3200],
          layout: [
            '.1111?1111.',
            '.2T22222T2.',
            '..V..V..V..',
            '.333AAA333.',
            '.444...444.',
          ],
        ),
        // 10: BOSS 2
        const BreakerLevel(
          number: 10,
          title: 'Boss: Blitz-Bot',
          isBoss: true,
          bossHp: 18,
          starThresholds: [1800, 2800, 3900],
          layout: [
            '...........',
            '...........',
            '...........',
            '.M.A?T?A.M.',
            '..222.222..',
          ],
        ),
        // 11..14
        const BreakerLevel(
          number: 11,
          title: 'Schachbrett',
          starThresholds: [1400, 2300, 3300],
          layout: [
            '1.2.3.4.5.1',
            '.A.T.?.T.A.',
            '2.3.4.5.1.2',
            '.5.4.3.2.1.',
            '1.1.?.?.1.1',
          ],
        ),
        const BreakerLevel(
          number: 12,
          title: 'Pfeile',
          starThresholds: [1500, 2400, 3400],
          layout: [
            '..4.....4..',
            '.444...444.',
            '44?44T44?44',
            '..A.....A..',
            '..2222222..',
            '...33T33...',
          ],
        ),
        const BreakerLevel(
          number: 13,
          title: 'Tresor',
          starThresholds: [1600, 2600, 3600],
          layout: [
            '.MMMMMMMMM.',
            '.M?TTTTT?M.',
            '.M.BBBBB.M.',
            '..2222222..',
            '..V..V..V..',
          ],
        ),
        const BreakerLevel(
          number: 14,
          title: 'Sterne',
          starThresholds: [1500, 2500, 3500],
          layout: [
            '..3..3..3..',
            '.333.3.333.',
            '..3..3..3..',
            '.AAA?T?AAA.',
            '11111111111',
          ],
        ),
        // 15: BOSS 3
        const BreakerLevel(
          number: 15,
          title: 'Boss: Mega-Core',
          isBoss: true,
          bossHp: 22,
          starThresholds: [2100, 3200, 4400],
          layout: [
            '...........',
            '...........',
            '...........',
            '..A.T?T.A..',
            '.M.22.22.M.',
          ],
        ),
        // 16..19
        const BreakerLevel(
          number: 16,
          title: 'Doppel-Welle',
          starThresholds: [1700, 2700, 3800],
          layout: [
            '11.22.33.44',
            '.11.22.33.4',
            'AA.T?.?T.AA',
            '..V..V..V..',
            '5555BBB5555',
          ],
        ),
        const BreakerLevel(
          number: 17,
          title: 'Labyrinth',
          starThresholds: [1800, 2900, 4000],
          layout: [
            'M.BBBBBBB.M',
            'M.B.?T?.B.M',
            'M.2222222.M',
            '..333.333..',
            '.T..V.V..T.',
          ],
        ),
        const BreakerLevel(
          number: 18,
          title: 'TNT-Party',
          starThresholds: [1900, 3000, 4200],
          layout: [
            'T1T2T3T4T5T',
            '.A.A.?.A.A.',
            'T5T4T3T2T1T',
            '.B.B.?.B.B.',
          ],
        ),
        const BreakerLevel(
          number: 19,
          title: 'Cyber-Tor',
          starThresholds: [1900, 3100, 4300],
          layout: [
            'MMMMMMMMMMM',
            '..AAA?AAA..',
            '.22.TTT.22.',
            '.33.BBB.33.',
            '..V..V..V..',
          ],
        ),
        // 20: BOSS 4
        const BreakerLevel(
          number: 20,
          title: 'Boss: Titan',
          isBoss: true,
          bossHp: 26,
          starThresholds: [2400, 3600, 5000],
          layout: [
            '...........',
            '...........',
            '...........',
            '.T.BB?BB.T.',
            '.M.1.3.1.M.',
          ],
        ),
        // 21..24
        const BreakerLevel(
          number: 21,
          title: 'Pyramide',
          starThresholds: [2000, 3200, 4500],
          layout: [
            '.....B.....',
            '....B?B....',
            '...BTATB...',
            '..BA111AB..',
            '.B222?222B.',
            '33333333333',
          ],
        ),
        const BreakerLevel(
          number: 22,
          title: 'Neon-Stadt',
          starThresholds: [2100, 3300, 4600],
          layout: [
            'A.BB.A.BB.A',
            'A.B?.T.?B.A',
            '2.33.4.33.2',
            'M.V..M..V.M',
            '11111?11111',
          ],
        ),
        const BreakerLevel(
          number: 23,
          title: 'Laser-Show',
          starThresholds: [2200, 3400, 4700],
          layout: [
            '?.?.?.?.?.?',
            'BBBBTBTBBBB',
            '.A.A.A.A.A.',
            '11111111111',
            '..V.V.V.V..',
          ],
        ),
        const BreakerLevel(
          number: 24,
          title: 'Festung',
          starThresholds: [2300, 3600, 4900],
          layout: [
            'MMBB?T?BBMM',
            'M.AAAAAA..M',
            '..TTTTTTT..',
            '.B2222222B.',
            '..V..V..V..',
          ],
        ),
        // 25: FINAL BOSS
        const BreakerLevel(
          number: 25,
          title: 'End-Boss: Omega',
          isBoss: true,
          bossHp: 32,
          starThresholds: [2800, 4200, 5800],
          layout: [
            '...........',
            '...........',
            '...........',
            '.?T.BBB.T?.',
            '.M.A.?.A.M.',
          ],
        ),
      ];
}

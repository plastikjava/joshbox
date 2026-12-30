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
        // 25: BOSS 5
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
        // 26
        const BreakerLevel(
          number: 26,
          title: 'Ufo',
          starThresholds: [2100, 3600, 4700],
          layout: [
            '....222....',
            '...22222...',
            '..2?222?2..',
            '.AAAAAAAAA.',
            '..4.4T4.4..',
            '...V...V...',
          ],
        ),
        // 27
        const BreakerLevel(
          number: 27,
          title: 'Krone',
          starThresholds: [2900, 4900, 6200],
          layout: [
            '4...4.4...4',
            '44.44?44.44',
            '44444444444',
            '4T4A4T4A4T4',
            '.111111111.',
            '..A.....A..',
          ],
        ),
        // 28
        const BreakerLevel(
          number: 28,
          title: 'Fisch',
          starThresholds: [2700, 4600, 5900],
          layout: [
            '...2222....',
            '..222222..2',
            '.2?2222T222',
            '.2222222222',
            '..222T22..2',
            '...2222....',
            '.V.......V.',
          ],
        ),
        // 29
        const BreakerLevel(
          number: 29,
          title: 'Pilz',
          starThresholds: [2500, 4300, 5600],
          layout: [
            '...11111...',
            '..1131311..',
            '.113111311.',
            '.111T1T111.',
            '...A?.?A...',
            '...AAAAA...',
          ],
        ),
        // 30: BOSS
        const BreakerLevel(
          number: 30,
          title: 'Boss: Krabbo',
          isBoss: true,
          bossHp: 32,
          bossShots: 2,
          starThresholds: [3000, 4400, 6000],
          layout: [
            '...........',
            '...........',
            '...........',
            '.A.?T.T?.A.',
            '..333.333..',
          ],
        ),
        // 31
        const BreakerLevel(
          number: 31,
          title: 'Schmetterling',
          starThresholds: [2700, 4500, 5800],
          layout: [
            '.55.....55.',
            '5555.A.5555',
            '55?55T55?55',
            '.55T.A.T55.',
            '.5555.5555.',
            '..55...55..',
          ],
        ),
        // 32
        const BreakerLevel(
          number: 32,
          title: 'Rennauto',
          starThresholds: [2600, 4300, 5600],
          layout: [
            '...1111....',
            '..1?1.1?1..',
            '.1111T11111',
            '11111111111',
            '.AA.....AA.',
            '.AA.....AA.',
          ],
        ),
        // 33
        const BreakerLevel(
          number: 33,
          title: 'Blume',
          starThresholds: [2400, 4100, 5400],
          layout: [
            '...11.11...',
            '..111.111..',
            '...1T4T1...',
            '..111?111..',
            '...11311...',
            '.33..3..33.',
            '..333B333..',
          ],
        ),
        // 34
        const BreakerLevel(
          number: 34,
          title: 'Geist',
          starThresholds: [2600, 4400, 5700],
          layout: [
            '...22222...',
            '..2222222..',
            '..2A.2.A2..',
            '..222?222..',
            '..2T222T2..',
            '..2222222..',
            '..2.2.2.2..',
          ],
        ),
        // 35: BOSS
        const BreakerLevel(
          number: 35,
          title: 'Boss: Frost-Bot',
          isBoss: true,
          bossHp: 34,
          bossShots: 2,
          starThresholds: [3100, 4700, 6300],
          layout: [
            '...........',
            '...........',
            '...........',
            '.M.2?2?2.M.',
            '.2A2T.T2A2.',
          ],
        ),
        // 36
        const BreakerLevel(
          number: 36,
          title: 'Krebs',
          starThresholds: [2500, 4200, 5500],
          layout: [
            '1.1.....1.1',
            '.11.....11.',
            '..1111111..',
            '.11?1T1?11.',
            '1.1111111.1',
            '1..A...A..1',
            '..V..V..V..',
          ],
        ),
        // 37
        const BreakerLevel(
          number: 37,
          title: 'Haus',
          starThresholds: [2900, 4900, 6200],
          layout: [
            '.....1.....',
            '...11111...',
            '..1111111..',
            '.111T?T111.',
            '.3A33333A3.',
            '.333.B.333.',
            '.333.B.333.',
          ],
        ),
        // 38
        const BreakerLevel(
          number: 38,
          title: 'Anker',
          starThresholds: [2200, 3800, 4900],
          layout: [
            '....444....',
            '....4?4....',
            '.....A.....',
            '..AAAAAAA..',
            '.....A.....',
            '2.T..A..T.2',
            '.222.A.222.',
            '...22222...',
          ],
        ),
        // 39
        const BreakerLevel(
          number: 39,
          title: 'Drache',
          starThresholds: [2300, 3900, 5100],
          layout: [
            '3......33..',
            '33....3?33.',
            '.33..33333.',
            '..3333T3...',
            '...3T333...',
            '..33.33.33.',
            '.1.V...V.1.',
          ],
        ),
        // 40: BOSS
        const BreakerLevel(
          number: 40,
          title: 'Boss: Gold-Koloss',
          isBoss: true,
          bossHp: 36,
          bossShots: 3,
          starThresholds: [3300, 4900, 6500],
          layout: [
            '...........',
            '...........',
            '...........',
            '.T.4?A?4.T.',
            '..44.B.44..',
          ],
        ),
        // 41
        const BreakerLevel(
          number: 41,
          title: 'Roboter',
          starThresholds: [3100, 5300, 6700],
          layout: [
            '...A...A...',
            '..AAAAAAA..',
            '..A2AAA2A..',
            '..AAA?AAA..',
            '.5.TBBBT.5.',
            '.5.BBBBB.5.',
            '...3...3...',
          ],
        ),
        // 42
        const BreakerLevel(
          number: 42,
          title: 'Kaktus',
          starThresholds: [2400, 4100, 5300],
          layout: [
            '.....3.....',
            '.3..333....',
            '.3..3T3..3.',
            '.33.333..3.',
            '..33333.33.',
            '....3?333..',
            '....3T3....',
            '.44444444..',
          ],
        ),
        // 43
        const BreakerLevel(
          number: 43,
          title: 'Schnecke',
          starThresholds: [3300, 5600, 7100],
          layout: [
            '..55555....',
            '.5AAAAA5...',
            '.5A?T?A5.2.',
            '.5AATAA5.22',
            '.55AAA55222',
            '.22222222..',
            '..V..V..V..',
          ],
        ),
        // 44
        const BreakerLevel(
          number: 44,
          title: 'Invasion',
          starThresholds: [2900, 4900, 6300],
          layout: [
            '..3.....3..',
            '...3...3...',
            '..3333333..',
            '.33T333T33.',
            '33333?33333',
            '3.3333333.3',
            '3.3.....3.3',
            '...33.33...',
          ],
        ),
        // 45: BOSS
        const BreakerLevel(
          number: 45,
          title: 'Boss: Schatten',
          isBoss: true,
          bossHp: 38,
          bossShots: 3,
          starThresholds: [3400, 5100, 6800],
          layout: [
            '...........',
            '...........',
            '...........',
            '.?A.BTB.A?.',
            '.M.5.5.5.M.',
          ],
        ),
        // 46
        const BreakerLevel(
          number: 46,
          title: 'Katze',
          starThresholds: [3200, 5500, 7000],
          layout: [
            '.4.......4.',
            '.44.....44.',
            '.444444444.',
            '.4A44444A4.',
            '.444T1T444.',
            '.44?444?44.',
            '..4444444..',
            '..V.V.V.V..',
          ],
        ),
        // 47
        const BreakerLevel(
          number: 47,
          title: 'Schatztruhe',
          starThresholds: [4300, 7400, 9200],
          layout: [
            '..BBBBBBB..',
            '.B4444444B.',
            '.BBBB?BBBB.',
            '.B44T4T44B.',
            '.B4?444?4B.',
            '.BBBBBBBBB.',
          ],
        ),
        // 48
        const BreakerLevel(
          number: 48,
          title: 'Vulkan',
          starThresholds: [3100, 5200, 6600],
          layout: [
            '..1.T.1.T..',
            '....1T1....',
            '...A1?1A...',
            '..AA1T1AA..',
            '.AAA111AAA.',
            'AAAAA1AAAAA',
            '.V..V.V..V.',
          ],
        ),
        // 49
        const BreakerLevel(
          number: 49,
          title: 'Galaxie',
          starThresholds: [2700, 4500, 5800],
          layout: [
            '5.T.555.T.5',
            '..55...55..',
            '.5?.444.?5.',
            '.5.44B44.5.',
            '.5?.444.?5.',
            '..55...55..',
            '5.T.555.T.5',
          ],
        ),
        // 50: BOSS
        const BreakerLevel(
          number: 50,
          title: 'Super-Boss: Neon-König',
          isBoss: true,
          bossHp: 42,
          bossShots: 3,
          starThresholds: [3700, 5500, 7200],
          layout: [
            '...........',
            '...........',
            '...........',
            '.?B.T4T.B?.',
            '.M.A.4.A.M.',
          ],
        ),
      ];
}

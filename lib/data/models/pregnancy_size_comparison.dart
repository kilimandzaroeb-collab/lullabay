/// Obrazowe porównanie wielkości na dany tydzień ciąży.
///
/// To przybliżona analogia, nie pomiar medyczny. Porównania opracowano na
/// podstawie zestawienia Alabama Cooperative Extension System (EFNEP):
/// https://www.aces.edu/blog/topics/efnep/from-seed-to-melon/
class PregnancySizeComparison {
  final int week;
  final String item;
  final String emoji;

  const PregnancySizeComparison({
    required this.week,
    required this.item,
    required this.emoji,
  });

  static const Map<int, PregnancySizeComparison> _byWeek = {
    4: PregnancySizeComparison(week: 4, item: 'nasionko kiwi', emoji: '🥝'),
    5: PregnancySizeComparison(week: 5, item: 'nasionko jabłka', emoji: '🍎'),
    6: PregnancySizeComparison(week: 6, item: 'groszek', emoji: '🫛'),
    7: PregnancySizeComparison(week: 7, item: 'borówka', emoji: '🫐'),
    8: PregnancySizeComparison(week: 8, item: 'winogrono', emoji: '🍇'),
    9: PregnancySizeComparison(week: 9, item: 'figa', emoji: '🟣'),
    10: PregnancySizeComparison(week: 10, item: 'truskawka', emoji: '🍓'),
    11: PregnancySizeComparison(week: 11, item: 'limonka', emoji: '🍋'),
    12: PregnancySizeComparison(week: 12, item: 'mała marchewka', emoji: '🥕'),
    13: PregnancySizeComparison(week: 13, item: 'cytryna', emoji: '🍋'),
    14: PregnancySizeComparison(week: 14, item: 'brzoskwinia', emoji: '🍑'),
    15: PregnancySizeComparison(week: 15, item: 'jabłko', emoji: '🍎'),
    16: PregnancySizeComparison(week: 16, item: 'awokado', emoji: '🥑'),
    17: PregnancySizeComparison(week: 17, item: 'pomidor', emoji: '🍅'),
    18: PregnancySizeComparison(week: 18, item: 'papryka', emoji: '🫑'),
    19: PregnancySizeComparison(week: 19, item: 'mango', emoji: '🥭'),
    20: PregnancySizeComparison(week: 20, item: 'batat', emoji: '🍠'),
    21: PregnancySizeComparison(week: 21, item: 'granat', emoji: '🔴'),
    22: PregnancySizeComparison(week: 22, item: 'marchew', emoji: '🥕'),
    23: PregnancySizeComparison(week: 23, item: 'żółta dynia', emoji: '🎃'),
    24: PregnancySizeComparison(week: 24, item: 'kolba kukurydzy', emoji: '🌽'),
    25: PregnancySizeComparison(week: 25, item: 'brukiew', emoji: '🥔'),
    26: PregnancySizeComparison(week: 26, item: 'główka sałaty', emoji: '🥬'),
    27: PregnancySizeComparison(week: 27, item: 'dynia żołędziowa', emoji: '🎃'),
    28: PregnancySizeComparison(week: 28, item: 'kalafior', emoji: '🥦'),
    29: PregnancySizeComparison(week: 29, item: 'bakłażan', emoji: '🍆'),
    30: PregnancySizeComparison(week: 30, item: 'kokos', emoji: '🥥'),
    31: PregnancySizeComparison(week: 31, item: 'kapusta', emoji: '🥬'),
    32: PregnancySizeComparison(week: 32, item: 'ananas', emoji: '🍍'),
    33: PregnancySizeComparison(week: 33, item: 'papaja', emoji: '🍈'),
    34: PregnancySizeComparison(week: 34, item: 'dynia piżmowa', emoji: '🎃'),
    35: PregnancySizeComparison(week: 35, item: 'melon kantalupa', emoji: '🍈'),
    36: PregnancySizeComparison(week: 36, item: 'por', emoji: '🥬'),
    37: PregnancySizeComparison(week: 37, item: 'melon miodowy', emoji: '🍈'),
    38: PregnancySizeComparison(week: 38, item: 'melon', emoji: '🍈'),
    39: PregnancySizeComparison(week: 39, item: 'dynia', emoji: '🎃'),
    40: PregnancySizeComparison(week: 40, item: 'arbuz', emoji: '🍉'),
  };

  static const sourceLabel =
      'Alabama Cooperative Extension System (EFNEP), „Moms to Be: From Seed to Melon”';

  static PregnancySizeComparison? forWeek(int week) {
    if (week < 4) return null;
    return _byWeek[week.clamp(4, 40).toInt()];
  }
}

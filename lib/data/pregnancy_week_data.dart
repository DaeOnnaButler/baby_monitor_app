import '../models/pregnancy_week.dart';

class PregnancyWeekData {
  // ---------------------------------------------
  // Weekly size comparisons and illustrations
  // ---------------------------------------------

  static const Map<int, (String, String)> _sizes = {
    0: ('Beginning of the journey', '🌙'),
    1: ('A new beginning', '✨'),
    2: ('Preparing for conception', '🌸'),
    3: ('Early development', '💫'),
    4: ('Pinhead', '📍'),
    5: ('Grain of coarse salt', '🧂'),
    6: ('Lentil', '🫘'),
    7: ('Blueberry', '🫐'),
    8: ('Small dice', '🎲'),
    9: ('Cherry', '🍒'),
    10: ('Strawberry', '🍓'),
    11: ('Ping-pong ball', '🏓'),
    12: ('Small egg', '🥚'),
    13: ('Kiwi', '🥝'),
    14: ('Credit card', '💳'),
    15: ('Large apple', '🍎'),
    16: ('Avocado', '🥑'),
    17: ('Long crayon', '🖍️'),
    18: ('Ballpoint pen', '🖊️'),
    19: ('Large mango', '🥭'),
    20: ('Large banana', '🍌'),
    21: ('Long carrot', '🥕'),
    22: ('American football', '🏈'),
    23: ('Small bowling pin', '🎳'),
    24: ('30 cm ruler', '📏'),
    25: ('Long cucumber', '🥒'),
    26: ('35 cm ukulele neck', '🎵'),
    27: ('Large ear of corn with husk', '🌽'),
    28: ('Long eggplant', '🍆'),
    29: ('Long butternut squash', '🎃'),
    30: ('Laptop width', '💻'),
    31: ('Medium teddy bear', '🧸'),
    32: ('Bunch of celery', '🥬'),
    33: ('Pineapple with crown', '🍍'),
    34: ('Mini skateboard', '🛹'),
    35: ('Short baguette', '🥖'),
    36: ('Cut sunflower stem', '🌻'),
    37: ('Small ukulele', '🎸'),
    38: ('Small pillow length', '🛏️'),
    39: ('Large watermelon', '🍉'),
    40: ('Typical newborn length', '👶'),
    41: ('Waiting for your little one', '🧦'),
    42: ('Your unique journey', '🤍'),
  };

  // ---------------------------------------------
  // Retrieve weekly pregnancy information
  // ---------------------------------------------

  static PregnancyWeek getWeek(int week) {
    final safeWeek = week.clamp(0, 42).toInt();
    final size = _sizes[safeWeek];

    return PregnancyWeek(
      week: safeWeek,
      sizeComparison: size?.$1 ?? 'Not available',
      illustration: size?.$2 ?? '🤍',
      babyDevelopment: _development(safeWeek),
      maternalChanges: _maternalChanges(safeWeek),
      wellnessTip: _wellnessTip(safeWeek),
    );
  }

  // ---------------------------------------------
  // General fetal development information
  // ---------------------------------------------

  static String _development(int week) {
    if (week < 3) {
      return 'Pregnancy dating usually begins before conception.';
    }

    if (week < 5) {
      return 'This is an early stage of embryonic development.';
    }

    if (week < 9) {
      return 'Early organ development is underway. '
          'The nervous system and limbs are beginning to form.';
    }

    if (week < 14) {
      return 'Body structures continue developing, '
          'and early movements become possible.';
    }

    if (week < 20) {
      return 'The fetus continues growing, with increasingly '
          'coordinated movement.';
    }

    if (week < 28) {
      return 'The senses and organs continue developing, '
          'along with movement and growth.';
    }

    if (week < 37) {
      return 'The brain and lungs continue maturing while '
          'body weight increases.';
    }

    if (week <= 40) {
      return 'Development and preparation for birth continue.';
    }

    return 'This stage is beyond the estimated due date. '
        'Follow your healthcare provider’s guidance.';
  }

  // ---------------------------------------------
  // General maternal changes
  // ---------------------------------------------

  static String _maternalChanges(int week) {
    if (week < 4) {
      return 'You may not notice pregnancy-related changes yet.';
    }

    if (week < 14) {
      return 'Hormonal changes may contribute to nausea, '
          'fatigue, or breast tenderness.';
    }

    if (week < 28) {
      return 'Your body continues adapting to pregnancy. '
          'You may begin noticing fetal movement.';
    }

    if (week <= 40) {
      return 'Physical discomfort and changes in sleep '
          'may become more noticeable.';
    }

    return 'Your healthcare provider can guide your care '
        'after your estimated due date.';
  }

  // ---------------------------------------------
  // General wellness suggestions
  // ---------------------------------------------

  static String _wellnessTip(int week) {
    if (week < 14) {
      return 'Keep track of questions you would like to ask '
          'your prenatal care provider.';
    }

    if (week < 28) {
      return 'Use your daily log to reflect on how you '
          'have been feeling.';
    }

    if (week < 37) {
      return 'Consider discussing your birth preferences '
          'and support needs with your care team.';
    }

    return 'Keep your healthcare provider’s contact '
        'information easily accessible.';
  }
}

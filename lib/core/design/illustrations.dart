/// Small, optimized watercolor illustrations used across the mobile UI.
/// Keep these paths centralized so screens share one coherent art direction.
class LullabayIllustrations {
  const LullabayIllustrations._();

  static const caregiverBaby = 'assets/images/watercolor_caregiver_baby.webp';
  static const playBlocks = 'assets/images/watercolor_play_blocks.webp';
  static const stagePath = 'assets/images/watercolor_stage_path.webp';
  static const sleepBaby = 'assets/images/watercolor_sleep_baby.webp';
  static const seedling = 'assets/images/watercolor_seedling.webp';
  static const pregnancy = 'assets/images/watercolor_pregnancy.webp';
  static const openBook = 'assets/images/watercolor_open_book.webp';

  static String forModule(String moduleId) => switch (moduleId) {
        'nutrition' => caregiverBaby,
        'development' || 'play' => playBlocks,
        'sleep' => sleepBaby,
        'pregnancy' => pregnancy,
        'parenting' => seedling,
        _ => openBook,
      };
}

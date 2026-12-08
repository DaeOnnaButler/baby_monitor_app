enum WellnessCategory {
  emotional,
  sleep,
  physical,
  nutrition,
  pregnancy,
  journal,
  appointments,
}

extension WellnessCategoryExtension on WellnessCategory {
  String get title {
    switch (this) {
      case WellnessCategory.emotional:
        return 'Emotional wellness';

      case WellnessCategory.sleep:
        return 'Sleep & rest';

      case WellnessCategory.physical:
        return 'Physical wellness';

      case WellnessCategory.nutrition:
        return 'Nutrition & hydration';

      case WellnessCategory.pregnancy:
        return 'Pregnancy observations';

      case WellnessCategory.journal:
        return 'Personal journal';

      case WellnessCategory.appointments:
        return 'Appointments';
    }
  }

  String get description {
    switch (this) {
      case WellnessCategory.emotional:
        return 'Mood, stress and anxiety';

      case WellnessCategory.sleep:
        return 'Sleep quality, rest and energy';

      case WellnessCategory.physical:
        return 'Symptoms, discomfort and activity';

      case WellnessCategory.nutrition:
        return 'Water intake, appetite and nutrition';

      case WellnessCategory.pregnancy:
        return 'Personal pregnancy and movement observations';

      case WellnessCategory.journal:
        return 'Thoughts, experiences and reflections';

      case WellnessCategory.appointments:
        return 'Appointment notes and provider questions';
    }
  }

  String get emoji {
    switch (this) {
      case WellnessCategory.emotional:
        return '💜';

      case WellnessCategory.sleep:
        return '🌙';

      case WellnessCategory.physical:
        return '🌿';

      case WellnessCategory.nutrition:
        return '💧';

      case WellnessCategory.pregnancy:
        return '🤰';

      case WellnessCategory.journal:
        return '📖';

      case WellnessCategory.appointments:
        return '🩺';
    }
  }

  bool get isPregnancySpecific => this == WellnessCategory.pregnancy;
}

import 'package:flutter/material.dart';

import '../../models/wellness_category.dart';

class WellnessCategoryCard extends StatelessWidget {
  final WellnessCategory category;
  final VoidCallback onTap;

  const WellnessCategoryCard({
    super.key,
    required this.category,
    required this.onTap,
  });

  Color _categoryColor(ColorScheme colors) {
    switch (category) {
      case WellnessCategory.emotional:
        return colors.primaryContainer;

      case WellnessCategory.sleep:
        return colors.secondaryContainer;

      case WellnessCategory.physical:
        return colors.tertiaryContainer;

      case WellnessCategory.nutrition:
        return colors.tertiaryContainer;

      case WellnessCategory.pregnancy:
        return colors.primaryContainer;

      case WellnessCategory.journal:
        return colors.secondaryContainer;

      case WellnessCategory.appointments:
        return colors.surfaceContainerHighest;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      child: Material(
        color: _categoryColor(theme.colorScheme),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: Text(
                    category.emoji,
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  category.title,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  category.description,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Add entry',
                      style: theme.textTheme.labelMedium,
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

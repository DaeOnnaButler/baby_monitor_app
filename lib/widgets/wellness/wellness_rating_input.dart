import 'package:flutter/material.dart';

class WellnessRatingInput extends StatelessWidget {
  final String title;
  final String? description;
  final int? value;
  final List<String> labels;
  final ValueChanged<int?> onChanged;
  final bool enabled;

  const WellnessRatingInput({
    super.key,
    required this.title,
    this.description,
    required this.value,
    required this.labels,
    required this.onChanged,
    this.enabled = true,
  }) : assert(labels.length == 5);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium,
        ),
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(
            description!,
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(5, (index) {
            final rating = index + 1;

            return ChoiceChip(
              label: Text(labels[index]),
              selected: value == rating,
              onSelected: enabled
                  ? (selected) {
                      onChanged(
                        selected ? rating : null,
                      );
                    }
                  : null,
            );
          }),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                value == null
                    ? 'Not answered'
                    : 'Selected: ${labels[value! - 1]}',
                style: theme.textTheme.bodySmall,
              ),
            ),
            if (value != null)
              TextButton(
                onPressed: enabled ? () => onChanged(null) : null,
                child: const Text('Clear'),
              ),
          ],
        ),
      ],
    );
  }
}


import 'package:flutter/material.dart';

class SaveRecordingResult {
  final String name;
  final String notes;
  final bool isFavorite;
  final bool discard;

  const SaveRecordingResult({
    required this.name,
    this.notes = '',
    this.isFavorite = false,
    this.discard = false,
  });
}

class SaveRecordingDialog extends StatefulWidget {
  const SaveRecordingDialog({super.key});

  @override
  State<SaveRecordingDialog> createState() =>
      _SaveRecordingDialogState();
}

class _SaveRecordingDialogState
    extends State<SaveRecordingDialog> {
  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _notesController =
      TextEditingController();

  bool _isFavorite = false;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save({bool useTimestamp = false}) {
    Navigator.of(context).pop(
      SaveRecordingResult(
        name: useTimestamp
            ? ''
            : _nameController.text.trim(),
        notes: _notesController.text.trim(),
        isFavorite: _isFavorite,
      ),
    );
  }

  Future<void> _confirmDiscard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard this recording?'),
        content: const Text(
          'This recording will not be saved. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  Theme.of(dialogContext).colorScheme.error,
              foregroundColor:
                  Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Discard recording'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).pop(
        const SaveRecordingResult(
          name: '',
          discard: true,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        icon: Icon(
          Icons.favorite_border_rounded,
          color: colors.primary,
          size: 36,
        ),
        title: const Text(
          'Save this moment',
          textAlign: TextAlign.center,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Would you like to give your recording '
                'a special name?',
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                textCapitalization:
                    TextCapitalization.sentences,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Recording name (optional)',
                  hintText: 'Our little moment',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                maxLines: 3,
                maxLength: 500,
                textCapitalization:
                    TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Personal note (optional)',
                  hintText: 'What made this moment special?',
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _isFavorite,
                activeColor: colors.primary,
                title: const Text(
                  'Mark as a special memory',
                ),
                secondary: Icon(
                  _isFavorite
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: colors.primary,
                ),
                onChanged: (value) {
                  setState(() {
                    _isFavorite = value ?? false;
                  });
                },
              ),
              Text(
                'If you leave the name blank, your '
                'recording will be named using its '
                'date and time.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _save(),
                  child: const Text('Save recording'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () =>
                      _save(useTimestamp: true),
                  child: const Text(
                    'Save with date & time',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: colors.error,
                  ),
                  onPressed: _confirmDiscard,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Discard recording'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

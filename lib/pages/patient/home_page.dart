import 'package:flutter/material.dart';

import 'audio_monitor_page.dart';

class HomePage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const HomePage({
    super.key,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SoundScope'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Welcome to SoundScope',
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Your pregnancy and wellness journey.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.favorite_border,
                      color: colors.onPrimaryContainer,
                      size: 32,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your pregnancy journey',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your pregnancy overview will appear here.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Quick actions',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _buildAction(
              context,
              icon: Icons.edit_note,
              title: 'Daily check-in',
              subtitle: 'Record your daily wellness information.',
              onTap: () => onNavigate(1),
            ),
            _buildAction(
              context,
              icon: Icons.graphic_eq,
              title: 'Audio session',
              subtitle: 'Open the audio recording tool.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AudioMonitorPage(),
                  ),
                );
              },
            ),
            _buildAction(
              context,
              icon: Icons.insights,
              title: 'Your insights',
              subtitle: 'Review your wellness history.',
              onTap: () => onNavigate(2),
            ),
            _buildAction(
              context,
              icon: Icons.chat_bubble_outline,
              title: 'Messages',
              subtitle: 'Open your messages.',
              onTap: () => onNavigate(3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAction(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: colors.onPrimaryContainer,
          ),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

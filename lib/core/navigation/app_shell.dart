import 'package:flutter/material.dart';

import '../../pages/patient/home_page.dart';
import '../../pages/patient/monitoring_page.dart';
import '../../pages/patient/trends_page.dart';
import '../../pages/patient/secure_messaging_page.dart';
import '../../pages/patient/profile_page.dart';

import '../../services/profile_migration_service.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final ProfileMigrationService _migrationService = ProfileMigrationService();

  int _selectedIndex = 0;

  late Future<ProfileMigrationResult> _initializationFuture;

  // ---------------------------------------------
  // Initialize the application
  // ---------------------------------------------

  @override
  void initState() {
    super.initState();

    _initializationFuture = _initializeApplication();
  }

  // ---------------------------------------------
  // Prepare pregnancy storage and migrate
  // legacy pregnancy information if necessary.
  // ---------------------------------------------

  Future<ProfileMigrationResult> _initializeApplication() async {
    return await _migrationService.migrateIfNeeded();
  }

  // ---------------------------------------------
  // Retry initialization
  // ---------------------------------------------

  void _retryInitialization() {
    setState(() {
      _initializationFuture = _initializeApplication();
    });
  }

  // ---------------------------------------------
  // Bottom navigation
  // ---------------------------------------------

  void _selectTab(int index) {
    if (!mounted || index < 0 || index >= 5) {
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  // ---------------------------------------------
  // Main application entry point
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProfileMigrationResult>(
      future: _initializationFuture,
      builder: (context, snapshot) {
        // Prevent patient-facing pages from loading
        // before migration has completed.

        if (snapshot.connectionState != ConnectionState.done) {
          return _buildLoadingScreen();
        }

        // Never fall back to legacy information
        // when migration fails.

        if (snapshot.hasError || !snapshot.hasData) {
          return _buildInitializationError();
        }

        // Migration has completed successfully,
        // was previously completed, or there was
        // no legacy pregnancy information.

        return _buildApplicationShell();
      },
    );
  }

  // ---------------------------------------------
  // Application loading screen
  // ---------------------------------------------

  Widget _buildLoadingScreen() {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite_border,
                    size: 48,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'SoundScope',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Preparing your journey...',
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
                Text(
                  'Preparing your saved information '
                  'and pregnancy history.',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Initialization error screen
  // ---------------------------------------------

  Widget _buildInitializationError() {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 24),
                Text(
                  'Unable to prepare SoundScope',
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'SoundScope could not finish preparing '
                  'your saved pregnancy information.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'To help protect your information, '
                  'the application will not continue '
                  'until initialization is successful.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _retryInitialization,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'If the problem continues, do not '
                  'uninstall the application or clear '
                  'its stored data.',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Main application shell
  // ---------------------------------------------

  Widget _buildApplicationShell() {
    final pages = <Widget>[
      HomePage(onNavigate: _selectTab),
      const MonitoringPage(),
      const TrendsPage(),
      const SecureMessagingPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note),
            label: 'Daily Log',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

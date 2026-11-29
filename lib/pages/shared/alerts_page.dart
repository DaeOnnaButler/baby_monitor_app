import 'package:flutter/material.dart';

class AlertsPage extends StatelessWidget {
  const AlertsPage({super.key});

  // A list of sample notifications to display
  final List<Map<String, dynamic>> _notifications = const [
    {
      'type': 'Abnormal Reading',
      'title': 'Critical Alert: Irregular Fetal Heart Rate',
      'message': 'Your baby\'s heart rate is inside the normal range.',
      'icon': Icons.warning_rounded,
      'color': Colors.red,
    },
    {
      'type': 'New Message',
      'title': 'New Message from Dr. Smith',
      'message':
          'You have a new message from your healthcare provider. Tap to view.',
      'icon': Icons.message,
      'color': Colors.blue,
    },
    {
      'type': 'Appointment Reminder',
      'title': 'Upcoming Appointment Reminder',
      'message':
          'You have an appointment with your provider on Nov 15th at 10:00 AM.',
      'icon': Icons.calendar_today,
      'color': Colors.green,
    },
    {
      'type': 'System Update',
      'title': 'App Update Available',
      'message':
          'A new version of the app is available with bug fixes and new features.',
      'icon': Icons.system_update_alt,
      'color': Colors.grey,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts Center'),
        centerTitle: true,
      ),
      body: _notifications.isEmpty
          ? const Center(
              child: Text('You have no new alerts.'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _notifications.length,
              itemBuilder: (context, index) {
                final notification = _notifications[index];
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    leading: Icon(
                      notification['icon'],
                      color: notification['color'],
                      size: 30,
                    ),
                    title: Text(
                      notification['title'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(notification['message']),
                    onTap: () {
                      // We can add logic to handle taps later
                      print('Tapped on: ${notification['title']}');
                    },
                  ),
                );
              },
            ),
    );
  }
}

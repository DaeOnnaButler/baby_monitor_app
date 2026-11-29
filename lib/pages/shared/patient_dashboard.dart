import 'package:flutter/material.dart';

// Import the necessary pages
import 'monitoring_page.dart';
import 'profile_page.dart';
import 'secure_messaging_page.dart';
import 'trends_page.dart'; // New import

class PatientDashboard extends StatelessWidget {
  const PatientDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        centerTitle: true,
        actions: [
          // This will lead to the profile page
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Overview Section
            const Text(
              'Welcome, Jane!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 2,
              child: ListTile(
                leading:
                    const Icon(Icons.calendar_today, color: Colors.deepPurple),
                title: const Text('Due Date'),
                subtitle: const Text('December 31, 2024'),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  // Navigate to a detailed due date page
                },
              ),
            ),
            const SizedBox(height: 20),
            // Quick Actions Section
            const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                _buildQuickActionButton(
                  icon: Icons.notes,
                  label: 'Daily Log',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const MonitoringPage()),
                    );
                  },
                ),
                _buildQuickActionButton(
                  icon: Icons.trending_up,
                  label: 'View Trends',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const TrendsPage()),
                    );
                  },
                ),
                _buildQuickActionButton(
                  icon: Icons.message,
                  label: 'Messaging',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const SecureMessagingPage()),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Key Metrics Summary Section
            const Text(
              'Key Metrics',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 2,
              child: Column(
                children: [
                  ListTile(
                    leading:
                        const Icon(Icons.monitor_heart, color: Colors.blue),
                    title: const Text('Latest Kick Count'),
                    subtitle: const Text('10 kicks in 2 hours (2:30 PM)'),
                    onTap: () {},
                  ),
                  const Divider(),
                  ListTile(
                    leading:
                        const Icon(Icons.text_snippet, color: Colors.green),
                    title: const Text('Recent Symptom Log'),
                    subtitle: const Text('Fatigue, mild swelling (4:00 PM)'),
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Upcoming Appointments Section
            const Text(
              'Upcoming Appointments',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.calendar_month, color: Colors.orange),
                title: const Text('Follow-up with Dr. Smith'),
                subtitle: const Text('November 15, 2024 - 10:00 AM'),
                onTap: () {},
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build the quick action buttons
  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.deepPurple[50],
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: Colors.deepPurple, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

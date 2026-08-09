import 'package:flutter/material.dart';
// import 'package:fetal_monitoring_app_new/pages/shared/login_page.dart'; // Import your login page

// A simple data class to hold patient information.
// In a real app, this would come from your database.
class PatientProfile {
  final String name;
  final String email;
  final String profileImageUrl;
  final String dueDate;
  final String phone;
  final String dateOfBirth;
  final String healthcareProvider;

  PatientProfile({
    required this.name,
    required this.email,
    required this.profileImageUrl,
    required this.dueDate,
    required this.phone,
    required this.dateOfBirth,
    required this.healthcareProvider,
  });
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // --- Placeholder Data ---
  // Replace this with data fetched from your authentication service or database.
  final PatientProfile _patient = PatientProfile(
    name: 'Jane Doe',
    email: 'jane.doe@example.com',
    profileImageUrl: '', // Leave empty for a placeholder icon
    dueDate: 'December 31, 2024',
    phone: '(555) 123-4567',
    dateOfBirth: 'August 21, 2004',
    healthcareProvider: 'Dr. Emily Carter - City Hospital',
  );

  /// Simulates logging out the user and returns to the login screen.
  void _logout() {
    // In a real app, you would clear user session, tokens, etc.
    
    // Navigate back to the login page and remove all other pages from the stack.
    // Navigator.of(context).pushAndRemoveUntil(
    //   MaterialPageRoute(builder: (context) => const LoginPage()),
    //   (Route<dynamic> route) => false,
    // );
    
     ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Successfully logged out.'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildProfileHeader(),
            const SizedBox(height: 30),
            _buildInfoCard(
              title: 'My Health Info',
              details: {
                Icons.calendar_today_outlined: _patient.dueDate,
                Icons.local_hospital_outlined: _patient.healthcareProvider,
              },
            ),
            const SizedBox(height: 20),
            _buildInfoCard(
              title: 'Contact Information',
              details: {
                Icons.email_outlined: _patient.email,
                Icons.phone_outlined: _patient.phone,
                Icons.cake_outlined: _patient.dateOfBirth,
              },
            ),
            const SizedBox(height: 30),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  /// Builds the top section with the profile picture and name.
  Widget _buildProfileHeader() {
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: Colors.deepPurple.shade100,
          // Display an icon if no image URL is provided.
          child: _patient.profileImageUrl.isEmpty
              ? Icon(
                  Icons.person,
                  size: 50,
                  color: Colors.deepPurple.shade700,
                )
              : ClipOval(
                  child: Image.network(
                    _patient.profileImageUrl,
                    fit: BoxFit.cover,
                    width: 100,
                    height: 100,
                  ),
                ),
        ),
        const SizedBox(height: 12),
        Text(
          _patient.name,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(
          _patient.email,
          style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  /// A reusable widget to create a card with a title and a list of details.
  Widget _buildInfoCard({required String title, required Map<IconData, String> details}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 20),
            // Create a ListTile for each entry in the details map
            ...details.entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: ListTile(
                    leading: Icon(entry.key, color: Colors.deepPurple),
                    title: Text(entry.value),
                    dense: true,
                  ),
                )),
          ],
        ),
      ),
    );
  }
  
  /// Builds the Edit Profile and Logout buttons.
  Widget _buildActionButtons() {
    return Column(
      children: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50), // Full width
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            // Navigate to an "Edit Profile" page
          },
          child: const Text('Edit Profile'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
            side: const BorderSide(color: Colors.redAccent),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: _logout,
          child: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
        ),
      ],
    );
  }
}
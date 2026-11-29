import 'package:flutter/material.dart';

// Enum must be defined outside of a class
enum UserType { none, patient, provider }

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  _RegistrationPageState createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  UserType _selectedUserType = UserType.none;

  // Controllers to get the text from the input fields
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dueDateController = TextEditingController();
  final TextEditingController _healthcareProviderController =
      TextEditingController();
  final TextEditingController _credentialsController = TextEditingController();
  final TextEditingController _affiliationController = TextEditingController();

  // This function will be called when the registration button is pressed.
  void _registerUser() {
    // We will add Firebase Authentication logic here later
    print('Registering user as $_selectedUserType');
    print('Email: ${_emailController.text}');
    print('Password: ${_passwordController.text}');
    print('Name: ${_nameController.text}');

    if (_selectedUserType == UserType.patient) {
      print('Due Date: ${_dueDateController.text}');
      print('Healthcare Provider: ${_healthcareProviderController.text}');
    } else if (_selectedUserType == UserType.provider) {
      print('Credentials: ${_credentialsController.text}');
      print('Affiliation: ${_affiliationController.text}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        // Allows the page to scroll if the keyboard is visible
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'I am a:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _selectedUserType = UserType.patient;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: _selectedUserType == UserType.patient
                            ? Colors.deepPurple
                            : Colors.grey,
                        width:
                            _selectedUserType == UserType.patient ? 2.0 : 1.0,
                      ),
                    ),
                    child: const Text('Patient'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _selectedUserType = UserType.provider;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: _selectedUserType == UserType.provider
                            ? Colors.deepPurple
                            : Colors.grey,
                        width:
                            _selectedUserType == UserType.provider ? 2.0 : 1.0,
                      ),
                    ),
                    child: const Text('Provider'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_selectedUserType != UserType.none) ...[
              // Common registration fields
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 20),
              // Patient-specific fields
              if (_selectedUserType == UserType.patient) ...[
                TextField(
                  controller: _dueDateController,
                  decoration: const InputDecoration(
                    labelText: 'Due Date',
                    hintText: 'e.g. 2024-12-31',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  keyboardType: TextInputType.datetime,
                ),
                const SizedBox(height: 16.0),
                TextField(
                  controller: _healthcareProviderController,
                  decoration: const InputDecoration(
                    labelText: 'Healthcare Provider',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.local_hospital),
                  ),
                ),
              ],
              // Provider-specific fields
              if (_selectedUserType == UserType.provider) ...[
                TextField(
                  controller: _credentialsController,
                  decoration: const InputDecoration(
                    labelText: 'Professional Credentials',
                    hintText: 'e.g. MD, RN, OB-GYN',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.badge),
                  ),
                ),
                const SizedBox(height: 16.0),
                TextField(
                  controller: _affiliationController,
                  decoration: const InputDecoration(
                    labelText: 'Clinic/Hospital Affiliation',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business),
                  ),
                ),
              ],
              const SizedBox(height: 24.0),
              // Register Button
              ElevatedButton(
                onPressed: _registerUser,
                child: const Text('Register'),
              ),
              const SizedBox(height: 16.0),
              // Back to Login
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context); // Goes back to the previous page
                },
                child: const Text('Already have an account? Login'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

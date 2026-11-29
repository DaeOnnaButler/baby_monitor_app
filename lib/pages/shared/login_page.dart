// lib/pages/login_page.dart
import 'package:flutter/material.dart';

// NEW: Make sure this import points to your actual dashboard file
import '../patient/patient_dashboard.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _loginUser() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
      });

      const masterEmail = 'master@dev.com';
      const masterPassword = 'password';

      if (_emailController.text == masterEmail &&
          _passwordController.text == masterPassword) {
        setState(() => _isLoading = false);
        _showMasterNavigationDialog();
        return;
      }

      await Future.delayed(const Duration(seconds: 2));
      setState(() {
        _isLoading = false;
      });

      // FIXED: Navigation for regular login is now active.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const PatientDashboard()),
      );
    }
  }

  void _showMasterNavigationDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Master Navigation"),
          content: const Text("Where would you like to go?"),
          actions: [
            TextButton(
              child: const Text("Patient Dashboard"),
              onPressed: () {
                Navigator.of(context).pop();
                // FIXED: Navigation for master login is now active.
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const PatientDashboard()));
              },
            ),
            // Add other pages here if you need them
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  void _showForgotPasswordDialog() {
    // ... (This function is correct, no changes needed)
    final TextEditingController resetEmailController = TextEditingController();
    showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text("Reset Password"),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text(
                  "Enter your email address below. We'll send a link to reset your password."),
              const SizedBox(height: 16),
              TextFormField(
                  controller: resetEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: "Email",
                      hintText: "you@example.com",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email_outlined)),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (value) {
                    if (value == null || !value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  }),
            ]),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text("Cancel")),
              ElevatedButton(
                  onPressed: () {
                    final email = resetEmailController.text;
                    if (email.isNotEmpty && email.contains('@')) {
                      print('Password reset requested for email: $email');
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text('Password reset link sent to $email'),
                          backgroundColor: Colors.blue));
                    }
                  },
                  child: const Text("Send Link")),
            ],
          );
        });
  }

  // FIXED: The navigation line in this function is now active.
  void _continueAsGuest() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const PatientDashboard()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email)),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty ||
                        !value.contains('@')) {
                      return 'Please enter a valid email address.';
                    }
                    return null;
                  }),
              const SizedBox(height: 16.0),
              TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                          icon: Icon(_isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off),
                          onPressed: () {
                            setState(() {
                              _isPasswordVisible = !_isPasswordVisible;
                            });
                          })),
                  obscureText: !_isPasswordVisible,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Password cannot be empty.';
                    }
                    return null;
                  }),
              const SizedBox(height: 24.0),
              ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8))),
                  onPressed: _isLoading ? null : _loginUser,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Login')),
              const SizedBox(height: 16.0),
              TextButton(
                  onPressed: _showForgotPasswordDialog,
                  child: const Text('Forgot Password?')),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child: Row(children: <Widget>[
                    Expanded(child: Divider(thickness: 1)),
                    Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text('or')),
                    Expanded(child: Divider(thickness: 1))
                  ])),
              OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8))),
                  onPressed: () {
                    // You would navigate to your RegistrationPage here
                  },
                  child: const Text('Create an Account')),
              const SizedBox(height: 8),
              TextButton(
                  onPressed: _continueAsGuest,
                  child: const Text('Continue as Guest')),
            ],
          ),
        ),
      ),
    );
  }
}

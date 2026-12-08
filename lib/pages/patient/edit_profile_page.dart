import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/patient_profile.dart';
import '../../services/profile_storage_service.dart';

class EditProfilePage extends StatefulWidget {
  final PatientProfile profile;
  final bool personalInformationOnly;

  const EditProfilePage({
    super.key,
    required this.profile,
    this.personalInformationOnly = false,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  final _storageService = ProfileStorageService();

  late final TextEditingController _nameController;
  late final TextEditingController _preferredNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _providerController;
  late final TextEditingController _babyNicknameController;

  DateTime? _dateOfBirth;
  DateTime? _dueDate;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final profile = widget.profile;

    _nameController = TextEditingController(
      text: profile.name,
    );

    _preferredNameController = TextEditingController(
      text: profile.preferredName,
    );

    _emailController = TextEditingController(
      text: profile.email,
    );

    _phoneController = TextEditingController(
      text: profile.phone,
    );

    _providerController = TextEditingController(
      text: profile.healthcareProvider,
    );

    _babyNicknameController = TextEditingController(
      text: profile.babyNickname,
    );

    _dateOfBirth = profile.dateOfBirth;
    _dueDate = profile.dueDate;
  }

  // ---------------------------------------------
  // Date formatting
  // ---------------------------------------------

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Not selected';
    }

    return DateFormat('MMMM d, yyyy').format(date);
  }

  // ---------------------------------------------
  // Date of birth picker
  // ---------------------------------------------

  Future<void> _selectDateOfBirth() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Select date of birth',
    );

    if (selectedDate != null && mounted) {
      setState(() {
        _dateOfBirth = selectedDate;
      });
    }
  }

  // ---------------------------------------------
  // Estimated due date picker
  // ---------------------------------------------

  Future<void> _selectDueDate() async {
    final now = DateTime.now();

    final firstDate = DateTime(now.year - 10);
    final lastDate = DateTime(now.year + 2, 12, 31);

    final existingDate = _dueDate;

    final initialDate = existingDate != null &&
            !existingDate.isBefore(firstDate) &&
            !existingDate.isAfter(lastDate)
        ? existingDate
        : now.add(const Duration(days: 140));

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Select estimated due date',
    );

    if (selectedDate != null && mounted) {
      setState(() {
        _dueDate = selectedDate;
      });
    }
  }

  // ---------------------------------------------
  // Email validation
  // ---------------------------------------------

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return null;
    }

    final emailPattern = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    if (!emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  // ---------------------------------------------
  // Save profile
  // ---------------------------------------------

  Future<void> _saveProfile() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    final updatedProfile = widget.profile.copyWith(
      name: _nameController.text.trim(),
      preferredName: _preferredNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      healthcareProvider: _providerController.text.trim(),

      // Preserve legacy pregnancy information when
      // editing personal information only.

      babyNickname: widget.personalInformationOnly
          ? widget.profile.babyNickname
          : _babyNicknameController.text.trim(),

      dateOfBirth: _dateOfBirth,

      dueDate:
          widget.personalInformationOnly ? widget.profile.dueDate : _dueDate,

      clearDateOfBirth: _dateOfBirth == null,

      clearDueDate: !widget.personalInformationOnly && _dueDate == null,
    );

    try {
      await _storageService.saveProfile(
        updatedProfile,
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save your profile. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // ---------------------------------------------
  // Resource cleanup
  // ---------------------------------------------

  @override
  void dispose() {
    _nameController.dispose();
    _preferredNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _providerController.dispose();
    _babyNicknameController.dispose();

    super.dispose();
  }

  // ---------------------------------------------
  // Main interface
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.personalInformationOnly
                ? 'Edit Personal Profile'
                : 'Edit Profile',
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Make SoundScope yours',
                  style: theme.textTheme.headlineSmall,
                ),

                const SizedBox(height: 8),

                Text(
                  'Add or update your information below. '
                  'All fields are optional.',
                  style: theme.textTheme.bodyMedium,
                ),

                const SizedBox(height: 24),

                // ---------------------------------
                // Personal information
                // ---------------------------------

                _buildSectionTitle(
                  'Personal information',
                ),

                const SizedBox(height: 12),

                _buildTextField(
                  controller: _nameController,
                  label: 'Full name',
                  icon: Icons.person_outline,
                ),

                const SizedBox(height: 16),

                _buildTextField(
                  controller: _preferredNameController,
                  label: 'Preferred name',
                  icon: Icons.badge_outlined,
                ),

                const SizedBox(height: 16),

                _buildDateField(
                  label: 'Date of birth',
                  date: _dateOfBirth,
                  icon: Icons.cake_outlined,
                  onTap: _selectDateOfBirth,
                  onClear: () {
                    setState(() {
                      _dateOfBirth = null;
                    });
                  },
                ),

                const SizedBox(height: 28),

                // ---------------------------------
                // Contact information
                // ---------------------------------

                _buildSectionTitle(
                  'Contact information',
                ),

                const SizedBox(height: 12),

                _buildTextField(
                  controller: _emailController,
                  label: 'Contact email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),

                const SizedBox(height: 16),

                _buildTextField(
                  controller: _phoneController,
                  label: 'Phone number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 28),

                // ---------------------------------
                // Legacy pregnancy information
                // Only visible in full editing mode
                // ---------------------------------

                if (!widget.personalInformationOnly) ...[
                  _buildSectionTitle(
                    'Pregnancy information',
                  ),
                  const SizedBox(height: 12),
                  _buildDateField(
                    label: 'Estimated due date',
                    date: _dueDate,
                    icon: Icons.calendar_today_outlined,
                    onTap: _selectDueDate,
                    onClear: () {
                      setState(() {
                        _dueDate = null;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use the estimated due date provided '
                    'by your healthcare professional.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _babyNicknameController,
                    label: 'Baby nickname',
                    icon: Icons.favorite_border,
                  ),
                  const SizedBox(height: 28),
                ],

                // ---------------------------------
                // Healthcare information
                // ---------------------------------

                _buildSectionTitle(
                  'Healthcare information',
                ),

                const SizedBox(height: 12),

                _buildTextField(
                  controller: _providerController,
                  label: 'Healthcare provider',
                  icon: Icons.local_hospital_outlined,
                ),

                const SizedBox(height: 24),

                // ---------------------------------
                // Privacy information
                // ---------------------------------

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Development prototype: use '
                            'fictional information only. '
                            'Your profile is currently '
                            'stored locally on this device.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ---------------------------------
                // Save and cancel buttons
                // ---------------------------------

                FilledButton.icon(
                  onPressed: _isSaving ? null : _saveProfile,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save changes',
                  ),
                ),

                const SizedBox(height: 12),

                OutlinedButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                          Navigator.of(context).pop();
                        },
                  child: const Text('Cancel'),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Reusable section title
  // ---------------------------------------------

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge,
    );
  }

  // ---------------------------------------------
  // Reusable text field
  // ---------------------------------------------

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isSaving,
      keyboardType: keyboardType,
      textCapitalization: keyboardType == TextInputType.text
          ? TextCapitalization.words
          : TextCapitalization.none,
      maxLength: 150,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        counterText: '',
      ),
    );
  }

  // ---------------------------------------------
  // Reusable date field
  // ---------------------------------------------

  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _isSaving ? null : onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: date != null
              ? IconButton(
                  tooltip: 'Clear $label',
                  onPressed: _isSaving ? null : onClear,
                  icon: const Icon(Icons.close),
                )
              : const Icon(Icons.chevron_right),
        ),
        child: Text(_formatDate(date)),
      ),
    );
  }
}

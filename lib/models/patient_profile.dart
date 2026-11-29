class PatientProfile {
  final String name;
  final String preferredName;
  final String email;
  final String phone;
  final DateTime? dateOfBirth;
  final DateTime? dueDate;
  final String healthcareProvider;
  final String babyNickname;
  final String profileImageUrl;

  const PatientProfile({
    this.name = '',
    this.preferredName = '',
    this.email = '',
    this.phone = '',
    this.dateOfBirth,
    this.dueDate,
    this.healthcareProvider = '',
    this.babyNickname = '',
    this.profileImageUrl = '',
  });

  // ---------------------------------------------
  // Display information
  // ---------------------------------------------

  String get displayName {
    if (preferredName.trim().isNotEmpty) {
      return preferredName.trim();
    }

    if (name.trim().isNotEmpty) {
      return name.trim();
    }

    return 'Welcome';
  }

  String get babyDisplayName {
    if (babyNickname.trim().isNotEmpty) {
      return babyNickname.trim();
    }

    return 'Baby';
  }

  bool get hasDueDate => dueDate != null;

  bool get hasProfileInformation =>
      name.isNotEmpty ||
      preferredName.isNotEmpty ||
      email.isNotEmpty ||
      phone.isNotEmpty ||
      dateOfBirth != null ||
      dueDate != null ||
      healthcareProvider.isNotEmpty ||
      babyNickname.isNotEmpty ||
      profileImageUrl.isNotEmpty;

  // ---------------------------------------------
  // Convert profile to JSON for storage
  // ---------------------------------------------

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'preferredName': preferredName,
      'email': email,
      'phone': phone,
      'dateOfBirth': _formatDate(dateOfBirth),
      'dueDate': _formatDate(dueDate),
      'healthcareProvider': healthcareProvider,
      'babyNickname': babyNickname,
      'profileImageUrl': profileImageUrl,
    };
  }

  // ---------------------------------------------
  // Restore profile from JSON
  // ---------------------------------------------

  factory PatientProfile.fromJson(
    Map<String, dynamic> json,
  ) {
    return PatientProfile(
      name: json['name'] as String? ?? '',
      preferredName: json['preferredName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      dateOfBirth: _parseDate(json['dateOfBirth']),
      dueDate: _parseDate(json['dueDate']),
      healthcareProvider: json['healthcareProvider'] as String? ?? '',
      babyNickname: json['babyNickname'] as String? ?? '',
      profileImageUrl: json['profileImageUrl'] as String? ?? '',
    );
  }

  // ---------------------------------------------
  // Update existing profile
  // ---------------------------------------------

  PatientProfile copyWith({
    String? name,
    String? preferredName,
    String? email,
    String? phone,
    DateTime? dateOfBirth,
    DateTime? dueDate,
    String? healthcareProvider,
    String? babyNickname,
    String? profileImageUrl,
    bool clearDateOfBirth = false,
    bool clearDueDate = false,
  }) {
    return PatientProfile(
      name: name ?? this.name,
      preferredName: preferredName ?? this.preferredName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      dateOfBirth: clearDateOfBirth ? null : dateOfBirth ?? this.dateOfBirth,
      dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
      healthcareProvider: healthcareProvider ?? this.healthcareProvider,
      babyNickname: babyNickname ?? this.babyNickname,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
    );
  }

  // ---------------------------------------------
  // Date serialization
  // ---------------------------------------------

  static String? _formatDate(DateTime? date) {
    if (date == null) return null;

    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is! String || value.isEmpty) {
      return null;
    }

    return DateTime.tryParse(value);
  }
}

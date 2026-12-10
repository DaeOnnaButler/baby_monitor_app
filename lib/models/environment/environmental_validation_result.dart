import 'environmental_quality_flag.dart';

enum EnvironmentalValidationStatus {
  passed,
  warning,
  failed,
  notEvaluated,
}

class EnvironmentalValidationIssue {
  final EnvironmentalQualityFlag flag;

  final String message;

  final bool isError;

  EnvironmentalValidationIssue({
    required this.flag,
    required this.message,
    this.isError = false,
  }) {
    if (message.trim().isEmpty) {
      throw ArgumentError(
        'Validation issue message cannot be empty.',
      );
    }
  }

  Map<String, Object?> toJson() {
    return {
      'flag': flag.name,
      'message': message,
      'isError': isError,
    };
  }
}

class EnvironmentalValidationResult {
  static const int schemaVersion = 1;

  final String measurementId;

  final String validationVersion;

  final DateTime validatedAt;

  final bool wasEvaluated;

  final List<EnvironmentalValidationIssue> issues;

  EnvironmentalValidationResult({
    required this.measurementId,
    required this.validationVersion,
    required DateTime validatedAt,
    required this.wasEvaluated,
    Iterable<EnvironmentalValidationIssue> issues = const [],
  })  : validatedAt = validatedAt.toUtc(),
        issues = List.unmodifiable(issues) {
    if (measurementId.trim().isEmpty) {
      throw ArgumentError(
        'Measurement ID cannot be empty.',
      );
    }

    if (validationVersion.trim().isEmpty) {
      throw ArgumentError(
        'Validation version cannot be empty.',
      );
    }
  }

  bool get hasErrors => issues.any((issue) => issue.isError);

  bool get hasWarnings => issues.any((issue) => !issue.isError);

  int get errorCount => issues.where((issue) => issue.isError).length;

  int get warningCount => issues.where((issue) => !issue.isError).length;

  int get issueCount => issues.length;

  EnvironmentalValidationStatus get status {
    if (hasErrors) {
      return EnvironmentalValidationStatus.failed;
    }

    if (!wasEvaluated) {
      return EnvironmentalValidationStatus.notEvaluated;
    }

    if (hasWarnings) {
      return EnvironmentalValidationStatus.warning;
    }

    return EnvironmentalValidationStatus.passed;
  }

  bool get passed => status == EnvironmentalValidationStatus.passed;

  bool get failed => status == EnvironmentalValidationStatus.failed;

  bool get requiresReview => status != EnvironmentalValidationStatus.passed;

  Set<EnvironmentalQualityFlag> get flags {
    return Set.unmodifiable(
      issues.map((issue) => issue.flag),
    );
  }

  List<EnvironmentalValidationIssue> get errors {
    return List.unmodifiable(
      issues.where((issue) => issue.isError),
    );
  }

  List<EnvironmentalValidationIssue> get warnings {
    return List.unmodifiable(
      issues.where((issue) => !issue.isError),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'measurementId': measurementId,
      'validationVersion': validationVersion,
      'validatedAt': validatedAt.toIso8601String(),
      'wasEvaluated': wasEvaluated,
      'status': status.name,
      'passed': passed,
      'errorCount': errorCount,
      'warningCount': warningCount,
      'issues': issues.map((issue) => issue.toJson()).toList(),
    };
  }
}

enum EnvironmentalAcquisitionMethod {
  directSensor,
  cloudApi,
  localApi,
  bluetooth,
  csvImport,
  jsonImport,
  manualEntry,
  simulation,
  derivedCalculation,
  unknown,
}

extension EnvironmentalAcquisitionMethodExtension
    on EnvironmentalAcquisitionMethod {
  String get label {
    switch (this) {
      case EnvironmentalAcquisitionMethod.directSensor:
        return 'Direct sensor collection';
      case EnvironmentalAcquisitionMethod.cloudApi:
        return 'Cloud API';
      case EnvironmentalAcquisitionMethod.localApi:
        return 'Local API';
      case EnvironmentalAcquisitionMethod.bluetooth:
        return 'Bluetooth';
      case EnvironmentalAcquisitionMethod.csvImport:
        return 'CSV import';
      case EnvironmentalAcquisitionMethod.jsonImport:
        return 'JSON import';
      case EnvironmentalAcquisitionMethod.manualEntry:
        return 'Manual entry';
      case EnvironmentalAcquisitionMethod.simulation:
        return 'Simulation';
      case EnvironmentalAcquisitionMethod.derivedCalculation:
        return 'Derived calculation';
      case EnvironmentalAcquisitionMethod.unknown:
        return 'Unknown acquisition method';
    }
  }

  bool get isFileImport =>
      this == EnvironmentalAcquisitionMethod.csvImport ||
      this == EnvironmentalAcquisitionMethod.jsonImport;

  bool get isApiBased =>
      this == EnvironmentalAcquisitionMethod.cloudApi ||
      this == EnvironmentalAcquisitionMethod.localApi;

  bool get isSimulation => this == EnvironmentalAcquisitionMethod.simulation;

  bool get isDerived =>
      this == EnvironmentalAcquisitionMethod.derivedCalculation;

  bool get isManual => this == EnvironmentalAcquisitionMethod.manualEntry;
}

class EnvironmentalAcquisitionMethodResolver {
  const EnvironmentalAcquisitionMethodResolver._();

  static EnvironmentalAcquisitionMethod fromValue(
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return EnvironmentalAcquisitionMethod.unknown;
    }

    final normalized = value.trim().toLowerCase();

    for (final method in EnvironmentalAcquisitionMethod.values) {
      if (method.name.toLowerCase() == normalized) {
        return method;
      }
    }

    return EnvironmentalAcquisitionMethod.unknown;
  }
}

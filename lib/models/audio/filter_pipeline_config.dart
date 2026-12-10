import 'digital_filter_config.dart';

class FilterPipelineConfig {
  static const int schemaVersion = 1;

  static const int maximumFilterCount = 32;

  final String name;

  final List<DigitalFilterConfig> filters;

  FilterPipelineConfig({
    this.name = 'Custom filter pipeline',
    required List<DigitalFilterConfig> filters,
  }) : filters = List.unmodifiable(filters) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'Pipeline name cannot be empty.',
      );
    }

    if (this.filters.length > maximumFilterCount) {
      throw ArgumentError(
        'A pipeline cannot contain more than '
        '$maximumFilterCount filters.',
      );
    }
  }

  /// A pipeline that leaves audio unchanged.
  factory FilterPipelineConfig.identity() {
    return FilterPipelineConfig(
      name: 'Unfiltered audio',
      filters: const [],
    );
  }

  int get filterCount => filters.length;

  bool get isEmpty => filters.isEmpty;

  bool get isIdentity => filters.isEmpty;

  bool get hasFilters => filters.isNotEmpty;

  int get nominalFilterOrder => filterCount * 2;

  /// Validates every filter against the actual
  /// recording sample rate.
  void validateForSampleRate(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
        'Sample rate must be positive.',
      );
    }

    for (var i = 0; i < filters.length; i++) {
      try {
        filters[i].validateForSampleRate(
          sampleRate,
        );
      } on ArgumentError catch (error) {
        throw ArgumentError(
          'Filter ${i + 1} '
          '(${filters[i].label}) is incompatible '
          'with the sample rate: $error',
        );
      }
    }
  }

  bool isCompatibleWithSampleRate(
    int sampleRate,
  ) {
    try {
      validateForSampleRate(sampleRate);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  FilterPipelineConfig copyWith({
    String? name,
    List<DigitalFilterConfig>? filters,
  }) {
    return FilterPipelineConfig(
      name: name ?? this.name,
      filters: filters ?? this.filters,
    );
  }

  /// Returns a new configuration with an
  /// additional filter at the end.
  FilterPipelineConfig appendFilter(
    DigitalFilterConfig filter,
  ) {
    return copyWith(
      filters: [
        ...filters,
        filter,
      ],
    );
  }

  /// Returns a new configuration without
  /// the selected filter.
  FilterPipelineConfig removeFilterAt(
    int index,
  ) {
    RangeError.checkValidIndex(
      index,
      filters,
      'index',
    );

    final updated = List<DigitalFilterConfig>.of(filters);

    updated.removeAt(index);

    return copyWith(filters: updated);
  }

  /// Moves a filter to a new final index.
  FilterPipelineConfig moveFilter({
    required int fromIndex,
    required int toIndex,
  }) {
    RangeError.checkValidIndex(
      fromIndex,
      filters,
      'fromIndex',
    );

    RangeError.checkValidIndex(
      toIndex,
      filters,
      'toIndex',
    );

    final updated = List<DigitalFilterConfig>.of(filters);

    final filter = updated.removeAt(fromIndex);

    updated.insert(toIndex, filter);

    return copyWith(filters: updated);
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'name': name,
      'filters': filters.map((filter) => filter.toJson()).toList(),
    };
  }

  factory FilterPipelineConfig.fromJson(
    Map<String, Object?> json,
  ) {
    if (json['schemaVersion'] != schemaVersion) {
      throw const FormatException(
        'Unsupported filter pipeline schema.',
      );
    }

    final rawFilters = json['filters'];

    if (rawFilters is! List) {
      throw const FormatException(
        'Pipeline filters must be a list.',
      );
    }

    return FilterPipelineConfig(
      name: json['name'] as String,
      filters: rawFilters.map((item) {
        return DigitalFilterConfig.fromJson(
          Map<String, Object?>.from(
            item as Map,
          ),
        );
      }).toList(),
    );
  }
}

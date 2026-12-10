import 'dart:ui';

enum SpectrogramPalette {
  inferno,
  viridis,
  lavender,
  grayscale,
}

extension SpectrogramPaletteExtension on SpectrogramPalette {
  String get label {
    switch (this) {
      case SpectrogramPalette.inferno:
        return 'Inferno';
      case SpectrogramPalette.viridis:
        return 'Viridis';
      case SpectrogramPalette.lavender:
        return 'Lavender';
      case SpectrogramPalette.grayscale:
        return 'Grayscale';
    }
  }

  List<Color> get colors {
    switch (this) {
      case SpectrogramPalette.inferno:
        return const [
          Color(0xFF000004),
          Color(0xFF1B0C41),
          Color(0xFF4A0C6B),
          Color(0xFF781C6D),
          Color(0xFFA52C60),
          Color(0xFFCF4446),
          Color(0xFFED6925),
          Color(0xFFFB9B06),
          Color(0xFFF7D13D),
          Color(0xFFFCFFA4),
        ];

      case SpectrogramPalette.viridis:
        return const [
          Color(0xFF440154),
          Color(0xFF482878),
          Color(0xFF3E4989),
          Color(0xFF31688E),
          Color(0xFF26828E),
          Color(0xFF1F9E89),
          Color(0xFF35B779),
          Color(0xFF6DCD59),
          Color(0xFFB4DE2C),
          Color(0xFFFDE725),
        ];

      case SpectrogramPalette.lavender:
        return const [
          Color(0xFF171329),
          Color(0xFF30204C),
          Color(0xFF653781),
          Color(0xFFAD4C8C),
          Color(0xFFE17C70),
          Color(0xFFF5BC70),
          Color(0xFFFFF0AD),
        ];

      case SpectrogramPalette.grayscale:
        return const [
          Color(0xFF000000),
          Color(0xFF404040),
          Color(0xFF808080),
          Color(0xFFBFBFBF),
          Color(0xFFFFFFFF),
        ];
    }
  }

  Color colorAt(double intensity) {
    if (!intensity.isFinite) {
      throw ArgumentError.value(
        intensity,
        'intensity',
      );
    }

    final stops = colors;

    final position = intensity.clamp(0.0, 1.0) * (stops.length - 1);

    final lower = position.floor();
    final upper = position.ceil();

    return Color.lerp(
      stops[lower],
      stops[upper],
      position - lower,
    )!;
  }
}

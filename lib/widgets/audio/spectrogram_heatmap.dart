import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/audio/spectrogram_data.dart';
import '../../models/audio/spectrogram_palette.dart';

class SpectrogramHeatmap extends StatefulWidget {
  final SpectrogramData data;
  final SpectrogramPalette palette;
  final double height;
  final double? playbackProgress;

  const SpectrogramHeatmap({
    super.key,
    required this.data,
    this.palette = SpectrogramPalette.inferno,
    this.height = 260,
    this.playbackProgress,
  });

  @override
  State<SpectrogramHeatmap> createState() => _SpectrogramHeatmapState();
}

class _SpectrogramHeatmapState extends State<SpectrogramHeatmap> {
  ui.Image? _image;

  bool _isLoading = true;
  String? _error;
  int _generation = 0;

  static const int _maximumImageDimension = 1024;

  @override
  void initState() {
    super.initState();
    _generateImage();
  }

  @override
  void didUpdateWidget(
    covariant SpectrogramHeatmap oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.data != widget.data || oldWidget.palette != widget.palette) {
      _generateImage();
    }
  }

  List<int> _createBinMapping(
    List<double> edges,
    int pixelCount,
  ) {
    final mapping = List<int>.filled(
      pixelCount,
      0,
    );

    final minimum = edges.first;
    final range = edges.last - minimum;

    var bin = 0;

    for (var i = 0; i < pixelCount; i++) {
      final coordinate = minimum + (i + 0.5) / pixelCount * range;

      while (bin < edges.length - 2 && coordinate >= edges[bin + 1]) {
        bin++;
      }

      mapping[i] = bin;
    }

    return mapping;
  }

  Future<void> _generateImage() async {
    final generation = ++_generation;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    ui.Image? generatedImage;

    try {
      final data = widget.data;
      final palette = widget.palette;

      final width = math.min(
        data.timeBinCount,
        _maximumImageDimension,
      );

      final height = math.min(
        data.frequencyBinCount,
        _maximumImageDimension,
      );

      final pixels = Uint8List(
        width * height * 4,
      );

      final timeMapping = _createBinMapping(
        data.timeEdges,
        width,
      );

      final frequencyMapping = _createBinMapping(
        data.frequencyEdges,
        height,
      );

      final lookup = List<int>.generate(
        256,
        (i) => palette.colorAt(i / 255).toARGB32(),
      );

      for (var y = 0; y < height; y++) {
        final frequencyBin = frequencyMapping[height - 1 - y];

        for (var x = 0; x < width; x++) {
          final timeBin = timeMapping[x];

          final intensity = data.normalizedAt(
            timeBin: timeBin,
            frequencyBin: frequencyBin,
          );

          final color = lookup[(intensity * 255).round()];

          final index = (y * width + x) * 4;

          pixels[index] = (color >> 16) & 0xFF;
          pixels[index + 1] = (color >> 8) & 0xFF;
          pixels[index + 2] = color & 0xFF;
          pixels[index + 3] = 255;
        }

        // Yield periodically to keep the interface
        // responsive during raster preparation.
        if (y % 32 == 0) {
          await Future<void>.delayed(Duration.zero);

          if (!mounted || generation != _generation) {
            return;
          }
        }
      }

      final buffer = await ui.ImmutableBuffer.fromUint8List(
        pixels,
      );

      try {
        final descriptor = ui.ImageDescriptor.raw(
          buffer,
          width: width,
          height: height,
          pixelFormat: ui.PixelFormat.rgba8888,
        );

        try {
          final codec = await descriptor.instantiateCodec();

          try {
            final frame = await codec.getNextFrame();
            generatedImage = frame.image;
          } finally {
            codec.dispose();
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }

      if (!mounted || generation != _generation) {
        generatedImage.dispose();
        return;
      }

      final previousImage = _image;

      setState(() {
        _image = generatedImage;
        _isLoading = false;
      });

      previousImage?.dispose();
    } catch (_) {
      generatedImage?.dispose();

      if (!mounted || generation != _generation) {
        return;
      }

      setState(() {
        _isLoading = false;
        _error = 'Unable to display spectrogram.';
      });
    }
  }

  @override
  void dispose() {
    ++_generation;
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return SizedBox(
        height: widget.height,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null || _image == null) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? 'Spectrogram unavailable.',
              ),
              TextButton(
                onPressed: _generateImage,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);

    return Semantics(
      label: 'Audio spectrogram showing frequency '
          'and spectral amplitude over time.',
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: _SpectrogramPainter(
            image: _image!,
            data: widget.data,
            palette: widget.palette,
            playbackProgress: widget.playbackProgress,
            textColor: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _SpectrogramPainter extends CustomPainter {
  final ui.Image image;
  final SpectrogramData data;
  final SpectrogramPalette palette;
  final double? playbackProgress;
  final Color textColor;

  const _SpectrogramPainter({
    required this.image,
    required this.data,
    required this.palette,
    required this.playbackProgress,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftMargin = 54.0;
    const rightMargin = 48.0;
    const topMargin = 12.0;
    const bottomMargin = 42.0;

    if (size.width <= leftMargin + rightMargin ||
        size.height <= topMargin + bottomMargin) {
      return;
    }

    final plot = Rect.fromLTRB(
      leftMargin,
      topMargin,
      size.width - rightMargin,
      size.height - bottomMargin,
    );

    final imageRect = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );

    canvas.drawImageRect(
      image,
      imageRect,
      plot,
      Paint()..filterQuality = FilterQuality.none,
    );

    _drawFrequencyAxis(canvas, plot);
    _drawTimeAxis(canvas, plot);
    _drawColorLegend(canvas, plot);

    final progress = playbackProgress;

    if (progress != null && progress.isFinite) {
      final time = progress.clamp(0.0, 1.0) * data.durationSeconds;

      if (time >= data.startTimeSeconds && time <= data.endTimeSeconds) {
        final fraction = (time - data.startTimeSeconds) /
            (data.endTimeSeconds - data.startTimeSeconds);

        final x = plot.left + fraction * plot.width;

        canvas.drawLine(
          Offset(x, plot.top),
          Offset(x, plot.bottom),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  void _drawFrequencyAxis(
    Canvas canvas,
    Rect plot,
  ) {
    final minimum = data.minimumFrequencyHz;
    final maximum = data.maximumFrequencyHz;

    const tickCount = 4;

    for (var i = 0; i <= tickCount; i++) {
      final fraction = i / tickCount;

      final frequency = minimum + fraction * (maximum - minimum);

      final y = plot.bottom - fraction * plot.height;

      final label = frequency >= 1000
          ? '${(frequency / 1000).toStringAsFixed(1)}k'
          : frequency.toStringAsFixed(0);

      _drawText(
        canvas,
        label,
        Offset(plot.left - 7, y),
        alignRight: true,
      );
    }

    canvas.save();

    canvas.translate(
      9,
      plot.center.dy,
    );

    canvas.rotate(-math.pi / 2);

    _drawText(
      canvas,
      'Frequency (Hz)',
      Offset.zero,
      centered: true,
    );

    canvas.restore();
  }

  void _drawTimeAxis(
    Canvas canvas,
    Rect plot,
  ) {
    const tickCount = 4;

    for (var i = 0; i <= tickCount; i++) {
      final fraction = i / tickCount;

      final time = data.startTimeSeconds +
          fraction * (data.endTimeSeconds - data.startTimeSeconds);

      final x = plot.left + fraction * plot.width;

      _drawText(
        canvas,
        time.toStringAsFixed(1),
        Offset(x, plot.bottom + 12),
        centered: true,
      );
    }

    _drawText(
      canvas,
      'Time (seconds)',
      Offset(
        plot.center.dx,
        plot.bottom + 30,
      ),
      centered: true,
    );
  }

  void _drawColorLegend(
    Canvas canvas,
    Rect plot,
  ) {
    final legend = Rect.fromLTWH(
      plot.right + 7,
      plot.top,
      9,
      plot.height,
    );

    final gradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: palette.colors,
    );

    canvas.drawRect(
      legend,
      Paint()..shader = gradient.createShader(legend),
    );

    _drawText(
      canvas,
      data.config.maximumDb.toStringAsFixed(0),
      Offset(legend.right + 3, legend.top),
    );

    _drawText(
      canvas,
      data.config.minimumDb.toStringAsFixed(0),
      Offset(legend.right + 3, legend.bottom),
    );

    _drawText(
      canvas,
      'dBFS',
      Offset(
        legend.center.dx,
        legend.bottom + 12,
      ),
      centered: true,
      fontSize: 8,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset position, {
    bool centered = false,
    bool alignRight = false,
    double fontSize = 10,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    var x = position.dx;

    if (centered) {
      x -= painter.width / 2;
    } else if (alignRight) {
      x -= painter.width;
    }

    painter.paint(
      canvas,
      Offset(
        x,
        position.dy - painter.height / 2,
      ),
    );

    painter.dispose();
  }

  @override
  bool shouldRepaint(
    covariant _SpectrogramPainter oldDelegate,
  ) {
    return oldDelegate.image != image ||
        oldDelegate.data != data ||
        oldDelegate.palette != palette ||
        oldDelegate.playbackProgress != playbackProgress ||
        oldDelegate.textColor != textColor;
  }
}

import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'dart:math';

class AudioVisualPage extends StatefulWidget {
  const AudioVisualPage({super.key});

  @override
  State<AudioVisualPage> createState() => _AudioVisualPageState();
}

class _AudioVisualPageState extends State<AudioVisualPage> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  bool _isRecording = false;
  bool _isPlaying = false;
  String? _filePath;
  List<double> _waveformData = [];
  Timer? _timer;
  StreamSubscription? _playerSubscription;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _generateSampleWaveform();
  }

  Future<void> _requestPermissions() async {
    await Permission.microphone.request();
    await Permission.storage.request();
  }

  void _generateSampleWaveform() {
    final random = Random();
    _waveformData = List.generate(50, (index) => random.nextDouble() * 20 + 5);
  }

  void _startSimulatedVisualization() {
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!_isRecording && !_isPlaying) {
        timer.cancel();
        return;
      }
      setState(() {
        final random = Random();
        _waveformData =
            List.generate(50, (index) => random.nextDouble() * 20 + 5);
      });
    });
  }

  Future<void> _startRecording() async {
    if (await _recorder.hasPermission()) {
      final path = 'audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(), path: path);
      setState(() {
        _isRecording = true;
        _filePath = path;
      });
      _startSimulatedVisualization();
    }
  }

  Future<void> _stopRecording() async {
    final path = await _recorder.stop();
    setState(() {
      _isRecording = false;
      _filePath = path;
    });
    _timer?.cancel();
    _generateSampleWaveform();
  }

  Future<void> _pickAudioFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _filePath = result.files.single.path;
      });
    }
  }

  Future<void> _playAudio() async {
    if (_filePath != null) {
      await _player.setFilePath(_filePath!);
      _player.play();
      setState(() => _isPlaying = true);
      _startSimulatedVisualization();
      _playerSubscription = _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          setState(() => _isPlaying = false);
          _timer?.cancel();
          _generateSampleWaveform();
        }
      });
    }
  }

  Future<void> _stopAudio() async {
    await _player.stop();
    setState(() => _isPlaying = false);
    _timer?.cancel();
    _generateSampleWaveform();
  }

  @override
  void dispose() {
    _recorder.dispose();
    _player.dispose();
    _timer?.cancel();
    _playerSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fetal Audio & Visual Monitor'),
        backgroundColor: const Color(0xFFE91E63),
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Text(
                      _isRecording
                          ? 'Recording...'
                          : (_isPlaying ? 'Playing...' : 'Audio Waveform'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 150,
                      child: _waveformData.isEmpty
                          ? const Center(child: Text('No audio data'))
                          : LineChart(
                              LineChartData(
                                gridData: const FlGridData(show: false),
                                titlesData: const FlTitlesData(show: false),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots:
                                        _waveformData.asMap().entries.map((e) {
                                      return FlSpot(e.key.toDouble(), e.value);
                                    }).toList(),
                                    isCurved: true,
                                    color: const Color(0xFFE91E63),
                                    barWidth: 2,
                                    dotData: const FlDotData(show: false),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: const Color(0xFFE91E63)
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _isRecording ? _stopRecording : _startRecording,
                icon:
                    Icon(_isRecording ? Icons.stop : Icons.fiber_manual_record),
                label: Text(_isRecording ? 'Stop Recording' : 'Record Audio'),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isRecording ? Colors.red : const Color(0xFFE91E63),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _pickAudioFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Upload Audio'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE91E63),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _filePath != null && !_isPlaying ? _playAudio : null,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE91E63),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _isPlaying ? _stopAudio : null,
                icon: const Icon(Icons.stop),
                label: const Text('Stop'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE91E63),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_filePath != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'File: ${_filePath!.split('/').last}',
                style: const TextStyle(color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }
}

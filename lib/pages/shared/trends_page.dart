import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

// Data class for a time series chart
class TimeSeriesData {
  final DateTime time;
  final int value;

  TimeSeriesData(this.time, this.value);
}

class TrendsPage extends StatefulWidget {
  const TrendsPage({super.key});

  @override
  _TrendsPageState createState() => _TrendsPageState();
}

class _TrendsPageState extends State<TrendsPage> {
  // Kick counter timer variables
  int _kickCount = 0;
  final Stopwatch _kickStopwatch = Stopwatch();
  Timer? _kickTimer;
  String _kickElapsedTime = '00:00';
  bool _isKickTimerRunning = false;

  final Stopwatch _sessionStopwatch = Stopwatch();
  Timer? _sessionTimer;
  String _sessionTime = '00:00:00';
  bool _isSessionRunning = false;

  @override
  void dispose() {
    // Dispose of all timers to prevent memory leaks
    _kickTimer?.cancel();
    _sessionTimer?.cancel();
    super.dispose();
  }

  void _startSession() {
    setState(() {
      _isSessionRunning = true;
    });
    _sessionStopwatch.reset();
    _sessionStopwatch.start();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sessionStopwatch.isRunning) {
        setState(() {
          _sessionTime = _formatSessionTime(_sessionStopwatch.elapsed);
        });
      }
    });
  }

  void _stopSession() {
    setState(() {
      _isSessionRunning = false;
    });
    _sessionStopwatch.stop();
    _sessionTimer?.cancel();
  }

  String _formatSessionTime(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  // --- Kick Counter Functions ---
  void _startKickTimer() {
    setState(() {
      _isKickTimerRunning = true;
      _kickCount = 0;
      _kickElapsedTime = '00:00';
    });
    _kickStopwatch.reset();
    _kickStopwatch.start();
    _kickTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_kickStopwatch.isRunning) {
        setState(() {
          _kickElapsedTime = _formatKickTime(_kickStopwatch.elapsed);
        });
      }
    });
  }

  void _stopKickTimer() {
    setState(() {
      _isKickTimerRunning = false;
    });
    _kickStopwatch.stop();
    _kickTimer?.cancel();
  }

  void _recordKick() {
    setState(() {
      _kickCount++;
    });
  }

  String _formatKickTime(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  // (The rest of your existing code remains the same)
  // ...
  final List<TimeSeriesData> kickData = [
    TimeSeriesData(DateTime(2024, 11, 1), 5),
    TimeSeriesData(DateTime(2024, 11, 2), 10),
    TimeSeriesData(DateTime(2024, 11, 3), 8),
    TimeSeriesData(DateTime(2024, 11, 4), 12),
    TimeSeriesData(DateTime(2024, 11, 5), 15),
    TimeSeriesData(DateTime(2024, 11, 6), 11),
    TimeSeriesData(DateTime(2024, 11, 7), 9),
    TimeSeriesData(DateTime(2024, 11, 8), 14),
  ];
  DateTime _startDate = DateTime(2024, 11, 1);
  DateTime _endDate = DateTime.now();
  void _selectDate(BuildContext context, bool isStart) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2025),
    );
    if (pickedDate != null && pickedDate != (isStart ? _startDate : _endDate)) {
      setState(() {
        if (isStart) {
          _startDate = pickedDate;
        } else {
          _endDate = pickedDate;
        }
      });
    }
  }

  Widget _buildSessionTimer() {
    return Card(
      elevation: 2,
      color: _isSessionRunning ? Colors.green[50] : Colors.grey[100],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              'Session Time',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _sessionTime,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isSessionRunning ? Colors.redAccent : Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: _isSessionRunning ? _stopSession : _startSession,
                child: Text(
                  _isSessionRunning ? 'Stop Session' : 'Start Session',
                  style: const TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKickCounter() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Kick Counter',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              _kickCount.toString(),
              style: const TextStyle(fontSize: 60, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const Text(
              'Kicks',
              style: TextStyle(fontSize: 16, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              _kickElapsedTime,
              style: const TextStyle(fontSize: 24),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (_isKickTimerRunning)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blueAccent,
                ),
                onPressed: _recordKick,
                child: const Text('Record Kick',
                    style: TextStyle(color: Colors.white)),
              ),
            const SizedBox(height: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor:
                    _isKickTimerRunning ? Colors.orange : Colors.blue,
              ),
              onPressed: _isKickTimerRunning ? _stopKickTimer : _startKickTimer,
              child: Text(
                  _isKickTimerRunning ? 'Stop Counter' : 'Start Counter',
                  style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKickCountChart() {
    final filteredData = kickData.where((data) {
      final dataDate = data.time;
      return !dataDate.isBefore(_startDate) &&
          !dataDate.isAfter(_endDate.add(const Duration(days: 1)));
    }).toList();

    if (filteredData.isEmpty) {
      return const SizedBox(
        height: 300,
        child: Card(
          elevation: 2,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'No kick count data available for this period. 😟',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final List<FlSpot> spots = filteredData.map((data) {
      final double x = data.time.millisecondsSinceEpoch.toDouble();
      final double y = data.value.toDouble();
      return FlSpot(x, y);
    }).toList();

    final Duration dateRange = _endDate.difference(_startDate);
    double interval;
    if (dateRange.inDays <= 7) {
      interval = 1 * 24 * 60 * 60 * 1000.0;
    } else if (dateRange.inDays <= 30) {
      interval = 7 * 24 * 60 * 60 * 1000.0;
    } else {
      interval = 30 * 24 * 60 * 60 * 1000.0;
    }

    return SizedBox(
      height: 300,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 20, 20, 8),
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                show: true,
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final date =
                          DateTime.fromMillisecondsSinceEpoch(value.toInt());
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        space: 4,
                        child: Text(DateFormat('M/d').format(date)),
                      );
                    },
                    interval: interval,
                    reservedSize: 30,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      if (value == meta.max || value == meta.min) {
                        return const Text('');
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        space: 4,
                        child: Text(value.toInt().toString()),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: Border.all(color: const Color(0xff37434d), width: 1),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: Colors.blue,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.blue.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSymptomTrends() {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Symptom Log Trends',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Center(child: Text('Placeholder for Symptom Chart')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVitalsTrends() {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Vitals Trends',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Center(child: Text('Placeholder for Vitals Chart')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trends & History'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildSessionTimer(),
            const SizedBox(height: 20),
            _buildKickCounter(),
            const SizedBox(height: 20),
            const Text(
              'Filter Data',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                ElevatedButton(
                  onPressed: () => _selectDate(context, true),
                  child: Text('Start: ${DateFormat.yMd().format(_startDate)}'),
                ),
                ElevatedButton(
                  onPressed: () => _selectDate(context, false),
                  child: Text('End: ${DateFormat.yMd().format(_endDate)}'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Fetal Kick Counts',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildKickCountChart(),
            const SizedBox(height: 20),
            const Text(
              'Symptom Trends',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildSymptomTrends(),
            const SizedBox(height: 20),
            const Text(
              'Vitals Trends',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildVitalsTrends(),
          ],
        ),
      ),
    );
  }
}

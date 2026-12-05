import 'package:flutter/material.dart';

class MeasurementHistoryScreen extends StatefulWidget {
  final String sensorName;
  final String currentValue;
  final String unit;
  final Color color;
  final String deviceName;

  const MeasurementHistoryScreen({
    super.key,
    required this.sensorName,
    required this.currentValue,
    required this.unit,
    required this.color,
    required this.deviceName,
  });

  @override
  State<MeasurementHistoryScreen> createState() =>
      _MeasurementHistoryScreenState();
}

class _MeasurementHistoryScreenState extends State<MeasurementHistoryScreen> {
  String selectedPeriod = 'Day';

  static const Color pageBackground = Color(0xFFF8FBF7);
  static const Color darkGreen = Color(0xFF183D2B);

  List<double> get measurements {
    switch (widget.sensorName) {
      case 'Temperature':
      case 'Soil Temperature':
        if (selectedPeriod == 'Week') {
          return [21.5, 22, 23, 22.5, 24, 23.5, 25.5];
        }
        if (selectedPeriod == 'Month') {
          return [20, 21, 22, 23, 22.5, 24, 25.5];
        }
        return [22, 23, 22.5, 24, 23.5, 25, 25.5];
      case 'Air Humidity':
        return selectedPeriod == 'Day'
            ? [58, 61, 60, 63, 62, 64, 65]
            : [55, 57, 59, 60, 62, 63, 65];
      case 'Soil Moisture':
        return selectedPeriod == 'Day'
            ? [48, 46, 45, 44, 43, 42, 42]
            : [52, 50, 48, 46, 45, 43, 42];
      case 'Light Intensity':
        return [520, 610, 680, 720, 690, 730, 750];
      default:
        return [55, 58, 60, 62, 65, 66, 68];
    }
  }

  List<String> get labels {
    if (selectedPeriod == 'Day') {
      return ['08:00', '10:00', '12:00', '14:00', '16:00', '18:00', 'Now'];
    }
    if (selectedPeriod == 'Week') {
      return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    }
    return ['1', '5', '10', '15', '20', '25', '30'];
  }

  @override
  Widget build(BuildContext context) {
    final values = measurements;
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final average = values.reduce((a, b) => a + b) / values.length;

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        foregroundColor: darkGreen,
        title: const Text(
          'Measurement history',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: widget.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(widget.sensorName == 'Temperature' ||
                              widget.sensorName == 'Soil Temperature'
                          ? Icons.thermostat_rounded
                          : widget.sensorName == 'Air Humidity' ||
                                  widget.sensorName == 'Soil Moisture'
                              ? Icons.water_drop_rounded
                              : Icons.sensors_rounded,
                          color: widget.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.sensorName,
                              style: const TextStyle(
                                  color: darkGreen,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(widget.deviceName,
                              style: const TextStyle(
                                  color: Colors.black54, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text('${widget.currentValue} ${widget.unit}',
                        style: TextStyle(
                            color: widget.color,
                            fontSize: 17,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text('Select period',
                  style: TextStyle(
                      color: darkGreen,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: ['Day', 'Week', 'Month'].map((period) {
                    final selected = selectedPeriod == period;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => selectedPeriod = period),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFE8F5E9)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(period,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: selected
                                      ? const Color(0xFF2E7D32)
                                      : Colors.black54,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.normal)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Measurement chart',
                  style: TextStyle(
                      color: darkGreen,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18)),
                child: Column(
                  children: [
                    SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _HistoryPainter(
                            values: values, lineColor: widget.color),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: labels
                          .map((label) => Text(label,
                              style: const TextStyle(
                                  color: Colors.black45, fontSize: 10)))
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Statistics',
                  style: TextStyle(
                      color: darkGreen,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _StatisticCard(
                      title: 'Minimum',
                      value: '${minValue.toStringAsFixed(1)} ${widget.unit}',
                      color: const Color(0xFF2196F3)),
                  const SizedBox(width: 9),
                  _StatisticCard(
                      title: 'Average',
                      value: '${average.toStringAsFixed(1)} ${widget.unit}',
                      color: const Color(0xFF2E7D32)),
                  const SizedBox(width: 9),
                  _StatisticCard(
                      title: 'Maximum',
                      value: '${maxValue.toStringAsFixed(1)} ${widget.unit}',
                      color: const Color(0xFFE67E22)),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Recent measurements',
                  style: TextStyle(
                      color: darkGreen,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18)),
                child: Column(
                  children: List.generate(values.length, (index) {
                    final reverseIndex = values.length - 1 - index;
                    final timeLabels = labels;
                    return Column(
                      children: [
                        ListTile(
                          dense: true,
                          leading: CircleAvatar(
                            radius: 17,
                            backgroundColor:
                                widget.color.withValues(alpha: 0.12),
                            child: Icon(Icons.show_chart,
                                size: 18, color: widget.color),
                          ),
                          title: Text(
                            selectedPeriod == 'Day'
                                ? 'Today · ${timeLabels[reverseIndex]}'
                                : selectedPeriod == 'Week'
                                    ? 'This week · ${timeLabels[reverseIndex]}'
                                    : 'This month · Day ${timeLabels[reverseIndex]}',
                            style: const TextStyle(
                                color: darkGreen,
                                fontSize: 12,
                                fontWeight: FontWeight.w600),
                          ),
                          trailing: Text(
                            '${values[reverseIndex].toStringAsFixed(1)} ${widget.unit}',
                            style: TextStyle(
                                color: widget.color,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (index != values.length - 1)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(14)),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        color: Color(0xFF2E7D32), size: 19),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'This page uses simulated measurements for the frontend preview. The values are not retrieved from real sensors.',
                        style: TextStyle(
                            color: Color(0xFF315B3B),
                            fontSize: 12,
                            height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatisticCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _StatisticCard(
      {required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 7),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(15)),
        child: Column(
          children: [
            Text(title,
                style: const TextStyle(color: Colors.black54, fontSize: 11)),
            const SizedBox(height: 7),
            Text(value,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _HistoryPainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;

  _HistoryPainter({required this.values, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    const left = 8.0, right = 8.0, top = 12.0, bottom = 12.0;
    final width = size.width - left - right;
    final height = size.height - top - bottom;
    final gridPaint = Paint()
      ..color = const Color(0xFFE8EEE8)
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = top + height * i / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), gridPaint);
    }

    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final range = (max - min).abs() < 0.001 ? 1.0 : max - min;
    final points = <Offset>[];

    for (var i = 0; i < values.length; i++) {
      final x = left + width * i / (values.length - 1);
      final y = top + height -
          ((values[i] - min) / range) * height;
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final area = Path.from(path)
      ..lineTo(points.last.dx, size.height - bottom)
      ..lineTo(points.first.dx, size.height - bottom)
      ..close();
    canvas.drawPath(
        area,
        Paint()
          ..color = lineColor.withValues(alpha: 0.10)
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..strokeWidth = 2.8
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);

    final pointPaint = Paint()..color = lineColor;
    for (final point in points) {
      canvas.drawCircle(point, 4, pointPaint);
      canvas.drawCircle(
          point,
          6,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(covariant _HistoryPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.lineColor != lineColor;
}

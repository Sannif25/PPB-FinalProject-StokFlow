import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import 'widgets.dart';

/// Batas atas sumbu Y yang rapi dan habis dibagi 4 (4 garis bantu).
int niceMax(int value) {
  final raw = math.max(value, 4);
  var q = (raw / 4).ceil();
  final mag = math.pow(10, (math.log(q) / math.ln10).floor()).toInt();
  for (final m in const [1, 2, 5, 10]) {
    if (q <= m * mag) {
      q = m * mag;
      break;
    }
  }
  return q * 4;
}

class ActivityChart extends StatelessWidget {
  const ActivityChart({super.key, required this.data});
  final FlowData data;

  @override
  Widget build(BuildContext context) {
    final top = niceMax([...data.incoming, ...data.outgoing].fold(0, math.max));
    final ticks = [for (var i = 4; i >= 0; i--) fmt(top * i ~/ 4)];
    final hasData = data.totalIn + data.totalOut > 0;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Pergerakan Stok', 'Tren stok masuk dan keluar'),
        const SizedBox(height: 7),
        Wrap(spacing: 12, children: [
          Legend('Stock In · ${fmt(data.totalIn)}', accent),
          Legend('Stock Out · ${fmt(data.totalOut)}', blue),
        ]),
        const SizedBox(height: 11),
        Semantics(
          label: 'Grafik pergerakan stok ${data.rangeText}',
          child: SizedBox(
            height: 130,
            child: Row(children: [
              SizedBox(
                width: 30,
                child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final t in ticks) Text(t, style: const TextStyle(fontSize: 9, color: muted)),
                ]),
              ),
              Expanded(
                child: hasData
                    ? CustomPaint(painter: FlowPainter(data, top), size: const Size.fromHeight(120))
                    : const Center(child: Text('Belum ada pergerakan stok pada periode ini.', style: TextStyle(color: muted, fontSize: 12))),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 4),
        if (data.labels.length > 1)
          Padding(
            padding: const EdgeInsets.only(left: 21),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (final l in data.labels) Text(l, style: const TextStyle(fontSize: 9, color: muted)),
            ]),
          ),
      ]),
    );
  }
}

class FlowPainter extends CustomPainter {
  FlowPainter(this.data, this.top);
  final FlowData data;
  final int top;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = border;
    for (var i = 0; i <= 4; i++) {
      final y = i * size.height / 4;
      if (i == 4) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      } else {
        for (double x = 0; x < size.width; x += 9) {
          canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width), y), grid);
        }
      }
    }

    void series(List<int> values, Color color) {
      if (values.length < 2) return;
      final step = size.width / (values.length - 1);
      double y(int v) => (1 - v / top) * size.height;
      final path = Path()..moveTo(0, y(values.first));
      for (var i = 1; i < values.length; i++) {
        final x = step * i;
        path.cubicTo(x - step * .57, y(values[i - 1]), x - step * .43, y(values[i]), x, y(values[i]));
      }
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: .25), color.withValues(alpha: .01)],
      ).createShader(Offset.zero & size);
      canvas.drawPath(area, Paint()..shader = shader);
      canvas.drawPath(path, Paint()..color = color..strokeWidth = 2..style = PaintingStyle.stroke);
    }

    series(data.incoming, accent);
    series(data.outgoing, blue);
  }

  @override
  bool shouldRepaint(FlowPainter old) => data != old.data || top != old.top;
}

class DonutPainter extends CustomPainter {
  DonutPainter(this.safe, this.low, this.empty);
  final int safe, low, empty;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(9);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11;
    canvas.drawOval(rect, pen..color = border);
    final total = safe + low + empty;
    if (total == 0) return;
    var start = -math.pi / 2;
    for (final (quantity, color) in [(safe, accent), (low, gold), (empty, slate)]) {
      final angle = quantity / total * 2 * math.pi;
      if (quantity > 0) {
        canvas.drawArc(rect, start, quantity == total ? angle : math.max(0.0, angle - .055), false, pen..color = color);
      }
      start += angle;
    }
  }

  @override
  bool shouldRepaint(DonutPainter old) => (safe, low, empty) != (old.safe, old.low, old.empty);
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';

List<Map<String, dynamic>> objectRows(dynamic value) {
  return (value as List)
      .map((item) => Map<String, dynamic>.from(item as Map))
      .toList();
}

class InsightCards extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final String title;
  final String? subtitle;
  final List<IconData> icons;
  final bool fillLastRow;
  const InsightCards({
    super.key,
    required this.items,
    this.title = 'Analisis & Tindak Lanjut',
    this.subtitle,
    this.fillLastRow = false,
    this.icons = const [
      Icons.emoji_events_outlined,
      Icons.insights_outlined,
      Icons.palette_outlined,
    ],
  });

  Widget buildCard(Map<String, dynamic> item, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: canvasColor,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: panelBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: coral),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                item['judul'] as String,
                style: const TextStyle(
                  color: coral,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 11),
          child: Divider(height: 1, color: panelBorder),
        ),
        for (final field in const [
          ('Temuan', 'temuan'),
          ('Interpretasi', 'makna'),
          ('Tindak lanjut', 'tindakan'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(color: ink, height: 1.55, fontSize: 14),
                children: [
                  TextSpan(
                    text: '${field.$1}: ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: item[field.$2] as String),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (subtitle == null)
        sectionTitle(title)
      else ...[
        DefaultTextStyle.merge(
          style: const TextStyle(
            color: ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          child: Text(title),
        ),
        const SizedBox(height: 5),
        Text(subtitle!, style: const TextStyle(color: mutedInk)),
        const SizedBox(height: 18),
      ],
      if (items.isEmpty)
        const Text('Analisis belum tersedia untuk pilihan ini.'),
      LayoutBuilder(
        builder: (context, box) {
          final columns = box.maxWidth >= 560
              ? 3
              : box.maxWidth >= 410
              ? 2
              : 1;
          return Column(
            children: [
              for (var start = 0; start < items.length; start += columns)
                Padding(
                  padding: EdgeInsets.only(top: start == 0 ? 0 : 14),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (
                          var col = 0;
                          col <
                              (fillLastRow
                                  ? math.min(columns, items.length - start)
                                  : columns);
                          col++
                        ) ...[
                          if (col > 0) const SizedBox(width: 14),
                          Expanded(
                            child: start + col < items.length
                                ? buildCard(
                                    items[start + col],
                                    icons[(start + col) % icons.length],
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class ShowroomTrend extends StatelessWidget {
  final List<Map<String, dynamic>> points;

  const ShowroomTrend({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    String compact(Map<String, dynamic> point) {
      final parts = (point['periode'] as String).split('-');
      const short = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      return '${short[int.parse(parts[1]) - 1]} ${parts[0]}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionTitle(
          points.isEmpty
              ? 'Tren Penjualan Bulanan'
              : 'Tren Penjualan Bulanan (${compact(points.first)} – ${compact(points.last)})',
        ),
        Expanded(
          child: Semantics(
            label: points
                .map((point) {
                  return '${periodLabel(point['periode'] as String)}: '
                      '${point['unit']} unit ${point['jenis']}';
                })
                .join('. '),
            child: CustomPaint(painter: _SalesPainter(points)),
          ),
        ),
        const SizedBox(height: 12),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 28,
          runSpacing: 6,
          children: [
            Text('●  Aktual Penjualan', style: TextStyle(color: coral)),
            Text('┄  Prediksi', style: TextStyle(color: teal)),
          ],
        ),
      ],
    );
  }
}

class _SalesPainter extends CustomPainter {
  final List<Map<String, dynamic>> points;

  _SalesPainter(this.points);

  int ordinal(String period) {
    final parts = period.split('-').map(int.parse).toList();
    return parts[0] * 12 + parts[1];
  }

  void drawText(
    Canvas canvas,
    String value,
    Offset position, {
    double width = 60,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: const TextStyle(color: ink, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: width);

    painter.paint(canvas, position);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final plot = Rect.fromLTWH(
      38,
      14,
      math.max(1.0, size.width - 74),
      math.max(1.0, size.height - 62),
    );

    final largest = points.fold<double>(
      0,
      (value, point) => math.max(value, (point['unit'] as num).toDouble()),
    );

    final top = math.max(4.0, (largest / 4).ceil() * 4.0);
    final start = ordinal(points.first['periode'] as String);

    final span = math.max(1, ordinal(points.last['periode'] as String) - start);

    Offset position(Map<String, dynamic> point) {
      return Offset(
        plot.left +
            (ordinal(point['periode'] as String) - start) / span * plot.width,
        plot.bottom - (point['unit'] as num) / top * plot.height,
      );
    }

    for (var i = 0; i <= 4; i++) {
      final y = plot.bottom - i / 4 * plot.height;

      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        Paint()..color = const Color(0xffe8edf0),
      );

      drawText(
        canvas,
        (top * i / 4).round().toString(),
        Offset(0, y - 6),
        width: 34,
      );
    }

    final positions = points.map(position).toList();
    final ordinals = points
        .map((point) => ordinal(point['periode'] as String))
        .toList();

    bool connected(int i) =>
        i > 0 && i < points.length && ordinals[i] == ordinals[i - 1] + 1;
    bool projected(int i) => points[i]['jenis'] == 'prediksi';

    double slope(int i) =>
        (positions[i].dy - positions[i - 1].dy) /
        (positions[i].dx - positions[i - 1].dx);

    // Flatten the tangent at a turning point to avoid inventing a peak or dip.
    final tangents = List<double>.generate(points.length, (i) {
      final before = connected(i) ? slope(i) : 0.0;
      final after = connected(i + 1) ? slope(i + 1) : 0.0;
      if (!connected(i)) return after;
      if (!connected(i + 1)) return before;
      return before * after > 0 ? 2 / (1 / before + 1 / after) : 0.0;
    });

    void curveTo(Path path, int i) {
      final from = positions[i - 1];
      final to = positions[i];
      final handle = (to.dx - from.dx) / 3;
      final lower = math.min(from.dy, to.dy);
      final upper = math.max(from.dy, to.dy);
      path.cubicTo(
        from.dx + handle,
        (from.dy + tangents[i - 1] * handle).clamp(lower, upper),
        to.dx - handle,
        (to.dy - tangents[i] * handle).clamp(lower, upper),
        to.dx,
        to.dy,
      );
    }

    final area = Path();
    final actualLine = Path();
    final forecastLine = Path();
    for (var i = 0; i < points.length; i++) {
      final current = positions[i];
      if (projected(i)) {
        if (connected(i)) {
          if (i == 1 || !projected(i - 1) || !connected(i - 1)) {
            final previous = positions[i - 1];
            forecastLine.moveTo(previous.dx, previous.dy);
          }
          curveTo(forecastLine, i);
        }
        continue;
      }

      if (connected(i) && !projected(i - 1)) {
        curveTo(area, i);
        curveTo(actualLine, i);
      } else {
        area.moveTo(current.dx, plot.bottom);
        area.lineTo(current.dx, current.dy);
        actualLine.moveTo(current.dx, current.dy);
      }
      if (!connected(i + 1) || projected(i + 1)) {
        area.lineTo(current.dx, plot.bottom);
        area.close();
      }
    }
    canvas.drawPath(area, Paint()..color = coral.withValues(alpha: .09));
    final linePaint = Paint()
      ..color = coral
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(actualLine, linePaint);
    linePaint.color = teal;
    for (final metric in forecastLine.computeMetrics()) {
      for (var offset = 0.0; offset < metric.length; offset += 10) {
        canvas.drawPath(
          metric.extractPath(offset, math.min(offset + 5, metric.length)),
          linePaint,
        );
      }
    }

    final labelStep = math.max(
      1,
      (points.length / math.max(2, plot.width / 53)).ceil(),
    );

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final current = positions[i];
      canvas.drawCircle(
        current,
        3.5,
        Paint()..color = projected(i) ? teal : coral,
      );

      if ((i % labelStep == 0 && i <= points.length - 1 - labelStep) ||
          i == points.length - 1) {
        final parts = (point['periode'] as String).split('-');

        drawText(
          canvas,
          '${months[int.parse(parts[1]) - 1].substring(0, 3)}'
          '\n${parts[0]}',
          Offset(current.dx - 15, plot.bottom + 10),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SalesPainter oldDelegate) => true;
}

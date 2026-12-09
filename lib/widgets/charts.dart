import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/api_models.dart';
import 'common.dart';

// ============================================================
// GRAFIK TREN AKTUAL DAN PREDIKSI
// ============================================================

class TrendChart extends StatelessWidget {
  final List<ActualPoint> actuals;
  final Forecast forecast;
  final double chartHeight;
  final bool showDetails;

  const TrendChart({
    super.key,
    required this.actuals,
    required this.forecast,
    this.chartHeight = 235,
    this.showDetails = true,
  });

  @override
  Widget build(BuildContext context) {
    final visible =
        actuals
            .where(
              (item) =>
                  item.period.compareTo(forecast.period) < 0 &&
                  item.status != 'provisional',
            )
            .toList()
          ..sort((a, b) => a.period.compareTo(b.period));

    final points = visible.length > 8
        ? visible.sublist(visible.length - 8)
        : visible;

    final parts = forecast.period.split('-').map(int.parse).toList();
    final previous = DateTime(parts[0], parts[1] - 1);

    final previousPeriod =
        '${previous.year}-${previous.month.toString().padLeft(2, '0')}';

    final adjacent = points.isNotEmpty && points.last.period == previousPeriod;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Tren Penjualan Bulanan & Prediksi (Unit)'),

        Semantics(
          label:
              'Grafik aktual dan prediksi. '
              'Prediksi ${periodLabel(forecast.period)} '
              '${forecast.units} unit.',
          child: SizedBox(
            height: math.max(120.0, chartHeight),
            width: double.infinity,
            child: CustomPaint(
              painter: _TrendPainter(
                points: points,
                forecast: forecast,
                adjacent: adjacent,
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        const Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 30,
            runSpacing: 8,
            children: [
              Text(
                '●  Data Aktual',
                style: TextStyle(color: Color(0xff168ff5), fontSize: 13),
              ),
              Text('┄  Prediksi', style: TextStyle(color: teal, fontSize: 13)),
            ],
          ),
        ),

        if (!adjacent && points.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Titik prediksi menunjukkan bulan terpilih. '
              'Bulan tanpa data aktual tidak dihubungkan.',
              style: TextStyle(fontSize: 12, color: Color(0xff647780)),
            ),
          ),

        if (showDetails)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text(
              'Lihat data grafik',
              style: TextStyle(fontSize: 13),
            ),
            children: [
              for (final point in points)
                ListTile(
                  dense: true,
                  title: Text(periodLabel(point.period)),
                  trailing: Text('${point.units} unit'),
                ),
              ListTile(
                dense: true,
                title: Text('${periodLabel(forecast.period)} · Prediksi'),
                trailing: Text('${forecast.units} unit'),
              ),
            ],
          ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<ActualPoint> points;
  final Forecast forecast;
  final bool adjacent;

  _TrendPainter({
    required this.points,
    required this.forecast,
    required this.adjacent,
  });

  int ordinal(String period) {
    final parts = period.split('-').map(int.parse).toList();
    return parts[0] * 12 + parts[1];
  }

  void drawLabel(
    Canvas canvas,
    String text,
    Offset position, {
    Color color = ink,
    double fontSize = 10,
    double maxWidth = 65,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: maxWidth);

    painter.paint(canvas, position);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTWH(
      36,
      18,
      math.max(1.0, size.width - 88),
      math.max(1.0, size.height - 66),
    );

    final maxValue = math.max(
      forecast.units.toDouble(),
      points.fold<double>(
        0,
        (largest, point) => math.max(largest, point.units.toDouble()),
      ),
    );

    final top = math.max(5.0, (maxValue / 5).ceil() * 5.0);

    final start = points.isEmpty
        ? ordinal(forecast.period) - 1
        : ordinal(points.first.period);

    final span = math.max(1, ordinal(forecast.period) - start);

    Offset position(String period, num value) {
      return Offset(
        plot.left + (ordinal(period) - start) / span * plot.width,
        plot.bottom - value / top * plot.height,
      );
    }

    final gridPaint = Paint()
      ..color = const Color(0xffe8edf0)
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = plot.bottom - i / 4 * plot.height;

      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);

      drawLabel(
        canvas,
        (top * i / 4).round().toString(),
        Offset(0, y - 6),
        maxWidth: 32,
      );
    }

    final actualPaint = Paint()
      ..color = const Color(0xff168ff5)
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke;

    final predictionPaint = Paint()
      ..color = teal
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke;

    final path = Path();
    final labelStep = size.width < 450 ? 3 : 2;

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final current = position(point.period, point.units);

      // Garis hanya menghubungkan aktual yang bulannya berurutan.
      final continuesPrevious =
          i > 0 && ordinal(point.period) - ordinal(points[i - 1].period) == 1;

      if (continuesPrevious) {
        path.lineTo(current.dx, current.dy);
      } else {
        path.moveTo(current.dx, current.dy);
      }

      canvas.drawCircle(current, 3.5, Paint()..color = actualPaint.color);

      if (i % labelStep == 0) {
        drawLabel(
          canvas,
          periodLabel(point.period),
          Offset(current.dx - 14, plot.bottom + 12),
          maxWidth: 60,
        );
      }
    }

    canvas.drawPath(path, actualPaint);

    final predictionPosition = position(forecast.period, forecast.units);

    // Garis putus-putus hanya dibuat jika aktual terakhir
    // tepat satu bulan sebelum bulan prediksi.
    if (adjacent && points.isNotEmpty) {
      final lastActual = position(points.last.period, points.last.units);

      final distance = (predictionPosition - lastActual).distance;

      if (distance > 0) {
        for (var offset = 0.0; offset < distance; offset += 10) {
          canvas.drawLine(
            Offset.lerp(lastActual, predictionPosition, offset / distance)!,
            Offset.lerp(
              lastActual,
              predictionPosition,
              math.min(1.0, (offset + 6) / distance),
            )!,
            predictionPaint,
          );
        }
      }
    }

    canvas.drawCircle(predictionPosition, 5, Paint()..color = teal);

    drawLabel(
      canvas,
      '${forecast.units}',
      Offset(
        predictionPosition.dx - 8,
        predictionPosition.dy < plot.top + 20
            ? predictionPosition.dy + 10
            : predictionPosition.dy - 22,
      ),
      color: teal,
      fontSize: 12,
    );

    drawLabel(
      canvas,
      periodLabel(forecast.period),
      Offset(predictionPosition.dx - 20, plot.bottom + 12),
    );
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) => true;
}

// ============================================================
// GRAFIK PREDIKSI PER TIPE MOBIL
// ============================================================

class SalesBars extends StatelessWidget {
  final List<({String type, int units})> cars;
  final Color color;
  final String emptyMessage;
  const SalesBars({
    super.key,
    required this.cars,
    required this.color,
    required this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (cars.isEmpty) return Text(emptyMessage);
    final sorted = [...cars]
      ..sort((a, b) {
        final units = b.units.compareTo(a.units);
        return units == 0 ? a.type.compareTo(b.type) : units;
      });
    final maxUnits = math.max(1, sorted.first.units);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final car in sorted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 90,
                  child: Text(
                    car.type,
                    style: const TextStyle(
                      color: mutedInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: car.units / maxUnits,
                    child: Container(
                      height: 13,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${car.units}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class ImportanceBars extends StatelessWidget {
  final List<Importance> data;

  const ImportanceBars({super.key, required this.data});

  String friendly(String name) {
    const labels = {
      'lag_1': 'Penjualan 1 bulan lalu',
      'lag_2': 'Penjualan 2 bulan lalu',
      'lag_3': 'Penjualan 3 bulan lalu',
      'lag_6': 'Penjualan 6 bulan lalu',
      'lag_12': 'Penjualan 12 bulan lalu',
      'rolling_mean_3': 'Rata-rata 3 bulan',
      'rolling_mean_6': 'Rata-rata 6 bulan',
      'bulan_sin': 'Pola musiman (sin)',
      'bulan_cos': 'Pola musiman (cos)',
      'Tahun': 'Tahun',
      'Bulan': 'Bulan',
      'Triwulan': 'Triwulan',
      'Tipe Mobil': 'Tipe Mobil',
    };

    return labels[name] ?? name;
  }

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Text('Detail faktor belum tersedia.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in data.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        friendly(item.name),
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(item.value * 100).toStringAsFixed(1).replaceAll('.', ',')}%',
                      style: const TextStyle(
                        color: mutedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                LinearProgressIndicator(
                  value: item.value.clamp(0.0, 1.0).toDouble(),
                  borderRadius: BorderRadius.circular(5),
                  minHeight: 7,
                  color: coral,
                  backgroundColor: const Color(0xffe9eef3),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

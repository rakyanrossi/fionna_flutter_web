import 'package:flutter/material.dart';

import '../models/api_models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import '../widgets/showroom_widgets.dart';

class PredictionScreen extends StatefulWidget {
  final ApiService api;
  final Metadata metadata;
  const PredictionScreen({
    super.key,
    required this.api,
    required this.metadata,
  });
  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  late String period = widget.metadata.firstForecast;
  String type = 'ALL';
  String? error;
  Forecast? result;
  Future<Json>? analysis;
  bool busy = false;

  Future<Json> loadAnalysis(Forecast forecast) => widget.api.get(
    '/api/prediction-context',
    {'period': forecast.period, 'tipe': type},
  );

  Future<void> predict() async {
    setState(() {
      busy = true;
      error = null;
      result = null;
      analysis = null;
    });
    try {
      final r = await widget.api.predict(period, type);
      if (mounted) {
        setState(() {
          result = r;
          analysis = loadAnalysis(r);
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void change(VoidCallback update) => setState(() {
    update();
    result = null;
    analysis = null;
    error = null;
  });

  Widget buildAnalysis(AsyncSnapshot<Json> snapshot, Forecast forecast) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Surface(child: Center(child: CircularProgressIndicator()));
    }
    if (snapshot.hasError) {
      return ErrorPanel(
        message: 'Analisis hasil prediksi belum dapat dimuat.',
        onRetry: () => setState(() => analysis = loadAnalysis(forecast)),
      );
    }
    if (!snapshot.hasData) {
      return const Surface(child: Center(child: CircularProgressIndicator()));
    }
    return Surface(
      child: InsightCards(
        items: objectRows(snapshot.requireData['insights']),
        title: 'Analisis Singkat Hasil Prediksi',
        subtitle:
            '${type == 'ALL' ? 'Semua tipe mobil' : type} · '
            '${periodLabel(forecast.period)}',
        fillLastRow: true,
        icons: const [
          Icons.compare_arrows_rounded,
          Icons.insights_outlined,
          Icons.event_available_outlined,
          Icons.stacked_line_chart,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = result;
    final label = periodLabel(shown?.period ?? period);
    final form = Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sectionTitle('Parameter Prediksi'),
          DropdownButtonFormField<String>(
            initialValue: type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tipe Unit Mobil'),
            items: [
              const DropdownMenuItem(
                value: 'ALL',
                child: Text('Semua tipe mobil'),
              ),
              for (final t in widget.metadata.types)
                DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: busy
                ? null
                : (v) {
                    if (v != null) change(() => type = v);
                  },
          ),
          const SizedBox(height: 20),
          PeriodPicker(
            value: period,
            enabled: !busy,
            onChanged: (v) => change(() => period = v),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: busy ? null : predict,
              icon: busy
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.bolt_outlined, size: 19),
              label: const Text(
                'PREDIKSI',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (widget.metadata.statuses[period] == 'confirmed') ...[
            const SizedBox(height: 12),
            const Text(
              'Periode ini sudah memiliki data aktual.',
              style: TextStyle(color: mutedInk),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(error!, style: const TextStyle(color: coral)),
          ],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Prediksi Penjualan Unit',
          style: TextStyle(
            color: ink,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -.65,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Proyeksi penjualan dan estimasi nilai A/R untuk periode yang dipilih.',
          style: TextStyle(color: mutedInk, fontSize: 15),
        ),
        const SizedBox(height: 24),
        FutureBuilder<Json>(
          future: analysis,
          builder: (context, snapshot) {
            final previous = snapshot.connectionState == ConnectionState.done
                ? (snapshot.data?['aktual_terakhir'])
                : null;
            return PanelPair(
              first: form,
              firstFlex: 33,
              secondFlex: 67,
              minWidth: 760,
              second: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PanelPair(
                    minWidth: 440,
                    alignHeight: true,
                    first: MetricCard(
                      title: 'Jumlah Penjualan · $label',
                      value: shown == null ? '— UNIT' : '${shown.units} UNIT',
                      color: coral,
                      caption: type == 'ALL' ? 'Semua tipe mobil' : type,
                      comparison: shown != null && previous is Json
                          ? _SalesChange(
                              actualPeriod: previous['periode'] as String,
                              actualUnits: (previous['unit'] as num).toInt(),
                              predictedUnits: shown.units,
                            )
                          : null,
                    ),
                    second: MetricCard(
                      title: 'Estimasi Pendapatan (A/R)',
                      value: shown == null ? '—' : billion(shown.revenue),
                      color: teal,
                      caption: shown == null ? label : rupiah(shown.revenue),
                    ),
                  ),
                  if (shown != null) ...[
                    const SizedBox(height: 16),
                    buildAnalysis(snapshot, shown),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SalesChange extends StatelessWidget {
  final String actualPeriod;
  final int actualUnits, predictedUnits;

  const _SalesChange({
    required this.actualPeriod,
    required this.actualUnits,
    required this.predictedUnits,
  });

  @override
  Widget build(BuildContext context) {
    final difference = predictedUnits - actualUnits;
    final (icon, color, tint, direction, sign) = switch (difference) {
      > 0 => (
        Icons.arrow_drop_up,
        const Color(0xff166534),
        const Color(0xffdcfce7),
        'Naik',
        '+',
      ),
      < 0 => (Icons.arrow_drop_down, coral, redTint, 'Turun', '−'),
      _ => (Icons.remove, mutedInk, canvasColor, 'Tetap', ''),
    };
    final change = actualUnits > 0
        ? '${(difference.abs() / actualUnits * 100).toStringAsFixed(1).replaceAll('.', ',')}%'
        : '${difference.abs()} unit';
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        Semantics(
          label: '$direction $change',
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17, color: color),
                  Text(
                    '$sign$change',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
        Text(
          'vs aktual ${periodLabel(actualPeriod)} ($actualUnits unit)',
          style: const TextStyle(color: mutedInk, fontSize: 13),
        ),
      ],
    );
  }
}

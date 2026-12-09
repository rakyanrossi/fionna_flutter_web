import 'package:flutter/material.dart';

import '../models/api_models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import '../widgets/charts.dart';
import '../widgets/showroom_widgets.dart';
import '../widgets/color_analytics_section.dart';

class DashboardScreen extends StatefulWidget {
  final ApiService api;
  final Metadata metadata;

  const DashboardScreen({super.key, required this.api, required this.metadata});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? overview;
  DateTime? selectedDate;
  List<Importance>? importance;

  String? error;
  String? importanceError;

  bool busy = true;
  int requestId = 0;
  final colorPanelKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    load();
    loadImportance();
  }

  Future<void> load() async {
    final id = ++requestId;

    setState(() {
      busy = true;
      error = null;
      overview = null;
    });

    try {
      final response = await widget.api.get(
        '/api/showroom-overview',
        selectedDate == null
            ? {}
            : {'as_of': selectedDate!.toIso8601String().substring(0, 10)},
      );

      if (mounted && id == requestId) {
        setState(() {
          overview = response;

          selectedDate ??= DateTime.parse(response['tanggal'] as String);
        });
      }
    } catch (e) {
      if (mounted && id == requestId) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted && id == requestId) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> loadImportance() async {
    setState(() {
      importance = null;
      importanceError = null;
    });

    try {
      final response = await widget.api.importance();

      if (mounted) {
        setState(() => importance = response);
      }
    } catch (e) {
      if (mounted) {
        setState(() => importanceError = e.toString());
      }
    }
  }

  Future<void> pickDate() async {
    if (selectedDate == null) return;

    final firstDate = DateTime.parse(
      overview?['batas_awal'] as String? ?? '2018-01-01',
    );

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate!,
      firstDate: firstDate,
      lastDate: DateTime(2027, 12, 31),
      helpText: 'Batas periode Dashboard',
      confirmText: 'Pilih',
      cancelText: 'Batal',
    );

    if (picked == null || !mounted) return;

    setState(() => selectedDate = picked);
    load();
  }

  Widget buildHeader() {
    final date = selectedDate;
    final dateText = date == null
        ? 'Memuat tanggal…'
        : '${date.day.toString().padLeft(2, '0')}-'
              '${date.month.toString().padLeft(2, '0')}-${date.year}';
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.start,
      spacing: 16,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dashboard Penjualan',
              style: TextStyle(
                color: ink,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -.65,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              overview == null
                  ? 'Dealer Daihatsu D540 / A'
                  : 'Aktual final ${periodLabel(overview!['periode_aktual'] as String)} · Dealer Daihatsu D540 / A',
              style: const TextStyle(color: mutedInk, fontSize: 15),
            ),
          ],
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: panelBorder),
            foregroundColor: ink,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          ),
          onPressed: busy || date == null ? null : pickDate,
          icon: const Icon(
            Icons.calendar_today_outlined,
            size: 17,
            color: coral,
          ),
          label: Text(
            dateText,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget buildFactors() => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionTitle('Faktor Penentu Penjualan'),
        if (importance != null)
          ImportanceBars(data: importance!)
        else if (importanceError != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Detail faktor belum tersedia.'),
              TextButton(
                onPressed: loadImportance,
                child: const Text('Coba lagi'),
              ),
            ],
          )
        else
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
        if ((overview!['sinyal'] as List).isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text(
              'Ringkasan Penjualan',
              style: TextStyle(fontSize: 14),
            ),
            children: [
              for (final signal in overview!['sinyal'] as List)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      signal as String,
                      style: const TextStyle(color: mutedInk),
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );

  Widget buildMetrics(List<Map<String, dynamic>> series) {
    final actual = overview!['periode_aktual'] as String;
    final actualLabel = periodLabel(actual);
    final parts = actual.split('-').map(int.parse).toList();
    final prior = DateTime(parts[0], parts[1] - 1);
    final previous = '${prior.year}-${prior.month.toString().padLeft(2, '0')}';
    final unit = (overview!['unit'] as num).toInt();
    String caption = 'Data aktual final';
    Widget? comparison;
    for (final point in series) {
      if (point['jenis'] == 'aktual' && point['periode'] == previous) {
        final last = (point['unit'] as num).toInt();
        final diff = unit - last;
        final change = diff == 0
            ? 'Tetap'
            : diff > 0
            ? 'Naik $diff unit'
            : 'Turun ${diff.abs()} unit';
        final percent = last == 0 || diff == 0
            ? ''
            : ' (${(diff.abs() / last * 100).toStringAsFixed(1).replaceAll('.', ',')}%)';
        caption =
            '$change$percent dibanding ${periodLabel(previous)} ($last unit)';
        comparison = _SalesChange(
          previousUnits: last,
          currentUnits: unit,
          caption: caption,
        );
        break;
      }
    }
    final ar = overview!['ar'] as num?;
    return PanelPair(
      alignHeight: true,
      minWidth: 560,
      first: MetricCard(
        title: 'Unit Terjual · $actualLabel',
        value: '$unit UNIT',
        color: coral,
        caption: caption,
        comparison: comparison,
      ),
      second: MetricCard(
        title: 'Nilai A/R Tercatat · $actualLabel',
        value: ar == null ? 'Belum lengkap' : billion(ar),
        color: teal,
        caption: ar == null
            ? "${overview!['ar_kosong']} transaksi tanpa nilai A/R"
            : rupiah(ar),
      ),
    );
  }

  Widget buildProjection(Map<String, dynamic>? projection) {
    if (projection == null) {
      return Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sectionTitle('Prediksi Penjualan per Tipe Mobil'),
            Text(
              overview!['proyeksi_error'] as String? ??
                  'Proyeksi per tipe tersedia untuk Januari 2026–Desember 2027.',
            ),
          ],
        ),
      );
    }
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sectionTitle('Prediksi Penjualan per Tipe Mobil'),
          Text(
            "${periodLabel(projection['periode'] as String)} · ${projection['total_prediksi_unit']} unit",
            style: const TextStyle(color: mutedInk),
          ),
          const SizedBox(height: 16),
          SalesBars(
            color: teal,
            emptyMessage: 'Prediksi per tipe belum tersedia.',
            cars: objectRows(projection['hasil_per_tipe'])
                .map(
                  (row) => (
                    type: row['tipe_mobil'] as String,
                    units: (row['prediksi_unit'] as num).toInt(),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget buildDetails() => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionTitle('Rincian Bulan Ini'),
        Text(
          "${periodLabel(overview!['periode_aktual'] as String)} · ${overview!['unit']} unit aktual",
          style: const TextStyle(color: mutedInk),
        ),
        const SizedBox(height: 16),
        SalesBars(
          color: coral,
          emptyMessage: 'Belum ada penjualan untuk periode ini.',
          cars: objectRows(overview!['rincian'])
              .map(
                (row) => (
                  type: row['tipe'] as String,
                  units: (row['unit'] as num).toInt(),
                ),
              )
              .toList(),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final data = overview;
    final projection = data?['proyeksi'] as Map<String, dynamic>?;
    final series = data == null
        ? <Map<String, dynamic>>[]
        : objectRows(data['tren']);
    const gap = SizedBox(height: 24);
    final colors = ColorAnalyticsSection(key: colorPanelKey, api: widget.api);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildHeader(),
        gap,
        if (busy)
          const Padding(
            padding: EdgeInsets.all(70),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (error != null)
          ErrorPanel(message: error!, onRetry: load)
        else if (data != null) ...[
          buildMetrics(series),
          gap,
          PanelPair(
            minWidth: 750,
            firstFlex: 59,
            secondFlex: 41,
            alignHeight: true,
            first: Surface(
              child: SizedBox(
                height: 314,
                child: ShowroomTrend(points: series),
              ),
            ),
            second: buildFactors(),
          ),
          gap,
          Surface(
            child: InsightCards(
              items: objectRows(data['insights']),
              title: 'Analisis & Tindak Lanjut Manajerial',
            ),
          ),
          gap,
          PanelPair(
            minWidth: 700,
            alignHeight: true,
            first: buildDetails(),
            second: buildProjection(projection),
          ),
          gap,
        ],
        // Keep the color section mounted when a different Dashboard month loads.
        colors,
      ],
    );
  }
}

class _SalesChange extends StatelessWidget {
  final int previousUnits;
  final int currentUnits;
  final String caption;

  const _SalesChange({
    required this.previousUnits,
    required this.currentUnits,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final difference = currentUnits - previousUnits;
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
    final change = previousUnits > 0
        ? '${(difference.abs() / previousUnits * 100).toStringAsFixed(1).replaceAll('.', ',')}%'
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
          caption,
          style: const TextStyle(color: mutedInk, fontSize: 13),
        ),
      ],
    );
  }
}
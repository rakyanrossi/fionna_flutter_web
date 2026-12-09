import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'common.dart';

class ColorAnalyticsSection extends StatefulWidget {
  final ApiService api;

  const ColorAnalyticsSection({super.key, required this.api});

  @override
  State<ColorAnalyticsSection> createState() => _ColorAnalyticsSectionState();
}

class _ColorAnalyticsSectionState extends State<ColorAnalyticsSection> {
  int? selectedYear;
  String selectedType = 'ALL';

  Map<String, dynamic>? result;
  String? error;

  bool busy = true;
  int requestId = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  List<Map<String, dynamic>> readRows(dynamic value) {
    return (value as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  String formatUnits(num value) {
    return value.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
  }

  String formatPercent(num value) {
    return '${value.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  Future<void> load() async {
    final currentRequest = ++requestId;

    setState(() {
      busy = true;
      error = null;
      result = null;
    });

    final query = <String, String>{'tipe': selectedType};

    if (selectedYear != null) {
      query['tahun'] = selectedYear.toString();
    }

    try {
      final response = await widget.api.get('/api/color-analysis', query);

      if (!mounted || currentRequest != requestId) return;

      setState(() {
        result = response;
        selectedYear = (response['tahun'] as num).toInt();
      });
    } catch (e) {
      if (!mounted || currentRequest != requestId) return;

      setState(() {
        error = e.toString();
      });
    } finally {
      if (mounted && currentRequest == requestId) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Widget buildFilters(double availableWidth) {
    final years = (result!['tahun_tersedia'] as List)
        .map((value) => (value as num).toInt())
        .toList();

    final types = readRows(result!['tipe_tersedia']);

    final yearWidth = availableWidth < 112 ? availableWidth : 112.0;
    final typeWidth = availableWidth < 205 ? availableWidth : 205.0;

    return Wrap(
      spacing: 10,
      runSpacing: 13,
      children: [
        SizedBox(
          width: yearWidth,
          child: DropdownButtonFormField<int>(
            key: ValueKey('warna-tahun-$selectedYear'),
            initialValue: selectedYear,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Tahun',
              isDense: true,
            ),
            items: [
              for (final year in years)
                DropdownMenuItem(value: year, child: Text('$year')),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value == null || value == selectedYear) {
                      return;
                    }

                    setState(() {
                      selectedYear = value;

                      // Daftar tipe bisa berbeda antar tahun.
                      selectedType = 'ALL';
                    });

                    load();
                  },
          ),
        ),
        SizedBox(
          width: typeWidth,
          child: DropdownButtonFormField<String>(
            key: ValueKey('warna-tipe-$selectedYear-$selectedType'),
            initialValue: selectedType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Tipe mobil',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(value: 'ALL', child: Text('Semua tipe')),
              for (final type in types)
                DropdownMenuItem(
                  value: type['value'] as String,
                  child: Text(type['label'] as String),
                ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value == null || value == selectedType) {
                      return;
                    }

                    setState(() {
                      selectedType = value;
                    });

                    load();
                  },
          ),
        ),
      ],
    );
  }

  Widget buildChart() {
    final chart = readRows(result!['chart']);
    if (chart.isEmpty) {
      return const Text('Belum ada transaksi untuk filter yang dipilih.');
    }

    const palette = [
      teal,
      Color(0xff368eb2),
      Color(0xff7e72b4),
      Color(0xffb87532),
      Color(0xffbf647e),
    ];
    final segments = [
      for (final (index, item) in chart.indexed)
        (
          label: item['label'] as String,
          units: formatUnits(item['unit'] as num),
          share: item['persen'] as num,
          color: switch (item['kind']) {
            'lainnya' => const Color(0xff8496a9),
            'kosong' => const Color(0xffc4cdd7),
            _ => palette[index % palette.length],
          },
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 14,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final segment in segments)
                    if (segment.share > 0)
                      Expanded(
                        flex: (segment.share * 100).round().clamp(1, 10000),
                        child: Tooltip(
                          message:
                              '${segment.label} · ${formatPercent(segment.share)}',
                          child: ColoredBox(color: segment.color),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 725
                ? 3
                : (box.maxWidth >= 470 ? 2 : 1);
            const gap = 10.0;
            final width = (box.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final segment in segments)
                  SizedBox(
                    width: width,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: canvasColor,
                        border: Border.all(color: panelBorder),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Icon(
                              Icons.circle,
                              size: 11,
                              color: segment.color,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Tooltip(
                                  message: segment.label,
                                  excludeFromSemantics: true,
                                  child: Text(
                                    segment.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${segment.units} unit · ${formatPercent(segment.share)}',
                                  style: const TextStyle(
                                    color: mutedInk,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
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

  Widget buildDetails() {
    final details = readRows(result!['rincian']);

    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(top: 4, bottom: 8),
      title: const Text(
        'Lihat seluruh label warna',
        style: TextStyle(
          color: teal,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final showBars = box.maxWidth >= 540;

            Widget cell(
              String text, {
              bool number = false,
              bool header = false,
            }) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
              child: Text(
                text,
                textAlign: number ? TextAlign.end : TextAlign.start,
                style: TextStyle(
                  color: header ? mutedInk : ink,
                  fontSize: header ? 13 : 14,
                  fontWeight: header || number
                      ? FontWeight.w600
                      : FontWeight.w400,
                  fontFeatures: number
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
              ),
            );

            return Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: panelBorder),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: {
                  0: const FlexColumnWidth(),
                  1: const FixedColumnWidth(66),
                  2: FixedColumnWidth(showBars ? 190 : 90),
                },
                border: const TableBorder(
                  horizontalInside: BorderSide(color: panelBorder),
                ),
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: canvasColor),
                    children: [
                      cell('Label warna', header: true),
                      cell('Unit', number: true, header: true),
                      cell('Persentase', number: true, header: true),
                    ],
                  ),
                  for (final (index, item) in details.indexed)
                    TableRow(
                      decoration: BoxDecoration(
                        color: index.isEven
                            ? Colors.white
                            : const Color(0xfff8fafc),
                      ),
                      children: [
                        cell(item['label'] as String),
                        cell(formatUnits(item['unit'] as num), number: true),
                        if (!showBars)
                          cell(
                            formatPercent(item['persen'] as num),
                            number: true,
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: ExcludeSemantics(
                                  child: LinearProgressIndicator(
                                    minHeight: 6,
                                    color: teal,
                                    backgroundColor: tealTint,
                                    borderRadius: BorderRadius.circular(4),
                                    value: ((item['persen'] as num) / 100)
                                        .clamp(0.0, 1.0)
                                        .toDouble(),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 74,
                                child: cell(
                                  formatPercent(item['persen'] as num),
                                  number: true,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Surface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 14,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Komposisi Warna Unit Terjual',
                        style: TextStyle(
                          color: ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (result != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          "${formatUnits(result!['total_unit'] as num)} unit · "
                          "${formatUnits(result!['jumlah_label_warna'] as num)} label warna",
                          style: const TextStyle(color: mutedInk),
                        ),
                      ],
                    ],
                  ),
                  if (result != null) buildFilters(constraints.maxWidth),
                ],
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Muat ulang data warna'),
                  ),
                ),
              ] else if (result != null) ...[
                if (selectedYear == 2026) ...[
                  const SizedBox(height: 6),
                  Text(
                    result!['keterangan_periode'] as String,
                    style: const TextStyle(color: mutedInk, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 16),
                buildChart(),
                const SizedBox(height: 12),
                if (readRows(result!['rincian']).isNotEmpty) buildDetails(),
              ],
            ],
          );
        },
      ),
    );
  }
}

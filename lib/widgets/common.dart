import 'package:flutter/material.dart';

const teal = Color(0xff08736e);
const green = Color(0xff08736e);
const coral = Color(0xffc8272d);
const canvasColor = Color(0xfff3f5f9);
const ink = Color(0xff202b3d);
const mutedInk = Color(0xff536277);
const panelBorder = Color(0xffdfe5ec);
const redTint = Color(0xffffebed);
const tealTint = Color(0xffe0f5f1);

const months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
String periodLabel(String p) {
  final parts = p.split('-');
  return '${months[int.parse(parts[1]) - 1]} ${parts[0]}';
}

String rupiah(num n) =>
    'Rp${n.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
String billion(num n) =>
    'Rp${(n / 1e9).toStringAsFixed(2).replaceAll('.', ',')} Miliar';
List<String> get periods => [
  for (var y = 2026; y <= 2027; y++)
    for (var m = 1; m <= 12; m++) '$y-${m.toString().padLeft(2, '0')}',
];

class Surface extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(23),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: panelBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0c20324b),
          blurRadius: 8,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class MetricCard extends StatelessWidget {
  final String title, value, caption;
  final Color color;
  final Widget? comparison;
  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    this.caption = '',
    this.comparison,
  });
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: panelBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0c20324b),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: ColoredBox(color: color, child: const SizedBox(width: 4)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 19, 20, 19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title.isNotEmpty)
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    color: mutedInk,
                    fontSize: 13,
                    letterSpacing: .6,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
              if (title.isNotEmpty) const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.7,
                  ),
                ),
              ),
              if (comparison != null) ...[
                const SizedBox(height: 12),
                comparison!,
              ] else if (caption.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  caption,
                  style: const TextStyle(
                    color: mutedInk,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class PeriodPicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;
  const PeriodPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    key: ValueKey('period-$value'),
    initialValue: value,
    isExpanded: true,
    decoration: const InputDecoration(
      labelText: 'Bulan prediksi',
      prefixIcon: Icon(Icons.calendar_month_outlined),
    ),
    items: periods
        .map((p) => DropdownMenuItem(value: p, child: Text(periodLabel(p))))
        .toList(),
    onChanged: enabled
        ? (v) {
            if (v != null) onChanged(v);
          }
        : null,
  );
}

class ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorPanel({super.key, required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.cloud_off_outlined, color: coral, size: 36),
        const SizedBox(height: 12),
        const Text(
          'Data belum dapat dimuat',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        SelectableText(message),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      ],
    ),
  );
}

Widget sectionTitle(String title) => Padding(
  padding: const EdgeInsets.only(bottom: 22),
  child: Text(
    title,
    style: const TextStyle(
      color: ink,
      fontSize: 18,
      fontWeight: FontWeight.w700,
    ),
  ),
);

/// Pairs related panels on wide screens and stacks them on smaller screens.
class PanelPair extends StatelessWidget {
  final Widget first;
  final Widget second;
  final double minWidth;
  final int firstFlex;
  final int secondFlex;
  final bool alignHeight;
  const PanelPair({
    super.key,
    required this.first,
    required this.second,
    this.minWidth = 650,
    this.firstFlex = 1,
    this.secondFlex = 1,
    this.alignHeight = false,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (box.maxWidth < minWidth) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 20), second],
        );
      }
      final row = Row(
        crossAxisAlignment: alignHeight
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.start,
        children: [
          Expanded(flex: firstFlex, child: first),
          const SizedBox(width: 20),
          Expanded(flex: secondFlex, child: second),
        ],
      );
      return alignHeight ? IntrinsicHeight(child: row) : row;
    },
  );
}

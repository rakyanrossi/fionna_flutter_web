import 'package:flutter/material.dart';

import 'models/api_models.dart';
import 'services/api_service.dart';
import 'screens/dashboard_screen.dart';
import 'screens/prediction_screen.dart';
import 'widgets/common.dart';

void main() => runApp(const ShowroomApp());

class ShowroomApp extends StatelessWidget {
  const ShowroomApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Daihatsu | Dealer D540 / A',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: canvasColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: coral,
        primary: coral,
        secondary: green,
      ),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xffdbe2ea)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xffdbe2ea), width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        ),
      ),
    ),
    home: const ShowroomShell(),
  );
}

class ShowroomShell extends StatefulWidget {
  final ApiService? api;
  const ShowroomShell({super.key, this.api});
  @override
  State<ShowroomShell> createState() => _ShowroomShellState();
}

class _ShowroomShellState extends State<ShowroomShell> {
  late final ApiService api = widget.api ?? ApiService();
  Metadata? metadata;
  String? error;
  int page = 0;
  final scrollController = ScrollController();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      metadata = null;
      error = null;
    });
    try {
      final m = await api.metadata();
      if (mounted) setState(() => metadata = m);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    if (widget.api == null) api.close();
    super.dispose();
  }

  Widget sidebar({bool drawer = false}) => Container(
    width: drawer ? 280 : 246,
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(right: BorderSide(color: panelBorder)),
    ),
    padding: const EdgeInsets.fromLTRB(16, 26, 16, 16),
    child: Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.directions_car_filled, color: coral, size: 23),
                    SizedBox(width: 8),
                    Text(
                      'DAIHATSU',
                      style: TextStyle(
                        color: coral,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6),
                Text(
                  'DEALER D540 / A',
                  style: TextStyle(
                    color: mutedInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: panelBorder),
          const SizedBox(height: 18),
          for (var i = 0; i < 2; i++) ...[
            ListTile(
              dense: true,
              minTileHeight: 44,
              minLeadingWidth: 20,
              horizontalTitleGap: 12,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              selected: page == i,
              selectedColor: coral,
              selectedTileColor: redTint,
              textColor: mutedInk,
              iconColor: mutedInk,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              leading: Icon(
                i == 0 ? Icons.grid_view_rounded : Icons.trending_up,
                size: 19,
              ),
              title: Text(
                i == 0 ? 'Dashboard' : 'Prediction',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: page == i ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              onTap: () {
                if (page != i && scrollController.hasClients) {
                  scrollController.jumpTo(0);
                }
                setState(() => page = i);
                if (drawer) Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = c.maxWidth >= 960;
      final content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null)
            ErrorPanel(message: error!, onRetry: load)
          else if (metadata == null)
            const Padding(
              padding: EdgeInsets.all(80),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            Offstage(
              offstage: page != 0,
              child: DashboardScreen(api: api, metadata: metadata!),
            ),
            Offstage(
              offstage: page != 1,
              child: PredictionScreen(api: api, metadata: metadata!),
            ),
          ],
        ],
      );
      return Scaffold(
        appBar: wide
            ? null
            : AppBar(
                title: const Text(
                  'DAIHATSU',
                  style: TextStyle(color: coral, fontWeight: FontWeight.bold),
                ),
                backgroundColor: Colors.white,
              ),
        drawer: wide
            ? null
            : Drawer(child: SafeArea(child: sidebar(drawer: true))),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide) sidebar(),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 36 : 18,
                  vertical: wide ? 28 : 22,
                ),
                child: content,
              ),
            ),
          ],
        ),
      );
    },
  );
}

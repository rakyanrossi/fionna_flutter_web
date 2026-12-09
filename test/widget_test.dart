import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fionna_flutter_web/main.dart';
import 'package:fionna_flutter_web/services/api_service.dart';
import 'package:fionna_flutter_web/models/api_models.dart';
import 'package:fionna_flutter_web/screens/prediction_screen.dart';

void main() {
  testWidgets('Mobile connection error is recoverable without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = ApiService(
      client: MockClient(
        (_) async => http.Response('{"detail":"offline"}', 503),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: ShowroomShell(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('Data belum dapat dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
    api.close();
  });
  testWidgets(
    'Prediction renders API result and clears it after changing selection',
    (tester) async {
      tester.view.physicalSize = const Size(1500, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = ApiService(
        client: MockClient(
          (r) async => http.Response(
            jsonEncode({
              'periode': r.url.queryParameters['period'],
              'total_prediksi_unit': 73,
              'total_estimasi_nilai_ar': 17130000000,
              'hasil_per_tipe': [],
              'bulan_rekursif': [],
              'aktual_sebelumnya_dipakai': [],
            }),
            200,
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PredictionScreen(
                api: api,
                metadata: Metadata(['TERIOS'], {'2026-03': 'confirmed'}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Switch), findsNothing);
      expect(find.text('73 UNIT'), findsNothing);
      await tester.tap(find.text('PREDIKSI'));
      await tester.pumpAndSettle();
      expect(find.text('73 UNIT'), findsOneWidget);
      await tester.tap(find.text('Semua tipe mobil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TERIOS').last);
      await tester.pumpAndSettle();
      expect(find.text('73 UNIT'), findsNothing);
      expect(find.text('— UNIT'), findsOneWidget);
      expect(tester.takeException(), isNull);
      api.close();
    },
  );
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fionna_flutter_web/main.dart';
import 'package:fionna_flutter_web/services/api_service.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(1366, 960)]) {
    testWidgets(
      'Dashboard real API fixture renders without overflow at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final fixture =
            jsonDecode(
                  File('test/fixtures/confirmed_april.json').readAsStringSync(),
                )
                as Map<String, dynamic>;
        final api = ApiService(
          client: MockClient(
            (r) async => http.Response(jsonEncode(fixture[r.url.path]), 200),
          ),
        );
        await tester.pumpWidget(MaterialApp(home: ShowroomShell(api: api)));
        await tester.pumpAndSettle();
        expect(find.text('73 UNIT'), findsOneWidget);
        expect(find.text('Faktor Penentu Penjualan'), findsOneWidget);
        expect(tester.takeException(), isNull);
        api.close();
      },
    );
  }
}

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fionna_flutter_web/services/api_service.dart';
import 'package:fionna_flutter_web/models/api_models.dart';

void main() {
  test(
    'Prediction sends chosen period and type without provisional switch',
    () async {
      final api = ApiService(
        client: MockClient((r) async {
          expect(r.url.path, '/api/predict');
          expect(r.url.queryParameters, {
            'period': '2026-06',
            'tipe': 'TERIOS',
          });
          return http.Response(
            jsonEncode({
              'periode': '2026-06',
              'total_prediksi_unit': 8,
              'total_estimasi_nilai_ar': 2000000000,
              'hasil_per_tipe': [
                {
                  'tipe_mobil': 'TERIOS',
                  'prediksi_unit': 8,
                  'estimasi_nilai_ar': 2000000000,
                },
              ],
              'bulan_rekursif': ['2026-04', '2026-05'],
              'aktual_sebelumnya_dipakai': [
                {'periode': '2026-01', 'status': 'confirmed'},
              ],
            }),
            200,
          );
        }),
      );
      final f = await api.predict('2026-06', 'TERIOS');
      expect(f.units, 8);
      expect(f.cars.single.type, 'TERIOS');
      expect(f.recursive.length, 2);
      api.close();
    },
  );
  test('API error is surfaced without substituting invented data', () async {
    final api = ApiService(
      client: MockClient(
        (_) async => http.Response(
          '{"detail":"batas prediksi demo sampai 2027-12"}',
          422,
        ),
      ),
    );
    await expectLater(
      api.predict('2028-01', 'ALL'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'detail',
          contains('2027-12'),
        ),
      ),
    );
    api.close();
  });
  test(
    'Initial period follows latest confirmed actual, ignoring provisional',
    () {
      final m = Metadata(
        ['TERIOS'],
        {
          '2026-01': 'confirmed',
          '2026-02': 'confirmed',
          '2026-03': 'confirmed',
          '2026-04': 'provisional',
        },
      );
      expect(m.firstForecast, '2026-04');
    },
  );
  test('One-hot model categories are summed without adding price', () {
    final values = Importance.parse({
      'fitur': [
        {'fitur': 'cat__Tipe Unit Model_TERIOS', 'importance': .1},
        {'fitur': 'cat__Tipe Unit Model_SIGRA', 'importance': .2},
        {'fitur': 'num__lag_1', 'importance': .7},
      ],
    });
    expect(values.first.name, 'lag_1');
    expect(values.last.name, 'Tipe Mobil');
    expect(values.last.value, closeTo(.3, .00001));
  });
}

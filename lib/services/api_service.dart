import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api_models.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  static const defaultBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );
  final String baseUrl;
  final http.Client _client;
  ApiService({http.Client? client, this.baseUrl = defaultBase})
    : _client = client ?? http.Client();

  Future<Json> get(String path, [Map<String, String> query = const {}]) async {
    final uri = Uri.parse(
      '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path',
    ).replace(queryParameters: query.isEmpty ? null : query);
    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 60));
      dynamic body;
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        throw ApiException('Respons server bukan JSON yang valid.');
      }
      if (response.statusCode != 200) {
        final detail = body is Map ? body['detail'] : null;
        throw ApiException(
          'API ${response.statusCode}: ${detail ?? 'Permintaan gagal.'}',
        );
      }
      if (body is! Map<String, dynamic>)
        throw ApiException('Format respons API tidak sesuai.');
      return body;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Server belum merespons. Coba ulangi setelah proses prediksi selesai.',
      );
    } on http.ClientException {
      throw ApiException(
        'Tidak dapat menghubungi FastAPI di $baseUrl. Pastikan backend aktif dan CORS mengizinkan http://localhost:5173.',
      );
    }
  }

  Future<Metadata> metadata() async =>
      Metadata.fromJson(await get('/api/metadata'));
  Future<DashboardData> dashboard(String period) async =>
      DashboardData.fromJson(await get('/api/dashboard', {'period': period}));
  Future<Forecast> predict(String period, String type) async =>
      Forecast.fromJson(
        await get('/api/predict', {'period': period, 'tipe': type}),
      );
  Future<List<Importance>> importance() async =>
      Importance.parse(await get('/api/feature-importance'));
  void close() => _client.close();
}

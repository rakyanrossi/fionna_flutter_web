typedef Json = Map<String, dynamic>;

List<Json> rows(dynamic value) =>
    (value as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
num number(Json j, String key) => j[key] as num;

class Metadata {
  final List<String> types;
  final Map<String, String> statuses;
  Metadata(this.types, this.statuses);
  factory Metadata.fromJson(Json j) => Metadata(
    List<String>.from(j['tipe_mobil'] as List),
    Map<String, String>.from(j['status_bulan'] as Map),
  );
  String get firstForecast {
    final confirmed =
        statuses.entries
            .where((e) => e.value == 'confirmed')
            .map((e) => e.key)
            .toList()
          ..sort();
    if (confirmed.isEmpty) return '2026-01';
    final parts = confirmed.last.split('-').map(int.parse).toList();
    final next = DateTime(parts[0], parts[1] + 1);
    final p = '${next.year}-${next.month.toString().padLeft(2, '0')}';
    return p.compareTo('2027-12') > 0 ? '2027-12' : p;
  }
}

class CarPrediction {
  final String type;
  final int units;
  final double revenue;
  CarPrediction(this.type, this.units, this.revenue);
  factory CarPrediction.fromJson(Json j) => CarPrediction(
    j['tipe_mobil'] as String,
    number(j, 'prediksi_unit').toInt(),
    number(j, 'estimasi_nilai_ar').toDouble(),
  );
}

class Forecast {
  final String period;
  final int units;
  final double revenue;
  final List<CarPrediction> cars;
  final List<String> recursive;
  final List<String> actualUsed;
  Forecast(
    this.period,
    this.units,
    this.revenue,
    this.cars,
    this.recursive,
    this.actualUsed,
  );
  factory Forecast.fromJson(Json j) => Forecast(
    j['periode'] as String,
    number(j, 'total_prediksi_unit').toInt(),
    number(j, 'total_estimasi_nilai_ar').toDouble(),
    rows(j['hasil_per_tipe']).map(CarPrediction.fromJson).toList(),
    List<String>.from(j['bulan_rekursif'] as List),
    rows(
      j['aktual_sebelumnya_dipakai'],
    ).map((r) => r['periode'] as String).toList(),
  );
}

class ActualPoint {
  final String period, status;
  final int units;
  ActualPoint(this.period, this.units, this.status);
  factory ActualPoint.fromJson(Json j) => ActualPoint(
    j['periode'] as String,
    number(j, 'jumlah_aktual_unit').toInt(),
    j['status'] as String,
  );
}

class DashboardData {
  final Forecast forecast;
  final List<ActualPoint> actuals;
  DashboardData(this.forecast, this.actuals);
  factory DashboardData.fromJson(Json j) => DashboardData(
    Forecast.fromJson({
      ...j,
      'total_prediksi_unit': j['prediksi_total_unit'],
      'total_estimasi_nilai_ar': j['estimasi_nilai_ar'],
      'hasil_per_tipe': j['per_tipe'],
    }),
    rows(j['tren_aktual']).map(ActualPoint.fromJson).toList(),
  );
}

class Importance {
  final String name;
  final double value;
  Importance(this.name, this.value);
  static List<Importance> parse(Json j) {
    final values = <String, double>{};
    for (final row in rows(j['fitur'])) {
      var name = (row['fitur'] as String).replaceFirst(RegExp(r'^[^_]+__'), '');
      if (name.startsWith('Tipe Unit Model')) name = 'Tipe Mobil';
      values[name] = (values[name] ?? 0) + number(row, 'importance').toDouble();
    }
    return values.entries.map((e) => Importance(e.key, e.value)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
  }
}

# TA Fionna — Flutter Web

Frontend Dashboard dan Prediction untuk backend FastAPI model Random Forest asli dari Colab. Susunan halaman mengikuti mockup DASHBOARD (3).jpg dan PREDICTION (2).jpg: sidebar putih, judul toska, kartu merah/hijau, grafik tren, kontribusi fitur, serta prediksi per tipe.

## Menjalankan di Windows / VS Code

1. Instal Flutter SDK stable dan extension **Flutter** dari Dart Code di VS Code bila belum ada. Python tidak menyertakan Flutter. Panduan resmi: https://docs.flutter.dev/install. Paket ini menggunakan `DropdownButtonFormField.initialValue`; gunakan Flutter **3.35 atau lebih baru**. Versi pengujian tercantum di VALIDASI.md.
2. Ekstrak ZIP. Letakkan folder `fionna_flutter_web` sebagai folder frontend di samping folder backend yang sudah berjalan. Jangan menimpa backend.
3. Buka folder `fionna_flutter_web` di VS Code (folder yang berisi `pubspec.yaml`).
4. Jalankan backend lama di terminal terpisah dari folder backend:

```powershell
.\.venv\Scripts\python.exe -m uvicorn main:app --reload --port 8000
```

5. Di terminal folder frontend, jalankan:

```powershell
flutter --version
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 5173
```

Atau gunakan **Run and Debug → Fionna Flutter Web**; konfigurasi VS Code sudah disertakan. Pertahankan kedua terminal tetap berjalan. Chrome akan membuka aplikasi di http://localhost:5173.

Jika `flutter` tidak dikenali, tambahkan folder `flutter\bin` ke PATH melalui instalasi Flutter lalu tutup dan buka kembali VS Code.

## Alamat backend dan CORS

Secara default frontend mengakses http://localhost:8000. Backend yang sudah dibuat mengizinkan http://localhost:5173 dan http://127.0.0.1:5173. Tetap gunakan port 5173 agar CORS sesuai.

Jika backend berada di alamat lain:

```powershell
flutter run -d chrome --web-hostname localhost --web-port 5173 --dart-define=API_BASE_URL=http://localhost:8000
```

Ganti URL setelah `API_BASE_URL=` dengan URL backend yang bisa dijangkau browser. Konfigurasi ini masuk pada saat kompilasi; hentikan dan jalankan ulang aplikasi setelah menggantinya. Untuk produksi HTTPS, backend juga harus HTTPS dan harus mengizinkan origin frontend. `localhost` pada browser pengguna selalu menunjuk komputer pengguna itu sendiri.

## Data dan perilaku

- Tidak ada data contoh atau angka prediksi yang ditanam pada aplikasi. Semua hasil berasal dari API.
- Januari–Maret 2026 harus sudah `confirmed` di `backend/data/status_bulan_2026.json`. Frontend membaca status tanpa mengubah file backend.
- Periode awal adalah bulan setelah aktual final terakhir (April 2026 untuk aktual final hingga Maret). Ini merupakan periode berdasarkan dataset, bukan otomatis bulan setelah tanggal hari ini.
- Rentang bulan Januari 2026–Desember 2027 mengikuti batas endpoint backend. Januari–Maret diberi keterangan prediksi retrospektif.
- Parameter `use_provisional` tidak ditampilkan atau dikirim. Default backend `false` menggunakan aktual confirmed secara otomatis.
- Model, training, dan pembentukan fitur tetap di FastAPI. Tidak ada training di Flutter.
- Harga pada mockup bukan fitur Random Forest asli. Bagian faktor penjualan memakai `/api/feature-importance`, bukan menggambar kontribusi harga yang tidak tersedia. Kategori one-hot tipe mobil dijumlahkan; lima fitur terbesar ditampilkan.
- Label Estimasi Pendapatan disertai keterangan bahwa nilainya adalah estimasi A/R dari harga median Jan–Mar 2026, bukan kepastian omzet.
- Grafik menampilkan maksimal delapan bulan aktual sebelum bulan target dan satu prediksi target. Garis prediksi hanya menghubungkan bulan berurutan; bulan yang datanya tidak tersedia tidak dibuat-buat. Tabel data grafik dapat dibuka.
- Pemilihan tipe/bulan baru menghapus hasil lama agar tidak terbaca sebagai hasil untuk pilihan baru.
- Sidebar memakai teks DAIHATSU; logo grafis resmi belum tersedia sebagai aset terpisah.

## Endpoint

| Fungsi | Endpoint |
| --- | --- |
| Tipe mobil dan status aktual | `GET /api/metadata` |
| Ringkasan, aktual, prediksi per tipe | `GET /api/dashboard?period=YYYY-MM` |
| Kontribusi fitur model | `GET /api/feature-importance` |
| Prediksi pilihan pengguna | `GET /api/predict?period=YYYY-MM&tipe=ALL` |

## Struktur

```text
lib/
  main.dart
  models/api_models.dart
  services/api_service.dart
  screens/dashboard_screen.dart
  screens/prediction_screen.dart
  widgets/common.dart
  widgets/charts.dart
test/
web/index.html
```

## Memeriksa dan membuat build

```powershell
flutter analyze
flutter test
flutter build web --dart-define=API_BASE_URL=http://localhost:8000
```

Build berada di `build/web`. Jangan membuka `index.html` langsung lewat File Explorer; jalankan melalui server HTTP atau gunakan `flutter run`. ZIP berisi source, bukan Flutter SDK maupun salinan model/backend.

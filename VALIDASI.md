# Catatan validasi

Dikerjakan 2 November 2026. Flutter 3.47.9 stable, Dart 3.13.7, backend pengujian Python 3.12 dengan scikit-learn 1.6.1.

## Pemeriksaan

- Analisis statis Dart untuk `lib` dan `test`: tanpa masalah.
- Delapan tes otomatis: parameter API tanpa opsi provisional, propagasi pesan API, pemilihan periode setelah aktual confirmed, agregasi kategori fitur, pesan koneksi gagal pada layar sempit, hasil prediksi dan penghapusan hasil lama, Dashboard pada 390×844 dan 1366×960.
- Kompilasi release Flutter Web dengan alamat FastAPI `http://localhost:8000`.
- Backend ZIP asli lolos `smoke_test.py`: file model asli, 13 fitur, prediksi Januari 2026 83 unit, 864 observasi historis, 250 unit aktual D540.
- Pengujian FastAPI melalui TestClient dengan keputusan Januari–Maret 2026 confirmed diterapkan hanya pada proses pengujian. Prediksi April 2026: 73 unit, estimasi A/R Rp17.131.250.000, sembilan tipe mobil, tiga bulan aktual confirmed dipakai, tanpa bulan perantara rekursif. Hasil mode provisional true dan false sama untuk data final tersebut.
- Pemeriksaan browser Chrome: Dashboard, grafik, navigasi Prediction, dan hasil semua tipe April 2026 ditampilkan. Browser pengujian menggunakan respons yang direkam dari backend asli; model tidak dijalankan dalam server pratinjau browser. Rekaman untuk tes tersimpan di `test/fixtures/confirmed_april.json` dan tidak dipakai aplikasi produksi.

## Batas validasi

Koneksi langsung dari frontend ke backend di laptop pengguna belum dapat diuji dari lingkungan ini. Jalankan kedua server sesuai README lalu pastikan hasil April sama. Tidak ada deployment publik, perubahan file model, ataupun pelatihan ulang. Logo resmi belum disertakan sebagai aset terpisah; sidebar memakai teks merek.

Periode dan batas prediksi mengikuti dataset serta endpoint backend, bukan tanggal kalender hari ini. Estimasi nilai A/R bukan kepastian omzet.

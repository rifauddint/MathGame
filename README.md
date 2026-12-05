# Pulau Matematika Ajaib (MathIsland)

Aplikasi game edukasi matematika **2.5D/3D Isometrik** berbasis **Flutter (Android)** dengan konsep petualangan pulau & jembatan ajaib, **kurikulum kelas yang dapat diatur** (default: **Kelas 5 SD**), **Mode Anak**, dan **Mode Orang Tua (Laporan Belajar + Pengaturan Materi)** yang dilindungi PIN.

## Fitur Utama

### 1. Mode Anak — Petualangan Pulau 2.5D/3D
- **Peta Pulau Isometrik 2.5D Interaktif**: Pulau-pulau terapung di atas lautan beranimasi, jembatan kristal penghubung, dan avatar petualang.
- **Gameplay Membangun Jembatan**: Setiap jawaban benar memasang papan jembatan kristal 3D untuk menyeberangi jurang menuju peti harta.
- **Visualisasi Matematika 2.5D/3D Interaktif**:
  - **Tumpukan Kubus & Balok 3D Isometrik** (ketuk bangun 3D untuk menyorot lapisan atas).
  - **Balok Pecahan Berwarna** untuk membandingkan & menjumlahkan pecahan.
  - **Lintasan Kapal Kecepatan-Jarak-Waktu**.
  - **Diagram Batang** untuk pengolahan data & rata-rata.
- **Sistem Motivasi**: Bintang (1–3 per level), kombo streak, misi harian, ruang trofi & koleksi lencana, serta tombol **Petunjuk** agar anak tetap belajar saat kesulitan.

### 2. Kurikulum Default: Kelas 5 SD (Dapat Diatur)
Secara default aplikasi disetel ke **Kelas 5 SD** dengan 5 pulau/topik utama:
1. **Pulau Kristal** — Bilangan Cacah hingga 100.000, KPK & FPB
2. **Pulau Kue Ajaib** — Pecahan & Desimal
3. **Pulau Kubus 3D** — Volume Kubus & Balok 3D
4. **Pulau Balap Angin** — Kecepatan, Jarak, Waktu & Debit
5. **Pulau Peta Bintang** — Skala Peta & Pengolahan Data

Tersedia juga paket **Kelas 4 SD** dan **Kelas 6 SD** di `lib/data/curriculum_registry.dart` yang dapat diganti langsung dari Mode Orang Tua.

### 3. Mode Orang Tua (PIN Default: `1234`)
- **Laporan Belajar**:
  - Ringkasan akurasi total, jumlah soal, waktu belajar, dan streak harian.
  - **Rekomendasi Belajar Otomatis** berdasarkan topik terlemah atau topik berikutnya.
  - Grafik aktivitas 7 hari terakhir.
  - Penguasaan per topik (`Kuat`, `Berkembang`, `Perlu Latihan`) + rata-rata detik per soal.
  - Riwayat sesi terbaru.
- **Pengaturan Kelas & Materi**:
  - Ganti tingkat kelas (`Kelas 4 SD`, `Kelas 5 SD`, `Kelas 6 SD`).
  - Aktifkan/nonaktifkan topik tertentu (misalnya fokus latihan Pecahan & Volume Kubus saja).
  - Atur tingkat kesulitan (`Mudah`, `Sedang`, `Tantangan`), jumlah soal per misi, target harian, ubah PIN, atau reset progres.

## Menjalankan & Build Android APK

```bash
flutter pub get
flutter test
flutter run                 # Jalankan di perangkat/emulator Android
flutter build apk --debug   # Build APK debug
flutter build apk --release # Build APK release
```

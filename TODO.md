# TODO & Roadmap — Pulau Matematika Ajaib (`MathGame`)

Dokumen ini merangkum progres terbaru dan daftar pekerjaan lanjutan agar pengembangan bisa dilanjutkan dengan mulus baik di lokal maupun via remote/cloud.

---

## Sudah Selesai (Done)

### 1. Mode Mini-Game **Wonder 2.5D** (*Mario-Wonder-Inspired Side-Scroller*)
- [x] **Engine & Physics Pro** ([wonder_adventure_screen.dart](lib/screens/wonder_adventure_screen.dart), [wonder_level_builder.dart](lib/game/wonder_level_builder.dart)):
  - Coyote time (`0.12s`), jump buffering (`0.12s`), variable jump height, asymmetric fall gravity (`1.55x`), apex hang, dan look-ahead camera.
  - Game loop 60 FPS mulus memakai `ValueNotifier` + `CustomPaint(repaint: ...)` (tidak rebuild `Scaffold` tiap frame) dan tracking tombol `Set<LogicalKeyboardKey>`.
  - Loading gate (`_assetsReady`) sehingga tidak ada kedipan bentuk primitif saat awal masuk stage.
- [x] **Desain Level 2 Bagian Terpisah (Nol Tabrakan Soal vs Platforming)**:
  - **Bagian A (Area Parkour)**: 5 pola dinamis bergilir per zona & level (*Tangga Trampolin*, *Jembatan Langit + Wonder Flower*, *Lift Kristal + Cincin Turbo*, *Lompatan Awan Rapuh*, *Taman Trampolin Ganda*).
  - **Bagian B (Arena Jawab Soal)**: 3 variasi panggung statis (*Lengkungan Klasik*, *Podium Kembar*, *Teras Kiri–Kanan*), bebas dari platform bergerak, slime, trampolin, & cincin turbo.
  - **5 Tema Biome per Level (Lv 1–5)**: *Pantai Cerah*, *Senja Emas*, *Langit Awan*, *Malam Berbintang*, *Puncak Pelangi*.
- [x] **Aset PixelLab Kohesif & Hemat Token** (semua statis di `assets/sprites/`, **0 API call saat runtime**):
  - **3 Karakter Humanoid 92×92 Seragam (4 State: `idle` 4f, `walk` 8f, `jump` 4f, `hurt` 4f)**:
    - Bima (`explorer_states_spritesheet.png`), Lina (`lina_states_spritesheet.png`), Robo-Pi (`robopi_states_spritesheet.png`).
  - **Profil & Edit Karakter** ([character_profile_dialog.dart](lib/widgets/character_profile_dialog.dart)): ganti nama & pilih karakter dengan preview animasi jalan langsung.
  - **2 Sidescroller Tileset 32×32**: `island_ground_tileset.png` & `sky_platform_tileset.png`.
  - **Pixel-Art Sky Backdrop & Map Objects**: `wonder_sky_bg.png`, `gate_arch.png` (animasi tenggelam mulus saat terbuka), `grass_tree.png`, `cloud_platform.png`, `props_spritesheet.png` (`bounce_pad`, `crystal_gate`, `island_tree`, `booster_ring`), `wonder_spritesheet.png` (slime, koin, Wonder Flower, peti harta).
- [x] **Visual Soal di Langit (`MathVisualWidget`)**:
  - Kartu awan `Gambar Soal` muncul otomatis di pojok kanan atas untuk soal bergambar (kubus 3D, bangun datar 2D, pecahan, diagram batang, lintasan kecepatan) dengan tombol lipat/buka.
- [x] **Papan Coret-Coret / Math Scratchpad** ([math_scratchpad_sheet.dart](lib/widgets/math_scratchpad_sheet.dart)):
  - Kanvas kertas kotak-kotak matematika untuk corat-coret hitung bersusun, tersedia di **kedua mode** (tombol `Coretan` di Jembatan Ajaib / non-game & ikon `✏️` di Wonder 2.5D).
  - Dilengkapi 4 warna tinta, ukuran tipis/tebal, penghapus, undo, bersihkan semua, menampilkan teks soal aktif, dan otomatis reset saat pindah soal berikutnya.
- [x] **Ikon Aplikasi PixelLab, Virtual Joystick, BGM & Action SFX**:
  - Ikon aplikasi pixel-art pulau matematika (`assets/icon/app_icon.png`) terpasang ke seluruh `mipmap-*` Android & icon Web.
  - Virtual Joystick horizontal halus + tombol `LOMPAT` di Wonder 2.5D.
  - BGM chiptune tropis looping (`bgm_island.wav`) + SFX spesifik tiap aksi (`coin`, `boing`, `boost`, `wonder`, `hurt`, `jump`, `correct`, `wrong`, `victory`) dengan tombol mute di HUD.
  - Jarak parkour antar soal diperluas (`zoneWidth = 1480`, area parkour ~840px) dengan *safe spawn runway* (nol bounce pad di titik spawn awal) dan UI banner/gambar soal terpisah rapi dengan tombol `✕` besar.
- [x] **Offline SFX & Layout Responsif**:
  - Terintegrasi dengan `SoundService` (`jump`, `correct`, `wrong`, `victory`, `tap`) dan tombol mute dari `origin/main`.
- [x] **Automated Tests & Skills**:
  - Workspace skills terpasang: `.agents/skills/2d-games/SKILL.md` & `.agents/skills/platformer/SKILL.md`.
  - `flutter analyze`: 0 issues; `flutter test`: **12/12 lulus** (`test/widget_test.dart` + `test/wonder_level_test.dart` yang mengaudit fisika lompat, headroom blok, jangkauan platform, safe spawn, 5 biome, Wonder coins, & nol tabrakan Arena Soal).

---

## TODO — Pekerjaan Lanjutan (Next Steps)

### Prioritas Tinggi (UX & Gameplay Polish)
- [x] **Responsivitas HP Kecil untuk Kartu Awan `Gambar Soal` + Zoom Modal**:
  - Kartu awan `Gambar Soal` dilengkapi tombol tutup `✕` besar dan **Zoom Modal (`🔍`)** saat di-tap.
- [x] **Tombol Pause & Ulangi Stage di Wonder 2.5D**:
  - Menu Jeda (`⏸`) dengan opsi Lanjut Main, Ganti Karakter, Ulangi Level, Switch Kontrol Joystick/Tombol, dan Kembali ke Peta.
- [x] **Variasi SFX & BGM Seamless + BGM Khusus Wonder Mode**:
  - `bgm_island.wav` (loop halus tanpa klik) + `bgm_wonder.wav` (musik cepat & magis khusus saat Wonder Mode aktif), serta SFX khusus koin, trampolin, turbo, hurt, wonder, dengan audio focus non-eksklusif.
- [x] **Integrasi Koin Wonder 2.5D ke Progres & Hadiah**:
  - Total koin bintang Wonder 2.5D tersimpan permanen di `AppState` & membuka lencana **Kolektor Koin Wonder** di Ruang Trofi.

### Prioritas Menengah (Variasi Konten & Tantangan)
- [x] **Variasi Musuh Tambahan (Lv 3–5)**:
  - Ditambahkan **Kepiting Pantai** (*crab*) dan **Burung Awan Terbang** (*cloudBird*) di area parkour Lv 3–5 (tetap di luar Arena Soal).
- [x] **Stage 5 Mini-Boss Pulau (*Guardian Pulau*)**:
  - Guardian Pulau dengan bar hati (`❤️`) hadir di ujung Lv 5; setiap jawaban benar melemahkan Guardian hingga kalah dan membuka Peti Harta Raksasa (`+30` koin bonus).
- [x] **Opsi Pengaturan Kontrol (Joystick vs Tombol Kiri/Kanan)**:
  - Tersedia toggle **Kontrol Joystick** langsung di Menu Jeda (tersimpan permanen di `GameSettings.useJoystick`).
- [x] **Fix Parallax Sky Smoothness**:
  - Background langit pixel-art memakai `FilterQuality.low` + koordinat floor integer agar bergulir mulus tanpa efek *jaggy*.

### Update v2 (Konten & Fitur Baru)
- [x] **PixelLab Enemy & Boss Sprite Sheet (`enemies_spritesheet.png`)**:
  - Sprite pixel-art 64×64 untuk **Kepiting Pantai** (`crab`), **Burung Awan** (`cloud_bird`), dan **Guardian Pulau** (`guardian_boss`) terpasang di `WonderWorldPainter`.
- [x] **Toko Hadiah Koin Bintang & Efek Jejak Hero**:
  - Toko Koin di `TrophyRoomScreen` dengan 4 kosmetik jejak lari (*Jejak Bintang*, *Jejak Pelangi*, *Kristal Es*, *Mahkota Aura*) yang langsung tampil real-time di Wonder 2.5D.
- [x] **Mode Latihan Kilat 60 Detik (*Time Attack Arcade*)**:
  - Mode adu cepat 60 detik (`lib/screens/time_attack_screen.dart`) dengan combo multiplier (`2x`/`3x`), bonus `+2 detik` tiap 3-streak, Papan Coret-Coret, hadiah koin bintang, dan Rekor Tertinggi permanen.
- [x] **Level Design Overhaul Ala *Super Mario Wonder* (*Kishōtenketsu*, Per-Bab & Replay Variety)**:
  - **16 Setpiece Parkour** terbagi dalam 5 tingkat kesulitan (*Lv 1 Santai ★* hingga *Lv 5 Boss Gauntlet ★★★★★*), 4 pola Arena Soal, **Jurang Air (`WonderWaterGap`)** dengan *respawn* aman ramah anak, **Duri Kristal (`WonderSpike`)**, jalur atas/bawah (*High/Low Route*), dan koin parabola pemandu.
  - **Variasi Antar Bab (`topicId`) & Tiap Main Ulang (`runSeed`)**: setiap bab punya rotasi biome & karakter mekanik berbeda, dan setiap kali main ulang di level yang sama susunan pola otomatis berubah segar.
- [x] **Duel Boss Interaktif Lv 5 (*Guardian Pulau*)**:
  - Arena Boss khusus setelah gerbang terakhir (2 trampolin jamur + panggung langit tengah + Boss HP Bar `👑 GUARDIAN PULAU ❤️❤️❤️`).
  - AI Boss 3 fase dengan peringatan `⚠️ AWAS!`, serangan *Shockwave Orb* & *Ground Slam*, fase pusing `💫 INJAK SEKARANG!`, serta 2 cara serang: **Mario Stomp** atau **Bintang Sinar (`⭐`)**.

---

## Roadmap v3 — Selesai (Done)

### A. Kustomisasi Karakter, Pet & Rumah Petualang (PixelLab)
- [x] **1. Rumah Pohon Petualang (*My Island Room*) + Dekorasi Furnitur PixelLab**:
  - Layar khusus **🏡 Rumahku** (`lib/screens/my_room_screen.dart`) dengan ruangan kayu tropis pixel-art (`room_bg.png` + `room_furniture_spritesheet.png`).
  - Anak bisa membeli & menata/memasang perabotan dari koin: *Kasur Gantung Pelaut*, *Akuarium Ikan Tropis*, *Teleskop Bintang*, *Rak Buku & Piala*, *Tanaman Kristal*, dan *Karpet Pelangi*.
  - Karakter aktif tampil berjalan/bersantai hidup di dalam kamar bersama hewan peliharaannya.
- [x] **2. Aksesoris Karakter (*Paperdoll Gear* PixelLab)**:
  - Sprite aksesoris transparan (`hero_gear_spritesheet.png`) yang menempel presisi mengikuti arah hadap, lompatan, & *squash-and-stretch* untuk ketiga karakter (**Bima, Lina, Robo-Pi**), tampil di **Rumahku** maupun saat lari di **Wonder 2.5D**:
    - 🏴‍☠️ *Topi Kapten Bajak Laut*, 🧙 *Topi Penyihir Bintang*, 🚀 *Tas Jetpack Turbo*, 🪽 *Sayap Kristal*.
- [x] **3. Hewan Peliharaan Pendamping (*Pixel Pet Companion*)**:
  - Sprite peliharaan lucu (`pets_spritesheet.png`: 🐱 *Koko Kucing Pulau*, 🐉 *Puff Naga Kecil*, 🤖 *Bit Robot Bintang*) yang **ikut berlari & melompat mengekor di belakang hero** di *Wonder 2.5D* serta bermain di dalam **Rumahku**.
- [x] **4. Upgrade Toko Koin Multi-Kategori**:
  - Toko Hadiah Koin di `TrophyRoomScreen` dengan 5 tab kategori: **🎩 Aksesoris**, **🐾 Pet**, **🛋️ Kamar**, **🪂 Badge**, dan **✨ Jejak**.

### B. Gameplay & Variasi *Wonder 2.5D*
- [x] **5. Sistem *Wonder Badge* Kemampuan Aktif**:
  - Pasang 1 lencana kemampuan: 🪂 *Topi Parasut* (melayang pelan saat tahan lompat), 🧲 *Magnet Koin*, 🛡️ *Perisai Gelembung* (kebal 1× salah tabrak tiap zona), atau ⚡ *Sepatu Dash*.
- [x] **6. Variasi *Wonder Effect* (3 Mode Kejutan)**:
  - Saat menyentuh *Wonder Flower*, efek diacak antara: 🌟 *Hujan Bintang Koin dari Langit*, 🎈 *Gravitasi Bulan*, atau 🚀 *Mode Mega Hero* (membesar 1.36× & kebal menabrak musuh/duri).

### C. Edukasi Pintar & Mode Sosial
- [x] **7. Bank Soal Sulit & Pembahasan Langkah demi Langkah (*Smart Mistake Review*)**:
  - `lib/screens/mistake_review_screen.dart` mencatat soal yang pernah dijawab salah, menyediakan tombol latihan **🎯 Sulit**, Papan Coret-Coret, serta pembahasan runtut (`+8 Koin` per soal ditaklukkan).
- [x] **8. Peti Hadiah Misi Harian (*Daily Quest Chest*)**:
  - Saat target Misi Harian penuh, tombol **🎁 Klaim!** muncul di strip Misi Harian untuk membuka peti bonus **`+35 Koin Bintang`**.
- [x] **9. Mode Duel 2 Pemain di 1 Layar (*Split-Screen Math Tug-of-War*)**:
  - `lib/screens/duel_battle_screen.dart`: mode 2 pemain (layar terbelah atas-bawah 180° di HP / kiri-kanan di tablet) adu cepat jawab soal yang sama dalam mini-game tarik tambang (`+20 Koin` bonus).

## Roadmap v4 — Game Modes & Room Customization (Done)
- [x] **Kustomisasi *Rumahku* Bebas (Drag & Drop Furnitur + 3 Tema Ruangan PixelLab)**:
  - Geser posisi furnitur langsung di kanvas kamar + tema *Rumah Pohon*, *Kabin Bajak Laut*, dan *Kamar Luar Angkasa*.
- [x] **Mode *Endless Sky Run* (`lib/screens/endless_run_screen.dart`)**:
  - Auto-runner 2D dengan *double-jump*, duri kristal, Gerbang Matematika 2 Jalur, & rekor jarak (`m`).
- [x] **Mini-Game *Tangkap Meteor Angka* (`lib/screens/meteor_catcher_screen.dart`)**:
  - Geser karakter kiri-kanan menangkap meteor jawaban benar di langit berbintang + rekor skor permanen.
- [x] **3 Koin Kristal Rahasia (`💎`) per Stage & 3 Variasi Boss Unik per Pulau**:
  - Tiap stage Wonder 2.5D menyembunyikan 3 Koin Kristal (`+10 Koin` & tersimpan per stage), dan Boss Lv 5 bervariasi per pulau (**Guardian Kristal**, **Raja Kepiting**, & **Raja Awan Langit**).

### Catatan Teknis untuk Sesi Remote / CI
- **Jangan commit `.env`** (token PixelLab hanya lokal; gunakan aset statis di `assets/sprites/`).
- Setiap perubahan fisika atau layout level di `WonderLevelBuilder`, wajib jalankan:
  ```bash
  flutter analyze
  flutter test
  ```
- Untuk build Android lokal di Windows lintas drive (`C:` vs `N:`), `kotlin.incremental=false` sudah terpasang di `android/gradle.properties`.

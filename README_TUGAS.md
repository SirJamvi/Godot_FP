# ADIN CRYSTAL - Es Kristal Express 3D (Godot 4.7.2)

Tugas Final Project Mata Kuliah **Lingkungan Virtual** — Game 3D bertema bisnis pengantaran es kristal **ADIN CRYSTAL** menggunakan **Godot Engine 4.7.2**.

## Checklist Syarat Tugas
- **Game 3D di Godot**: Lingkungan kota 3D luas (`300m x 300m`, `scenes/world/MainWorld.tscn`) dengan 14 lokasi pelanggan, skybox, pencahayaan matahari + bayangan.
- **Branding & Logo ADIN CRYSTAL**: Logo **ADIN CRYSTAL** (`assets/textures/adin_crystal_logo.png`) terpasang di ikon aplikasi, Main Menu, HUD TopBar, papan nama Depot 3D, serta box es motor pemain.
- **Texture / Background**: Tekstur aspal jalan, rumput, paving gang, dinding depot & rumah pelanggan, atap genteng, box es kristal, dan cone rintangan (`assets/textures/*.png`).
- **Karakter Utama (Player)**: Motor Box Es Kristal (`scenes/player/PlayerMotor.tscn`) lengkap dengan roda berputar, efek miring saat belok, 3 balok es di box belakang yang menyusut seiring waktu, partikel tetesan air, dan panah penunjuk arah 3D.
- **Alur Pengantaran & Panduan GPS ala GTA**:
  - **Garis Rute GPS 3D di Jalan** (`scripts/gps_navigator.gd` dengan `AStar3D` + `ImmediateMesh`): Menampilkan garis rute menyala langsung di atas jalan raya/gang menuju rumah pemesan (kuning emas) atau kembali ke Depot Es (biru cyan).
  - **GPS Radar Minimap** (`scripts/minimap.gd`): Peta mini di pojok kanan bawah yang menampilkan jaringan jalan, garis rute GPS, posisi pemain, Depot Es, rumah target, kendaraan lalu lintas, dan anjing penjaga secara real-time.
- **Musuh (Enemy) & Rintangan**:
  1. **Kurir Kompetitor (Rival)** (`scenes/enemies/RivalCourier.tscn`): 2 kurir pesaing AI yang ikut melaju mengikuti jaringan jalan untuk merebut pesanan aktif pelanggan!
  2. **Lalu Lintas Padat** (20 kendaraan 3D bergerak di 3 jalur berlawanan arah).
  3. **Anjing Penjaga Perumahan** (8 anjing AI patroli & mengejar dengan tanda `"!"` + suara gonggongan).
  4. **Es Menyusut (Melting Timer)** (kesegaran es terus berkurang di jalan; makin cepat & jauh pengantaran, makin besar skor bonus).
  5. **10 Cone Perbaikan Jalan** sebagai rintangan statis.
- **Skor**: Sistem Time Attack (`03:00`) + 5 Nyawa + Skor (Base `100` + Bonus Jarak + Bonus Kesegaran Es) + High Score tersimpan (`user://highscore.save`).
- **Minimal 3 Button**:
  - Main Menu: **PLAY**, **TUTORIAL**, **EXIT** (+ Toggle Suara).
  - In-Game HUD & Pause: **PAUSE**, **LANJUTKAN (RESUME)**, **TUTORIAL**, **ULANGI (RESTART)**, **MENU UTAMA**, **KELUAR (EXIT)**.
- **Sound (Backsound & Spatial 3D SFX)**: Backsound arcade loop + 8 efek suara (`assets/audio/*.wav`) dikelola oleh Autoload `AudioManager`, dilengkapi `AudioListener3D` pada kamera pemain dan **SpatialAudioPlayer3D** pada anjing penjaga & kendaraan lalu lintas sehingga suara gonggongan dan mesin kendaraan terdengar sesuai arah & jarak 3D.
- **Library Tambahan (`3D Tools` Godot Asset Library)**:
  - **Godot Road Generator** (`addons/road-generator`) — aktif di `project.godot` dan digunakan pada `RoadManager` di `MainWorld.tscn`.
  - **Cosmo Tree Gen** (`addons/cosmo_tree_gen`) — aktif di `project.godot` dan digunakan oleh `CosmoNature` (`scripts/cosmo_nature_spawner.gd`) untuk menumbuhkan pohon & semak 3D prosedural.
  - **Godot Asset Placer** (`addons/asset_placer`) — aktif di `project.godot` sebagai alat bantu penataan aset editor.
  - **Spatial Audio Extended** (`addons/spatial_audio_extended`) — aktif di `project.godot` dan digunakan pada `BarkAudio3D` (`GuardDog.tscn`) & `TrafficAudio3D` (`TrafficVehicle.tscn`).

## Kontrol Permainan
- `W` / `Panah Atas` : Gas maju
- `S` / `Panah Bawah` : Rem / Mundur
- `A` / `D` atau `Panah Kiri` / `Kanan` : Belok
- `Space` / `Shift` : Nitro Boost
- `ESC` / `P` : Pause Game

## Cara Menjalankan
1. Buka **Godot 4.7.2**, klik **Import**, lalu pilih `project.godot` di folder ini.
2. Tekan **F5** (Play) untuk memulai dari `MainMenu.tscn`.

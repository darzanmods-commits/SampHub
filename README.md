<p align="center"><img src="assets/images/logo.png" width="140" alt="SampHub"></p>

# SampHub

Penyimpanan script MonetLoader, CLEO, dan AML untuk GTA SA-MP. Aplikasi Android dengan Flutter, database Supabase.

| Beranda | Detail | Login | Dashboard | Editor |
|---|---|---|---|---|
| ![Beranda](docs/screenshots/beranda.png) | ![Detail](docs/screenshots/detail.png) | ![Login](docs/screenshots/login.png) | ![Dashboard](docs/screenshots/dashboard.png) | ![Editor](docs/screenshots/editor.png) |

<sub>Tangkapan layar dibuat oleh pengujian Flutter dengan data contoh.</sub>

## Fitur

- Daftar script dengan pencarian dan filter kategori (tanpa login)
- Judul, deskripsi, link download, salin tautan
- Login admin dengan username dan password
- Dashboard: statistik, tambah, ubah, hapus, ganti password

## Mendapatkan APK

Setiap push menjalankan workflow **Build APK**. Unduh artifact `SampHub-apk` dari tab **Actions**.
Untuk membuat rilis: `git tag v1.0.0 && git push origin v1.0.0`.

### Tanda tangan APK (wajib sebelum dibagikan)

Tanpa kunci tetap, tiap build ditandatangani kunci debug yang berbeda sehingga APK baru tidak bisa menimpa yang lama.
Tambahkan dua secret di **Settings → Secrets and variables → Actions**:

| Secret | Isi |
|---|---|
| `KEYSTORE_BASE64` | file `.p12` dalam bentuk base64 (alias `samphub`) |
| `KEYSTORE_PASSWORD` | password file tersebut |

Simpan cadangan keystore; jika hilang, pengguna harus memasang ulang aplikasi.

## Database

- Skema: `supabase/migrations/`
- Admin baru: `supabase/create_admin.sql` (jalankan di SQL Editor)
- Row Level Security: semua orang bisa membaca, hanya akun di tabel `admins` yang bisa menulis
- Pendaftaran publik dimatikan

Username dipetakan ke email internal `username@admin.samphub.app`; tidak ada email yang dikirim.

Project Supabase paket gratis dapat dijeda otomatis jika lama tidak dipakai; aktifkan kembali dari dashboard Supabase.

## Pengembangan

```bash
flutter pub get
flutter test
flutter run
```

| Perintah | Fungsi |
|---|---|
| `python3 tool/generate_icons.py` | Buat ulang semua ukuran logo dari `branding/logo_source.png` |
| `flutter test tool/screenshots_test.dart --update-goldens` | Buat ulang tangkapan layar |

Untuk memakai project Supabase lain: `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...`.

Font [Inter](https://github.com/rsms/inter) berlisensi OFL (`assets/fonts/OFL.txt`).

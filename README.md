<p align="center"><img src="assets/images/logo.png" width="140" alt="SampHub"></p>

# SampHub

Penyimpanan script MonetLoader, CLEO, dan AML untuk GTA SA-MP. Aplikasi Android dengan Flutter, database Supabase.

| Beranda | Detail | Login | Dashboard | Editor | Developer | About | Update |
|---|---|---|---|---|---|---|---|
| ![Beranda](docs/screenshots/beranda.png) | ![Detail](docs/screenshots/detail.png) | ![Login](docs/screenshots/login.png) | ![Dashboard](docs/screenshots/dashboard.png) | ![Editor](docs/screenshots/editor.png) | ![Developer](docs/screenshots/developer.png) | ![About](docs/screenshots/about.png) | ![Update](docs/screenshots/update.png) |

<sub>Tangkapan layar dibuat oleh pengujian Flutter dengan data contoh.</sub>

## Fitur

- Halaman About: profil pembuat, versi, Discord, dan WhatsApp
- Pop up pembaruan di dalam aplikasi
- Daftar script dengan pencarian dan filter kategori (tanpa login)
- Judul, deskripsi, link download atau file unggahan (maksimal 50 MB), foto preview
- Salin tautan hanya untuk link dari luar
- Inbox pengumuman dengan durasi, dikelola admin dan developer
- Developer dapat memblokir dan memulihkan perangkat (ID perangkat, model HP, dan versi aplikasi dicatat)
- Masuk dengan akun Google; peran developer/admin ditentukan dari email Google
- Dashboard: statistik, tambah, ubah, hapus script
- Keluar dari akun Google dari tab Admin
- Developer: daftar admin, tambah admin/developer berdasarkan email Google, dan hapus admin

| Hak akses | Admin | Developer |
|---|---|---|
| Kelola script | ✓ | ✓ |
| Ganti akun sendiri | ✓ | ✓ |
| Lihat, tambah, hapus admin | | ✓ |

## Mendapatkan APK

Unduh dari halaman **Releases**, atau artifact `SampHub-apk` di tab **Actions** untuk build percobaan.

## Merilis pembaruan

Rilis dibuat otomatis saat perubahan masuk ke `main`.

- Tulis bagian baru di paling atas `CHANGELOG.md` (misalnya `## 1.1`). Itu menjadi nomor versi dan isi pop up.
- Jika lupa menulisnya padahal aplikasi berubah, angka kedua versi dinaikkan otomatis dan catatan diambil dari pesan commit.
- Rilis hanya dibuat jika secret tanda tangan tersedia.

Aplikasi memeriksa `update.json` pada rilis terbaru setiap dibuka. Tombol **Update** mengunduh APK di dalam aplikasi lalu membuka pemasang Android. Saat pertama kali, Android meminta izin memasang dari SampHub.
Repositori harus tetap publik agar pemeriksaan ini berfungsi.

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
- Akun developer: `supabase/create_developer.sql` (jalankan di SQL Editor); akun admin dibuat dari aplikasi
- Row Level Security: semua orang bisa membaca script, hanya developer dan admin yang bisa menulis
- Password admin juga disimpan terenkripsi di Supabase Vault agar developer bisa melihatnya. Admin sebaiknya tidak memakai password yang sama dengan akun lain. Password developer hanya disimpan sebagai hash.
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

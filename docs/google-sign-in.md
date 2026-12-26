# Penyiapan login Google (Supabase Auth)

SampHub v1.4 masuk dengan Google lewat `signInWithOAuth` di Supabase.
Alurnya: aplikasi membuka browser → Supabase meneruskan ke Google →
Google kembali ke callback Supabase → Supabase melempar balik ke aplikasi
lewat deep link `com.darzanmods.samphub://login-callback` → sesi tersimpan
di aplikasi. Tidak ada library `google_sign_in` dan tidak perlu client
Android/SHA-1; yang dipakai adalah OAuth client bertipe **Web application**.

## Nilai yang dipakai

| Item | Nilai |
|---|---|
| Google Client ID | `818116728424-67829bni8fvibqu740dhasrp7beguvtf.apps.googleusercontent.com` |
| Redirect URI di Google Cloud | `https://vctpvfmnpsghowqduyxx.supabase.co/auth/v1/callback` |
| Redirect URI di aplikasi | `com.darzanmods.samphub://login-callback` |

Client Secret hanya disimpan di Google Cloud Console dan di dashboard
Supabase. Jangan pernah menaruh secret di repo atau di kode aplikasi.

## Status saat ini

- [x] OAuth client Google sudah dibuat.
- [x] Redirect URI Supabase sudah didaftarkan di Google Cloud.
- [x] Allow list redirect Supabase sudah ditambahkan
      (`com.darzanmods.samphub://login-callback` dan callback Supabase di atas).
- [ ] Provider Google di Supabase **belum** diaktifkan.
- [ ] Migrasi `supabase/migrations/20261223100000_google_login.sql`
      **belum** diterapkan ke database live.

## Langkah penyiapan

### 1. Google Cloud Console

Buka [console.cloud.google.com](https://console.cloud.google.com) → proyek
SampHub → **APIs & Services → Credentials**.

1. Pastikan OAuth consent screen terisi (nama aplikasi SampHub, email
   dukungan, dan scope `email`/`profile` yang menjadi default).
2. Pada OAuth client ID bertipe Web application, pastikan
   **Authorized redirect URIs** berisi persis:

   ```
   https://vctpvfmnpsghowqduyxx.supabase.co/auth/v1/callback
   ```

   Tanpa URI yang persis sama, Google menolak dengan
   `redirect_uri_mismatch`.
3. Salin Client ID dan Client Secret dari halaman client tersebut.

### 2. Supabase — aktifkan provider Google

Di dashboard Supabase proyek SampHub → **Authentication → Providers → Google**:

1. Aktifkan provider.
2. Tempel Client ID dan Client Secret dari langkah 1.
3. Save.

Callback URL yang ditampilkan Supabase di halaman itu harus sama dengan
redirect URI di Google Cloud pada langkah 1.

### 3. Supabase — sakelar pendaftaran dan email

Di **Authentication → Providers** (atau **Settings → Authentication**):

1. Aktifkan **Allow new users to sign up**. Tanpa ini, pengguna Google
   baru ditolak saat callback (`Signups not allowed`), meskipun provider
   Google sudah aktif.
2. Matikan provider **Email**. Login username/password lama berhenti
   berfungsi setelah ini, jadi lakukan langkah ini hanya setelah login
   Google terbukti berhasil (langkah 5) dan v1.4 siap dibagikan.

### 4. Terapkan migrasi `google_login`

Migrasi ini membuat script dan pengumuman hanya bisa dibaca pengguna
terautentikasi, serta menambah RPC `create_admin_by_email`. Terapkan
setelah login Google berfungsi, sebelum membagikan v1.4 ke pengguna,
karena setelah migrasi ini penjelajahan tanpa login tidak lagi bisa
membaca data.

Terapkan dengan salah satu cara:

- **SQL Editor**: tempel isi
  `supabase/migrations/20261223100000_google_login.sql`, lalu Run. Atau
  minta agen menerapkannya lewat konektor Supabase.
- **Supabase CLI** (bila project ter-link): `supabase db push`.

### 5. Uji dengan APK v1.4

Unduh artifact `SampHub-apk` dari tab Actions (build cabang ini) atau
dari Release setelah v1.4 terbit, pasang, lalu masuk dengan akun Google
developer.

Hasil pertama yang benar:

- Browser terbuka ke layar consent Google, lalu kembali ke aplikasi.
- Aplikasi menampilkan tab **Beranda** dan **About**.
- Tab **Admin belum muncul** — itu normal, karena akun baru belum punya
  peran. Lanjut ke langkah 6.

### 6. Daftarkan developer pertama (bootstrap)

RPC penambahan admin hanya boleh dipanggil developer yang sudah ada,
jadi developer pertama didaftarkan lewat SQL Editor. Jalankan sekali,
ganti emailnya dengan Gmail yang baru saja dipakai masuk:

```sql
insert into public.admins (user_id, username, role)
select id, split_part(lower(email), '@', 1), 'developer'
from auth.users
where lower(email) = 'email@gmail.com'
on conflict (user_id) do update set role = excluded.role;
```

Catatan username: hasil `split_part` harus 3–32 karakter, hanya
huruf/angka dengan satu titik/garis bawah di tengah (misalnya
`darzan.mods` boleh). Bila bagian depan email tidak memenuhi syarat
(mengandung `+`, diawali/diakhiri titik, terlalu panjang) atau bentrok
dengan username lama, ganti ekspresi itu dengan literal, misalnya
`'darzandev'`.

Setelah itu tutup dan buka lagi aplikasi (atau keluar lalu masuk lagi).
Tab **Admin** muncul dan akun berstatus developer penuh.

Akun username/password lama tetap ada di daftar admin dan tidak bisa
dipakai masuk dengan Google. Hapus baris lamanya dari tab Admin bila
sudah tidak diperlukan — setelah bootstrap di atas selesai, jangan
sebelumnya.

### 7. Menambah admin/developer dari aplikasi

1. Orang yang bersangkutan membuka SampHub dan masuk dengan Google
   sekali, supaya tercatat di `auth.users`. Sampai didaftarkan ia hanya
   melihat Beranda dan About.
2. Developer membuka tab **Admin → tambah admin**, mengisi email Google
   orang itu dan memilih peran, lalu Simpan.

Bila email belum pernah masuk, aplikasi menampilkan error `not_found` —
ulangi setelah orangnya masuk sekali.

## Pemecahan masalah

| Gejala | Penyebab & perbaikan |
|---|---|
| Google menolak `redirect_uri_mismatch` | Redirect URI di Google Cloud tidak persis sama. Samakan dengan `https://vctpvfmnpsghowqduyxx.supabase.co/auth/v1/callback`. |
| `Signups not allowed` | **Allow new users to sign up** masih mati (langkah 3). |
| Berhasil di Google tetapi tidak kembali ke aplikasi | Deep link belum masuk allow list, atau intent-filter Android berubah. Nilai allow list ada di tabel atas; intent-filter ada di `AndroidManifest.xml` (`com.darzanmods.samphub` / `login-callback`). |
| Masuk berhasil, tab Admin tidak muncul | Akun belum punya baris di `public.admins`. Jalankan bootstrap (langkah 6) atau minta developer mendaftarkan emailnya (langkah 7), lalu buka ulang aplikasi. |
| Tambah admin error `not_found` | Email itu belum pernah masuk dengan Google. Minta orangnya membuka aplikasi dan masuk sekali dulu. |
| Tambah admin error soal username | Bagian depan email tidak memenuhi aturan username. Pakai alamat lain, atau ubah manual lewat SQL (langkah 6). |
| Salah akun Google dan tidak ada tombol keluar | Tombol keluar hanya ada di tab Admin. Hapus data aplikasi (Settings → Apps → SampHub → Storage → Clear storage) untuk mengakhiri sesi, lalu masuk lagi dengan akun yang benar. |
| Login lama username/password berhenti | Provider Email sudah dimatikan (langkah 3). Semua orang harus memakai v1.4 dengan akun Google yang sudah didaftarkan. |

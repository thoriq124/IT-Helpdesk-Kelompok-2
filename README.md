# Tiket Bantuan IT (Helpdesk) · Kelompok 2

Tugas Akhir Pemrograman Mobile, studi kasus 11. Aplikasi Android ini menghubungkan karyawan yang melaporkan kendala dengan teknisi yang memperbaiki perangkat. Admin membagi tugas dan memeriksa hasilnya.

## Alur tiket

| Tahap | Tindakan | Status |
|---|---|---|
| Pelaporan | Karyawan memilih aset dan kategori, menjelaskan masalah dan dapat melampirkan foto dari kamera. | Dibuka |
| Penugasan | Admin memilih teknisi. Teknisi mengonfirmasi, mengerjakan, lalu mengirim hasil perbaikan. | Ditangani |
| Verifikasi | Admin menyetujui hasil. Karyawan dapat melihat riwayat tiketnya. | Selesai |

Admin mengelola kategori masalah dan aset. Divisi menjadi data referensi. Pendaftaran mandiri membuat akun Karyawan.

## Menjalankan proyek secara lokal

1. Siapkan Flutter dengan Android SDK, PHP 8.3 dengan PDO MySQL, mbstring dan fileinfo, Apache dengan mod_rewrite dan MariaDB 10.11.
2. Pada server lokal baru, impor [skema dasar](database/01-skema.sql) lalu jalankan [migrasi V1.2](database/upgrade.sql) di database db_it_helpdesk. Skema hanya memuat data referensi dan contoh aset, tanpa akun atau tiket pengguna.
3. Salin isi api termasuk .htaccess ke htdocs/it_helpdesk_api. Aktifkan AllowOverride untuk direktori tersebut. Pastikan PHP dapat menulis ke storage/uploads.
4. Atur variabel lingkungan PHP DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASS sesuai server lokal. Port bawaan proyek 3307. Periksa respons http://localhost/it_helpdesk_api/ dan pastikan database terhubung.
5. Jalankan perintah berikut dengan emulator Android aktif dari direktori utama repo.

~~~powershell
Set-Location .\flutter_app
flutter pub get
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2/it_helpdesk_api/
~~~

Untuk menguji ketiga peran, daftarkan tiga akun uji di lingkungan lokal. Pada tabel users, ubah role_id dua akun uji sesuai id teknisi dan admin pada tabel roles. Gunakan akun ketiga sebagai karyawan.

## Pengujian dan rilis

Gunakan [skenario uji HP](pengujian/Uji-HP-V12.csv) untuk mencatat hasil aktual. Untuk simulasi API berbasis SQLite, buka folder pengujian dengan Node.js dan jalankan npm ci lalu node check.mjs. Tetap uji integrasi dengan MariaDB.

Untuk build Android di Windows, isi variabel lingkungan API_BASE_URL dengan URL HTTPS API V1.2 yang berakhiran garis miring. Jalankan .\Build-Online.ps1 dari direktori utama. Simpan kunci penandatanganan dan sandinya secara privat. APK dikumpulkan terpisah.

Baca [cara berkontribusi](CONTRIBUTING.md) sebelum mengirim perubahan.

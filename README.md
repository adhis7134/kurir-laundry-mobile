# Kurir Laundry Mobile

Aplikasi multi-platform **Flutter** (Android & Chrome Web) untuk kurir laundry tunggal dengan backend **PHP REST API (XAMPP)** dan database **MySQL (`db_kurir_laundry`)**.

## Fitur Utama
- **Mode Kombinasi Online + Offline (`sqflite` di Android / `localStorage` di Chrome)**: Terhubung ke XAMPP MySQL serta menyimpan cache baca dan antrean input offline.
- **Alur Jemput -> Cuci -> Ambil**:
  - Input order cucian baru disertai multi-foto baju kotor (otomatis dikompresi agar hemat penyimpanan).
  - Update status (`Dikirim ke Laundry`, `Siap Diambil`, `Selesai Diambil`) serta catat berat, biaya, dan status pembayaran (`Belum Lunas` / `Lunas`).
  - Saat mengambil cucian dari laundry, kurir dapat langsung mengunggah foto baju bersih & struk (`Bersih_Struk`).
- **Komparasi Foto Kotor vs. Bersih/Struk**:
  - Foto baju kotor tetap tersimpan dan dapat dibuka kembali (termasuk fitur *pinch-to-zoom*), baik saat proses cuci berlangsung maupun setelah masuk arsip/database lampau.
- **Manajemen Mitra Laundry & Pengaturan IP Server**:
  - Tambah, ubah, dan hapus mitra laundry (`tb_laundry`) langsung dari aplikasi.
  - Atur alamat IP server XAMPP langsung dari menu **Pengaturan** tanpa perlu build ulang APK.

## Struktur Proyek
```text
kurir-laundry/
├── backend/              # REST API PHP ringan (copy ke C:\xampp\htdocs\kurir-laundry-api)
├── database/
│   └── db_kurir_laundry.sql
├── mobile/               # Proyek Flutter (Android & Chrome Web)
└── tests/
    └── test_api_e2e.py   # Pengujian end-to-end REST API
```

## Cara Menjalankan Backend (XAMPP)
1. Aktifkan **Apache** dan **MySQL** di XAMPP Control Panel.
2. Import `database/db_kurir_laundry.sql` melalui phpMyAdmin atau MySQL CLI.
3. Salin isi folder `backend/` ke `C:\xampp\htdocs\kurir-laundry-api\`.
4. Cek alamat endpoint di browser: `http://localhost/kurir-laundry-api/index.php?action=ping`.

## Cara Menjalankan di VS Code / Chrome (`flutter run -d chrome`)
1. Buka folder `mobile` di VS Code:
   ```powershell
   code "mobile"
   ```
2. Jalankan langsung di Chrome (otomatis memakai `http://localhost/kurir-laundry-api`):
   ```powershell
   flutter run -d chrome
   ```
3. Untuk HP Android lewat Wi-Fi/hotspot yang sama, sesuaikan IP laptop di tab **Pengaturan** (`http://<IPv4-laptop>/kurir-laundry-api`).

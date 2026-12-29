# Kurir Laundry Mobile

Aplikasi multi-platform **Flutter** (Android & Chrome Web) untuk kurir laundry tunggal dengan backend **PHP REST API (XAMPP)** dan database relasional 5 tabel **MySQL (`db_kurir_laundry`)**.

## Skema Database (Fundamental DB / Normalisasi 3NF)
1. **`tb_pelanggan`** (`PK: id_pelanggan`, `UNIQUE: kode_pelanggan`) — Master data pelanggan (`PLG-0001`, dst.).
2. **`tb_laundry`** (`PK: id_laundry`, `UNIQUE: kode_laundry`) — Master data mitra laundry (`LND-0001`, dst.).
3. **`tb_transaksi`** (`PK: id_transaksi`, `UNIQUE: kode_transaksi`, `FK: id_pelanggan -> tb_pelanggan`, `FK: id_laundry -> tb_laundry`) — Header transaksi cucian (`TRX-YYYYMMDD-0001`).
4. **`tb_foto_cucian`** (`PK: id_foto`, `FK: id_transaksi -> tb_transaksi`) — Detail foto kondisi kotor (`Kotor`) dan sesudah cuci (`Bersih_Struk`).
5. **`tb_riwayat_status`** (`PK: id_riwayat`, `FK: id_transaksi -> tb_transaksi`) — Audit log setiap perubahan status cucian.
6. **`v_transaksi_lengkap`** *(View)* — Ringkasan join seluruh tabel untuk inspeksi cepat di phpMyAdmin/SQL.

## Fitur Utama
- **Mode Kombinasi Online + Offline (`sqflite` di Android / `localStorage` di Chrome)** dengan antrean sinkronisasi anti-duplikat (`client_uid`).
- **Alur Jemput -> Cuci -> Ambil** beserta pilihan pelanggan terdaftar & manajemen Master Data (Mitra & Pelanggan).
- **Komparasi Foto Berdampingan (Before / After)** dengan zoom fullscreen dan riwayat audit status.
- **Tampilan Responsif**: `NavigationRail` + *split-pane* otomatis di Chrome layar lebar, dan navigasi 2-tab ringkas di HP Android.

## Cara Menjalankan
1. Aktifkan **Apache** dan **MySQL** di XAMPP Control Panel.
2. Import `database/db_kurir_laundry.sql` melalui phpMyAdmin atau MySQL CLI.
3. Salin isi folder `backend/` ke `C:\xampp\htdocs\kurir-laundry-api\`.
4. Jalankan di Chrome lewat VS Code (`mobile/`):
   ```powershell
   flutter run -d chrome
   ```
5. Atau pasang APK rilis Android dari folder `releases/`.

-- ============================================================================
-- Database: db_kurir_laundry
-- Desain DBA & Fundamental DB (Normalisasi 3NF, 5 Tabel Relasional)
-- Engine: InnoDB | Charset: utf8mb4_unicode_ci
-- Kompatibel: XAMPP MariaDB 10.4+ / MySQL 8.0+
-- ============================================================================

CREATE DATABASE IF NOT EXISTS `db_kurir_laundry`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `db_kurir_laundry`;

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW IF EXISTS `v_transaksi_lengkap`;
DROP TABLE IF EXISTS `tb_riwayat_status`;
DROP TABLE IF EXISTS `tb_foto_cucian`;
DROP TABLE IF EXISTS `tb_transaksi`;
DROP TABLE IF EXISTS `tb_laundry`;
DROP TABLE IF EXISTS `tb_pelanggan`;
SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------------------------------------------------------
-- 1. Tabel Master Pelanggan (3NF: memisahkan entitas pelanggan dari transaksi)
-- ----------------------------------------------------------------------------
CREATE TABLE `tb_pelanggan` (
  `id_pelanggan` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `kode_pelanggan` VARCHAR(20) NOT NULL,
  `nama_pelanggan` VARCHAR(150) NOT NULL,
  `no_hp` VARCHAR(30) DEFAULT NULL,
  `alamat` TEXT DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `pk_pelanggan` PRIMARY KEY (`id_pelanggan`),
  CONSTRAINT `uq_pelanggan_kode` UNIQUE (`kode_pelanggan`),
  KEY `idx_pelanggan_nama` (`nama_pelanggan`),
  KEY `idx_pelanggan_no_hp` (`no_hp`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 2. Tabel Master Mitra Laundry
-- ----------------------------------------------------------------------------
CREATE TABLE `tb_laundry` (
  `id_laundry` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `kode_laundry` VARCHAR(20) NOT NULL,
  `nama_laundry` VARCHAR(100) NOT NULL,
  `alamat` VARCHAR(255) DEFAULT NULL,
  `no_hp` VARCHAR(30) DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `pk_laundry` PRIMARY KEY (`id_laundry`),
  CONSTRAINT `uq_laundry_kode` UNIQUE (`kode_laundry`),
  KEY `idx_laundry_nama` (`nama_laundry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 3. Tabel Transaksi Utama (Header: menghubungkan Pelanggan & Mitra Laundry)
-- ----------------------------------------------------------------------------
CREATE TABLE `tb_transaksi` (
  `id_transaksi` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `kode_transaksi` VARCHAR(30) NOT NULL,
  `client_uid` VARCHAR(64) DEFAULT NULL,
  `id_pelanggan` INT UNSIGNED NOT NULL,
  `id_laundry` INT UNSIGNED NOT NULL,
  `catatan_pakaian` TEXT DEFAULT NULL,
  `berat_kg` DECIMAL(6,2) UNSIGNED DEFAULT NULL,
  `total_biaya` INT UNSIGNED NOT NULL DEFAULT 0,
  `status_bayar` ENUM('Belum Lunas','Lunas') NOT NULL DEFAULT 'Belum Lunas',
  `status` ENUM('Dikirim ke Laundry','Siap Diambil','Selesai Diambil') NOT NULL DEFAULT 'Dikirim ke Laundry',
  `waktu_kirim` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `waktu_ambil` DATETIME DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT `pk_transaksi` PRIMARY KEY (`id_transaksi`),
  CONSTRAINT `uq_transaksi_kode` UNIQUE (`kode_transaksi`),
  CONSTRAINT `uq_transaksi_client_uid` UNIQUE (`client_uid`),
  KEY `idx_transaksi_pelanggan` (`id_pelanggan`),
  KEY `idx_transaksi_laundry` (`id_laundry`),
  KEY `idx_transaksi_status_waktu` (`status`, `waktu_kirim`),
  KEY `idx_transaksi_bayar` (`status_bayar`),
  CONSTRAINT `fk_transaksi_pelanggan`
    FOREIGN KEY (`id_pelanggan`) REFERENCES `tb_pelanggan` (`id_pelanggan`)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT `fk_transaksi_laundry`
    FOREIGN KEY (`id_laundry`) REFERENCES `tb_laundry` (`id_laundry`)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 4. Tabel Detail Foto Cucian (Before: Kotor | After: Bersih_Struk)
-- ----------------------------------------------------------------------------
CREATE TABLE `tb_foto_cucian` (
  `id_foto` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `id_transaksi` INT UNSIGNED NOT NULL,
  `nama_file_foto` VARCHAR(255) NOT NULL,
  `kategori_foto` ENUM('Kotor','Bersih_Struk') NOT NULL DEFAULT 'Kotor',
  `waktu_foto` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `pk_foto_cucian` PRIMARY KEY (`id_foto`),
  CONSTRAINT `uq_foto_nama_file` UNIQUE (`nama_file_foto`),
  KEY `idx_foto_transaksi_kategori` (`id_transaksi`, `kategori_foto`),
  CONSTRAINT `fk_foto_transaksi`
    FOREIGN KEY (`id_transaksi`) REFERENCES `tb_transaksi` (`id_transaksi`)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- 5. Tabel Detail Riwayat Status (Audit Trail Perubahan Status Transaksi)
-- ----------------------------------------------------------------------------
CREATE TABLE `tb_riwayat_status` (
  `id_riwayat` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `id_transaksi` INT UNSIGNED NOT NULL,
  `status_sebelumnya` ENUM('Dikirim ke Laundry','Siap Diambil','Selesai Diambil') DEFAULT NULL,
  `status_baru` ENUM('Dikirim ke Laundry','Siap Diambil','Selesai Diambil') NOT NULL,
  `keterangan` VARCHAR(255) DEFAULT NULL,
  `waktu_ubah` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT `pk_riwayat_status` PRIMARY KEY (`id_riwayat`),
  KEY `idx_riwayat_transaksi_waktu` (`id_transaksi`, `waktu_ubah`),
  CONSTRAINT `fk_riwayat_transaksi`
    FOREIGN KEY (`id_transaksi`) REFERENCES `tb_transaksi` (`id_transaksi`)
    ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ----------------------------------------------------------------------------
-- View Ringkasan Transaksi Lengkap (memudahkan pengecekan di phpMyAdmin / SQL)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW `v_transaksi_lengkap` AS
SELECT
  t.`id_transaksi`,
  t.`kode_transaksi`,
  t.`id_pelanggan`,
  p.`kode_pelanggan`,
  p.`nama_pelanggan`,
  p.`no_hp` AS `no_hp_pelanggan`,
  p.`alamat` AS `alamat_jemput`,
  t.`id_laundry`,
  l.`kode_laundry`,
  l.`nama_laundry`,
  l.`alamat` AS `alamat_laundry`,
  l.`no_hp` AS `no_hp_laundry`,
  t.`catatan_pakaian`,
  t.`berat_kg`,
  t.`total_biaya`,
  t.`status_bayar`,
  t.`status`,
  t.`waktu_kirim`,
  t.`waktu_ambil`,
  COUNT(CASE WHEN f.`kategori_foto` = 'Kotor' THEN 1 END) AS `jumlah_foto_kotor`,
  COUNT(CASE WHEN f.`kategori_foto` = 'Bersih_Struk' THEN 1 END) AS `jumlah_foto_bersih`
FROM `tb_transaksi` t
INNER JOIN `tb_pelanggan` p ON p.`id_pelanggan` = t.`id_pelanggan`
INNER JOIN `tb_laundry` l ON l.`id_laundry` = t.`id_laundry`
LEFT JOIN `tb_foto_cucian` f ON f.`id_transaksi` = t.`id_transaksi`
GROUP BY
  t.`id_transaksi`,
  t.`kode_transaksi`,
  t.`id_pelanggan`,
  p.`kode_pelanggan`,
  p.`nama_pelanggan`,
  p.`no_hp`,
  p.`alamat`,
  t.`id_laundry`,
  l.`kode_laundry`,
  l.`nama_laundry`,
  l.`alamat`,
  l.`no_hp`,
  t.`catatan_pakaian`,
  t.`berat_kg`,
  t.`total_biaya`,
  t.`status_bayar`,
  t.`status`,
  t.`waktu_kirim`,
  t.`waktu_ambil`;

-- Seed data awal mitra laundry
INSERT INTO `tb_laundry` (`id_laundry`, `kode_laundry`, `nama_laundry`, `alamat`, `no_hp`) VALUES
  (1, 'LND-0001', 'Indomaret', NULL, NULL),
  (2, 'LND-0002', 'Pink Laundry', NULL, NULL);

-- Schema & seed data untuk aplikasi Kurir Laundry Mobile
-- Kompatibel dengan XAMPP MariaDB 10.4+ / MySQL 8+

CREATE DATABASE IF NOT EXISTS `db_kurir_laundry`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

USE `db_kurir_laundry`;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS `tb_foto_cucian`;
DROP TABLE IF EXISTS `tb_transaksi`;
DROP TABLE IF EXISTS `tb_laundry`;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE `tb_laundry` (
  `id_laundry` INT(11) NOT NULL AUTO_INCREMENT,
  `nama_laundry` VARCHAR(100) NOT NULL,
  `alamat` VARCHAR(255) DEFAULT NULL,
  `no_hp` VARCHAR(30) DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_laundry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `tb_transaksi` (
  `id_transaksi` INT(11) NOT NULL AUTO_INCREMENT,
  `client_uid` VARCHAR(64) DEFAULT NULL,
  `nama_pelanggan` VARCHAR(150) NOT NULL,
  `no_hp_pelanggan` VARCHAR(30) DEFAULT NULL,
  `alamat_jemput` TEXT DEFAULT NULL,
  `id_laundry` INT(11) NOT NULL,
  `catatan_pakaian` TEXT DEFAULT NULL,
  `berat_kg` DECIMAL(6,2) DEFAULT NULL,
  `total_biaya` INT(11) NOT NULL DEFAULT 0,
  `status_bayar` ENUM('Belum Lunas','Lunas') NOT NULL DEFAULT 'Belum Lunas',
  `status` ENUM('Dikirim ke Laundry','Siap Diambil','Selesai Diambil') NOT NULL DEFAULT 'Dikirim ke Laundry',
  `waktu_kirim` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `waktu_ambil` DATETIME DEFAULT NULL,
  PRIMARY KEY (`id_transaksi`),
  UNIQUE KEY `uniq_client_uid` (`client_uid`),
  KEY `idx_transaksi_laundry` (`id_laundry`),
  KEY `idx_transaksi_status` (`status`),
  KEY `idx_transaksi_waktu_kirim` (`waktu_kirim`),
  CONSTRAINT `tb_transaksi_ibfk_1`
    FOREIGN KEY (`id_laundry`) REFERENCES `tb_laundry` (`id_laundry`)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE `tb_foto_cucian` (
  `id_foto` INT(11) NOT NULL AUTO_INCREMENT,
  `id_transaksi` INT(11) NOT NULL,
  `nama_file_foto` VARCHAR(255) NOT NULL,
  `kategori_foto` ENUM('Kotor','Bersih_Struk') NOT NULL DEFAULT 'Kotor',
  `waktu_foto` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id_foto`),
  KEY `idx_foto_transaksi` (`id_transaksi`),
  KEY `idx_foto_kategori` (`kategori_foto`),
  CONSTRAINT `tb_foto_cucian_ibfk_1`
    FOREIGN KEY (`id_transaksi`) REFERENCES `tb_transaksi` (`id_transaksi`)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

INSERT INTO `tb_laundry` (`id_laundry`, `nama_laundry`, `alamat`, `no_hp`) VALUES
  (1, 'Indomaret', NULL, NULL),
  (2, 'Pink Laundry', NULL, NULL);

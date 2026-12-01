-- =============================================================================
-- SCHEMA DATABASE: Sistem Penggajian Pekerja Harian dan Shift
-- Studi Kasus: Konveksi Mitra Jaya (Kelompok 3)
-- Engine: MySQL / MariaDB (InnoDB, utf8mb4)
-- Diselaraskan dengan:
--   1. plan/Topik Project Akhir Web Programming.md
--   2. plan/Project Persiapan Tahap 1 Kelompok 3_nawaitu.docx (ERD & Subbab 3.3 Kamus Data Ringkas)
--   3. plan/Planning.md & README.md
-- =============================================================================

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS koreksi_gaji;
DROP TABLE IF EXISTS potongan_kasbon;
DROP TABLE IF EXISTS kasbon;
DROP TABLE IF EXISTS detail_gaji;
DROP TABLE IF EXISTS gaji;
DROP TABLE IF EXISTS periode_gaji;
DROP TABLE IF EXISTS absensi;
DROP TABLE IF EXISTS jadwal_shift;
DROP TABLE IF EXISTS shift;
DROP TABLE IF EXISTS riwayat_upah;
DROP TABLE IF EXISTS pekerja;
DROP TABLE IF EXISTS sesi;
DROP TABLE IF EXISTS pengguna;

SET FOREIGN_KEY_CHECKS = 1;

-- =============================================================================
-- 1. MODUL AUTENTIKASI & HAK AKSES (PENGGUNA & SESI) - Anggota 1 (Naufal)
-- Kamus Data 3.3: id_pengguna (PK), username, password_hash, peran (ADMIN | PEMILIK)
-- =============================================================================
CREATE TABLE pengguna (
    id_pengguna   INT AUTO_INCREMENT PRIMARY KEY,
    username      VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    nama_lengkap  VARCHAR(100) NOT NULL,
    peran         ENUM('admin', 'pemilik') NOT NULL DEFAULT 'admin',
    aktif         TINYINT(1) NOT NULL DEFAULT 1,
    created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE sesi (
    token       VARCHAR(64) PRIMARY KEY,
    id_pengguna INT NOT NULL,
    expired_at  DATETIME NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_sesi_pengguna
        FOREIGN KEY (id_pengguna) REFERENCES pengguna(id_pengguna)
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================================================
-- 2. MODUL MASTER PEKERJA & RIWAYAT UPAH (AB 01, AB 02) - Anggota 2 (Cahya)
-- Kamus Data 3.3:
--   PEKERJA      : id_pekerja (PK), nama, jenis_pekerja, jabatan, kontak, tanggal_masuk, tanggal_keluar
--   RIWAYAT_UPAH : id_upah (PK), id_pekerja (FK), berlaku_mulai, nominal
-- =============================================================================
CREATE TABLE pekerja (
    id_pekerja     INT AUTO_INCREMENT PRIMARY KEY,
    nama           VARCHAR(100) NOT NULL,
    jenis_pekerja  ENUM('harian', 'bulanan') NOT NULL,
    jabatan        VARCHAR(100) NOT NULL,
    kontak         VARCHAR(50) DEFAULT NULL,
    tanggal_masuk  DATE NOT NULL,
    tanggal_keluar DATE DEFAULT NULL,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_pekerja_tanggal
        CHECK (tanggal_keluar IS NULL OR tanggal_keluar >= tanggal_masuk)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE riwayat_upah (
    id_upah       INT AUTO_INCREMENT PRIMARY KEY,
    id_pekerja    INT NOT NULL,
    berlaku_mulai DATE NOT NULL,
    nominal       DECIMAL(15, 2) NOT NULL,
    keterangan    VARCHAR(255) DEFAULT NULL,
    created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_riwayat_upah_pekerja
        FOREIGN KEY (id_pekerja) REFERENCES pekerja(id_pekerja)
        ON DELETE RESTRICT,
    CONSTRAINT uk_pekerja_berlaku
        UNIQUE (id_pekerja, berlaku_mulai),
    CONSTRAINT chk_nominal_upah_positif
        CHECK (nominal > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================================================
-- 3. MODUL JADWAL SHIFT & PENCATATAN ABSENSI (AB 03, AB 06, AB 07) - Anggota 3 (Falih)
-- Kamus Data 3.3:
--   SHIFT        : id_shift (PK), jam_mulai, jam_selesai (+ nama_shift)
--   JADWAL_SHIFT : id_jadwal (PK), id_pekerja (FK), id_shift (FK), tanggal
--   ABSENSI      : id_absensi (PK), id_jadwal (FK, UK), status_kehadiran, jam_masuk, jam_keluar, keterangan
-- =============================================================================
CREATE TABLE shift (
    id_shift    INT AUTO_INCREMENT PRIMARY KEY,
    nama_shift  VARCHAR(50) NOT NULL UNIQUE,
    jam_mulai   TIME NOT NULL,
    jam_selesai TIME NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE jadwal_shift (
    id_jadwal  INT AUTO_INCREMENT PRIMARY KEY,
    id_pekerja INT NOT NULL,
    id_shift   INT NOT NULL,
    tanggal    DATE NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_jadwal_pekerja
        FOREIGN KEY (id_pekerja) REFERENCES pekerja(id_pekerja)
        ON DELETE RESTRICT,
    CONSTRAINT fk_jadwal_shift
        FOREIGN KEY (id_shift) REFERENCES shift(id_shift)
        ON DELETE RESTRICT,
    -- AB 03: Maksimal satu jadwal shift untuk setiap pekerja per tanggal
    CONSTRAINT uk_jadwal_pekerja_tanggal
        UNIQUE (id_pekerja, tanggal)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE absensi (
    id_absensi       INT AUTO_INCREMENT PRIMARY KEY,
    id_jadwal        INT NOT NULL UNIQUE, -- 1 jadwal maksimal memiliki 1 catatan absensi
    status_kehadiran ENUM('hadir', 'tidak_hadir', 'perlu_diperiksa') NOT NULL DEFAULT 'perlu_diperiksa',
    jam_masuk        DATETIME DEFAULT NULL,
    jam_keluar       DATETIME DEFAULT NULL,
    menit_terlambat  INT NOT NULL DEFAULT 0,
    menit_lembur     INT NOT NULL DEFAULT 0,
    keterangan       VARCHAR(255) DEFAULT NULL,
    created_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_absensi_jadwal
        FOREIGN KEY (id_jadwal) REFERENCES jadwal_shift(id_jadwal)
        ON DELETE RESTRICT,
    -- AB 03: Jam keluar tidak boleh mendahului jam masuk (tidak ada shift lintas tengah malam)
    CONSTRAINT chk_absensi_jam
        CHECK (jam_masuk IS NULL OR jam_keluar IS NULL OR (jam_keluar >= jam_masuk AND DATE(jam_keluar) = DATE(jam_masuk))),
    -- Catatan belum lengkap disimpan sebagai perlu_diperiksa, bukan hadir terkonfirmasi.
    CONSTRAINT chk_absensi_status_jam
        CHECK ((status_kehadiran = 'hadir' AND jam_masuk IS NOT NULL AND jam_keluar IS NOT NULL)
            OR (status_kehadiran = 'tidak_hadir' AND jam_masuk IS NULL AND jam_keluar IS NULL)
            OR status_kehadiran = 'perlu_diperiksa'),
    CONSTRAINT chk_absensi_non_negatif
        CHECK (menit_terlambat >= 0 AND menit_lembur >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================================================
-- 4. MODUL PERIODE & ENGINE PERHITUNGAN GAJI (AB 01, AB 04-09, AB 10) - Anggota 4 (Daffa)
-- Kamus Data 3.3:
--   PERIODE_GAJI : id_periode (PK), ditutup_oleh (FK), jenis_periode, tanggal_awal,
--                  tanggal_akhir, tanggal_bayar_rencana, status, ditutup_pada
--   GAJI         : id_gaji (PK), id_pekerja (FK), id_periode (FK), gaji_pokok, total_lembur,
--                  potongan_telat, total_potongan_kasbon, total_koreksi, gaji_bruto,
--                  gaji_bersih, status_bayar, dibayar_pada
--   DETAIL_GAJI  : id_detail (PK), id_gaji (FK), id_upah (FK), id_absensi (FK, UK opsional),
--                  tanggal, nominal_upah, tarif_per_jam, nilai_pokok, menit_telat,
--                  jam_lembur, nilai_lembur, potongan_telat
-- =============================================================================
CREATE TABLE periode_gaji (
    id_periode            INT AUTO_INCREMENT PRIMARY KEY,
    ditutup_oleh          INT DEFAULT NULL,
    jenis_periode         ENUM('mingguan', 'bulanan') NOT NULL,
    tanggal_awal          DATE NOT NULL,
    tanggal_akhir         DATE NOT NULL,
    tanggal_bayar_rencana DATE NOT NULL,
    status                ENUM('terbuka', 'tertutup') NOT NULL DEFAULT 'terbuka',
    ditutup_pada          DATETIME DEFAULT NULL,
    created_at            TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at            TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_periode_penutup
        FOREIGN KEY (ditutup_oleh) REFERENCES pengguna(id_pengguna)
        ON DELETE SET NULL,
    CONSTRAINT chk_periode_tanggal
        CHECK (tanggal_akhir >= tanggal_awal)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE gaji (
    id_gaji               INT AUTO_INCREMENT PRIMARY KEY,
    id_pekerja            INT NOT NULL,
    id_periode            INT NOT NULL,
    gaji_pokok            DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    total_lembur          DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    potongan_telat        DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    total_potongan_kasbon DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    total_koreksi         DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    gaji_bruto            DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    gaji_bersih           DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    status_bayar          ENUM('belum', 'dibayar') NOT NULL DEFAULT 'belum',
    dibayar_pada          DATETIME DEFAULT NULL,
    created_at            TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at            TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_gaji_pekerja
        FOREIGN KEY (id_pekerja) REFERENCES pekerja(id_pekerja)
        ON DELETE RESTRICT,
    CONSTRAINT fk_gaji_periode
        FOREIGN KEY (id_periode) REFERENCES periode_gaji(id_periode)
        ON DELETE RESTRICT,
    -- ERD: Satu pekerja memiliki maksimal satu gaji per periode
    CONSTRAINT uk_gaji_pekerja_periode
        UNIQUE (id_pekerja, id_periode)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE detail_gaji (
    id_detail      INT AUTO_INCREMENT PRIMARY KEY,
    id_gaji        INT NOT NULL,
    id_upah        INT NOT NULL,
    id_absensi     INT DEFAULT NULL UNIQUE, -- NULL untuk hari bulanan tanpa absensi
    tanggal        DATE NOT NULL,
    nominal_upah   DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    tarif_per_jam  DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    nilai_pokok    DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    menit_telat    INT NOT NULL DEFAULT 0,
    jam_lembur     DECIMAL(10, 6) NOT NULL DEFAULT 0.00,
    nilai_lembur   DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    potongan_telat DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uk_detail_gaji_tanggal
        UNIQUE (id_gaji, tanggal),
    CONSTRAINT fk_detail_gaji
        FOREIGN KEY (id_gaji) REFERENCES gaji(id_gaji)
        ON DELETE CASCADE,
    CONSTRAINT fk_detail_upah
        FOREIGN KEY (id_upah) REFERENCES riwayat_upah(id_upah)
        ON DELETE RESTRICT,
    CONSTRAINT fk_detail_absensi
        FOREIGN KEY (id_absensi) REFERENCES absensi(id_absensi)
        ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================================================
-- 5. MODUL KASBON & KOREKSI ANTARPERIODE (AB 08, AB 11) - Anggota 5 (Adel)
-- Kamus Data 3.3:
--   KASBON          : id_kasbon (PK), id_pekerja (FK), tanggal, jumlah, keterangan
--   POTONGAN_KASBON : id_potongan (PK), id_gaji (FK), id_kasbon (FK), jumlah
--   KOREKSI_GAJI    : id_koreksi (PK), id_gaji_asal (FK), id_gaji_tujuan (FK),
--                     dicatat_oleh (FK), disetujui_oleh (FK opsional), tanggal,
--                     nilai_selisih, alasan, status, disetujui_pada
-- =============================================================================
CREATE TABLE kasbon (
    id_kasbon  INT AUTO_INCREMENT PRIMARY KEY,
    id_pekerja INT NOT NULL,
    tanggal    DATE NOT NULL,
    jumlah     DECIMAL(15, 2) NOT NULL,
    keterangan VARCHAR(255) DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_kasbon_pekerja
        FOREIGN KEY (id_pekerja) REFERENCES pekerja(id_pekerja)
        ON DELETE RESTRICT,
    CONSTRAINT chk_kasbon_jumlah
        CHECK (jumlah > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE potongan_kasbon (
    id_potongan INT AUTO_INCREMENT PRIMARY KEY,
    id_gaji     INT NOT NULL,
    id_kasbon   INT NOT NULL,
    jumlah      DECIMAL(15, 2) NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_potongan_gaji
        FOREIGN KEY (id_gaji) REFERENCES gaji(id_gaji)
        ON DELETE CASCADE,
    CONSTRAINT fk_potongan_kasbon
        FOREIGN KEY (id_kasbon) REFERENCES kasbon(id_kasbon)
        ON DELETE RESTRICT,
    CONSTRAINT uk_potongan_gaji_kasbon
        UNIQUE (id_gaji, id_kasbon),
    CONSTRAINT chk_jumlah_potongan_positif
        CHECK (jumlah > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE koreksi_gaji (
    id_koreksi     INT AUTO_INCREMENT PRIMARY KEY,
    id_gaji_asal   INT NOT NULL,
    -- id_gaji_tujuan bernilai NULL saat koreksi diajukan/disetujui,
    -- dan otomatis diisi saat perhitungan gaji periode berikutnya dijalankan (AB 11).
    -- Validasi id_gaji_asal <> id_gaji_tujuan ditegakkan pada layer service Go
    -- untuk menghindari konflik MySQL Error 3823 antara CHECK constraint dan FOREIGN KEY.
    id_gaji_tujuan INT DEFAULT NULL,
    dicatat_oleh   INT NOT NULL,
    disetujui_oleh INT DEFAULT NULL,
    tanggal        DATE NOT NULL,
    nilai_selisih  DECIMAL(15, 2) NOT NULL, -- Positif menambah gaji tujuan, negatif mengurangi
    alasan         VARCHAR(255) NOT NULL,
    status         ENUM('diajukan', 'disetujui', 'diterapkan') NOT NULL DEFAULT 'diajukan',
    disetujui_pada DATETIME DEFAULT NULL,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at     TIMESTAMP NULL ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_koreksi_gaji_asal
        FOREIGN KEY (id_gaji_asal) REFERENCES gaji(id_gaji)
        ON DELETE RESTRICT,
    CONSTRAINT fk_koreksi_gaji_tujuan
        FOREIGN KEY (id_gaji_tujuan) REFERENCES gaji(id_gaji)
        ON DELETE SET NULL,
    CONSTRAINT fk_koreksi_pencatat
        FOREIGN KEY (dicatat_oleh) REFERENCES pengguna(id_pengguna)
        ON DELETE RESTRICT,
    CONSTRAINT fk_koreksi_penyetuju
        FOREIGN KEY (disetujui_oleh) REFERENCES pengguna(id_pengguna)
        ON DELETE SET NULL,
    CONSTRAINT chk_koreksi_selisih_tidak_nol
        CHECK (nilai_selisih <> 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =============================================================================
-- DATA AWAL (SEEDER MASTER SHIFT) - AB 03
-- =============================================================================
INSERT INTO shift (id_shift, nama_shift, jam_mulai, jam_selesai) VALUES
    (1, 'Pagi', '07:00:00', '15:00:00'),
    (2, 'Siang', '15:00:00', '23:00:00');

-- =============================================================================
-- DATA DUMMY DEMONSTRASI - KELOMPOK 3 (SIAP DEMO PRESENTASI)
-- Catatan:
--   - Password akun admin & pemilik: password123
--   - Periode 1 (09-14 Nov 2026) berstatus 'tertutup' & dibayar (untuk Slip, Rekap,
--     dan pengujian kunci edit absensi periode tertutup).
--   - Periode 2 (16-21 Nov 2026) berstatus 'terbuka' (berisi contoh telat <=15 mnt,
--     telat >15 mnt, lembur 1 & 2 jam, perubahan tarif tengah minggu, serta 1 data
--     absensi berstatus 'perlu_diperiksa' milik Siti pada 20 Nov 2026).
--   - Periode 3 (01-30 Nov 2026) berstatus 'terbuka' (untuk demo gaji bulanan penuh
--     Bima & prorata 15/30 Rina Marlina).
-- =============================================================================

-- 1. Pengguna default (password: password123)
INSERT INTO pengguna (id_pengguna, username, password_hash, nama_lengkap, peran, aktif) VALUES
    (1, 'admin', '$2a$10$uTbvuMtgpfJkFGrbYQDwEOhzXwwPPOQx.ohKDVRopdKvVY6dzAaTW', 'Muhammad Naufal Alghifari (Admin Penggajian)', 'admin', 1),
    (2, 'pemilik', '$2a$10$uTbvuMtgpfJkFGrbYQDwEOhzXwwPPOQx.ohKDVRopdKvVY6dzAaTW', 'Bapak H. Hendra (Pemilik Konveksi)', 'pemilik', 1);

-- 2. Master Pekerja (4 harian, 2 bulanan; termasuk 1 masuk tengah bulan & 1 nonaktif)
INSERT INTO pekerja (id_pekerja, nama, jenis_pekerja, jabatan, kontak, tanggal_masuk, tanggal_keluar) VALUES
    (1, 'Ayu Lestari', 'harian', 'Penjahit Senior', '081234560001', '2026-01-05', NULL),
    (2, 'Rudi Santoso', 'harian', 'Operator Obras', '081234560002', '2026-02-01', NULL),
    (3, 'Siti Aminah', 'harian', 'Finishing & Setrika', '081234560003', '2026-03-01', NULL),
    (4, 'Bima Pratama', 'bulanan', 'Kepala Produksi', '081234560004', '2026-01-01', NULL),
    (5, 'Rina Marlina', 'bulanan', 'Admin Gudang Kain', '081234560005', '2026-11-16', NULL),
    (6, 'Dedi Kurniawan', 'harian', 'Pemotong Pola', '081234560006', '2026-01-10', '2026-11-14');

-- 3. Riwayat Upah (Ayu mengalami kenaikan tarif di tengah Periode 2 pada 18 Nov 2026)
INSERT INTO riwayat_upah (id_upah, id_pekerja, berlaku_mulai, nominal, keterangan) VALUES
    (1, 1, '2026-01-05', 100000.00, 'Tarif upah awal'),
    (2, 1, '2026-11-18', 120000.00, 'Kenaikan tarif penjahit senior'),
    (3, 2, '2026-02-01', 110000.00, 'Tarif upah awal'),
    (4, 3, '2026-03-01', 95000.00, 'Tarif upah awal'),
    (5, 4, '2026-01-01', 3460000.00, 'Gaji bulanan awal'),
    (6, 5, '2026-11-16', 3000000.00, 'Gaji bulanan awal'),
    (7, 6, '2026-01-10', 100000.00, 'Tarif upah awal');

-- 4. Periode Gaji (1 mingguan tertutup, 1 mingguan terbuka, 1 bulanan terbuka)
INSERT INTO periode_gaji (id_periode, ditutup_oleh, jenis_periode, tanggal_awal, tanggal_akhir, tanggal_bayar_rencana, status, ditutup_pada) VALUES
    (1, 2, 'mingguan', '2026-11-09', '2026-11-14', '2026-11-14', 'tertutup', '2026-11-14 18:00:00'),
    (2, NULL, 'mingguan', '2026-11-16', '2026-11-21', '2026-11-21', 'terbuka', NULL),
    (3, NULL, 'bulanan', '2026-11-01', '2026-11-30', '2026-11-30', 'terbuka', NULL);

-- 5. Jadwal Shift
-- Periode 1: 09-14 Nov 2026 (Senin-Sabtu) untuk Ayu, Rudi, Siti, Dedi
INSERT INTO jadwal_shift (id_jadwal, id_pekerja, id_shift, tanggal) VALUES
    (1, 1, 1, '2026-11-09'), (2, 1, 1, '2026-11-10'), (3, 1, 1, '2026-11-11'),
    (4, 1, 1, '2026-11-12'), (5, 1, 1, '2026-11-13'), (6, 1, 1, '2026-11-14'),
    (7, 2, 1, '2026-11-09'), (8, 2, 1, '2026-11-10'), (9, 2, 1, '2026-11-11'),
    (10, 2, 1, '2026-11-12'), (11, 2, 1, '2026-11-13'), (12, 2, 1, '2026-11-14'),
    (13, 3, 2, '2026-11-09'), (14, 3, 2, '2026-11-10'), (15, 3, 2, '2026-11-11'),
    (16, 3, 2, '2026-11-12'), (17, 3, 2, '2026-11-13'), (18, 3, 2, '2026-11-14'),
    (19, 6, 1, '2026-11-09'), (20, 6, 1, '2026-11-10'), (21, 6, 1, '2026-11-11'),
    (22, 6, 1, '2026-11-12'), (23, 6, 1, '2026-11-13'), (24, 6, 1, '2026-11-14'),
-- Periode 2: 16-21 Nov 2026 (Senin-Sabtu) untuk Ayu, Rudi, Siti (Dedi sudah keluar 14 Nov)
    (25, 1, 1, '2026-11-16'), (26, 1, 1, '2026-11-17'), (27, 1, 1, '2026-11-18'),
    (28, 1, 1, '2026-11-19'), (29, 1, 1, '2026-11-20'), (30, 1, 1, '2026-11-21'),
    (31, 2, 1, '2026-11-16'), (32, 2, 1, '2026-11-17'), (33, 2, 1, '2026-11-18'),
    (34, 2, 1, '2026-11-19'), (35, 2, 1, '2026-11-20'), (36, 2, 1, '2026-11-21'),
    (37, 3, 2, '2026-11-16'), (38, 3, 2, '2026-11-17'), (39, 3, 2, '2026-11-18'),
    (40, 3, 2, '2026-11-19'), (41, 3, 2, '2026-11-20'), (42, 3, 2, '2026-11-21'),
-- Periode 3 (Bulanan): contoh jadwal Bima & Rina pada Nov 2026
    (43, 4, 1, '2026-11-16'), (44, 4, 1, '2026-11-17'), (45, 4, 1, '2026-11-18'),
    (46, 5, 1, '2026-11-16'), (47, 5, 1, '2026-11-17');

-- 6. Absensi
INSERT INTO absensi (id_absensi, id_jadwal, status_kehadiran, jam_masuk, jam_keluar, menit_terlambat, menit_lembur, keterangan) VALUES
-- Periode 1 (semua terverifikasi)
    (1, 1, 'hadir', '2026-11-09 07:00:00', '2026-11-09 15:00:00', 0, 0, 'Hadir normal'),
    (2, 2, 'hadir', '2026-11-10 07:00:00', '2026-11-10 15:00:00', 0, 0, 'Hadir normal'),
    (3, 3, 'hadir', '2026-11-11 07:00:00', '2026-11-11 15:00:00', 0, 0, 'Hadir normal'),
    (4, 4, 'hadir', '2026-11-12 07:00:00', '2026-11-12 15:00:00', 0, 0, 'Hadir normal'),
    (5, 5, 'hadir', '2026-11-13 07:00:00', '2026-11-13 15:00:00', 0, 0, 'Hadir normal'),
    (6, 6, 'hadir', '2026-11-14 07:00:00', '2026-11-14 15:00:00', 0, 0, 'Hadir normal'),
    (7, 7, 'hadir', '2026-11-09 07:00:00', '2026-11-09 15:00:00', 0, 0, 'Hadir normal'),
    (8, 8, 'hadir', '2026-11-10 07:00:00', '2026-11-10 15:00:00', 0, 0, 'Hadir normal'),
    (9, 9, 'hadir', '2026-11-11 07:00:00', '2026-11-11 15:00:00', 0, 0, 'Hadir normal'),
    (10, 10, 'hadir', '2026-11-12 07:00:00', '2026-11-12 15:00:00', 0, 0, 'Hadir normal'),
    (11, 11, 'hadir', '2026-11-13 07:00:00', '2026-11-13 15:00:00', 0, 0, 'Hadir normal'),
    (12, 12, 'hadir', '2026-11-14 07:00:00', '2026-11-14 15:00:00', 0, 0, 'Hadir normal'),
    (13, 13, 'hadir', '2026-11-09 15:00:00', '2026-11-09 23:00:00', 0, 0, 'Hadir normal'),
    (14, 14, 'hadir', '2026-11-10 15:00:00', '2026-11-10 23:00:00', 0, 0, 'Hadir normal'),
    (15, 15, 'hadir', '2026-11-11 15:00:00', '2026-11-11 23:00:00', 0, 0, 'Hadir normal'),
    (16, 16, 'hadir', '2026-11-12 15:00:00', '2026-11-12 23:00:00', 0, 0, 'Hadir normal'),
    (17, 17, 'hadir', '2026-11-13 15:00:00', '2026-11-13 23:00:00', 0, 0, 'Hadir normal'),
    (18, 18, 'tidak_hadir', NULL, NULL, 0, 0, 'Izin keperluan keluarga'),
    (19, 19, 'hadir', '2026-11-09 07:00:00', '2026-11-09 15:00:00', 0, 0, 'Hadir normal'),
    (20, 20, 'hadir', '2026-11-10 07:00:00', '2026-11-10 15:00:00', 0, 0, 'Hadir normal'),
    (21, 21, 'hadir', '2026-11-11 07:00:00', '2026-11-11 15:00:00', 0, 0, 'Hadir normal'),
    (22, 22, 'hadir', '2026-11-12 07:00:00', '2026-11-12 15:00:00', 0, 0, 'Hadir normal'),
    (23, 23, 'hadir', '2026-11-13 07:00:00', '2026-11-13 15:00:00', 0, 0, 'Hadir normal'),
    (24, 24, 'hadir', '2026-11-14 07:00:00', '2026-11-14 15:00:00', 0, 0, 'Hadir normal'),
-- Periode 2 (skenario uji: telat 10 mnt vs 20 mnt, lembur 2 jam & 1 jam, tidak hadir, perlu_diperiksa)
    (25, 25, 'hadir', '2026-11-16 07:00:00', '2026-11-16 15:00:00', 0, 0, 'Hadir normal'),
    (26, 26, 'hadir', '2026-11-17 07:10:00', '2026-11-17 15:00:00', 10, 0, 'Terlambat 10 menit (toleransi <= 15 mnt)'),
    (27, 27, 'hadir', '2026-11-18 07:00:00', '2026-11-18 17:00:00', 0, 120, 'Lembur 2 jam (tarif baru Rp120.000)'),
    (28, 28, 'hadir', '2026-11-19 07:20:00', '2026-11-19 15:00:00', 20, 0, 'Terlambat 20 menit (potong 1 jam)'),
    (29, 29, 'hadir', '2026-11-20 07:00:00', '2026-11-20 15:00:00', 0, 0, 'Hadir normal'),
    (30, 30, 'hadir', '2026-11-21 07:00:00', '2026-11-21 15:00:00', 0, 0, 'Hadir normal'),
    (31, 31, 'hadir', '2026-11-16 07:00:00', '2026-11-16 15:00:00', 0, 0, 'Hadir normal'),
    (32, 32, 'hadir', '2026-11-17 07:00:00', '2026-11-17 15:00:00', 0, 0, 'Hadir normal'),
    (33, 33, 'hadir', '2026-11-18 07:00:00', '2026-11-18 16:00:00', 0, 60, 'Lembur 1 jam (1,5x)'),
    (34, 34, 'hadir', '2026-11-19 07:00:00', '2026-11-19 15:00:00', 0, 0, 'Hadir normal'),
    (35, 35, 'tidak_hadir', NULL, NULL, 0, 0, 'Sakit'),
    (36, 36, 'hadir', '2026-11-21 07:00:00', '2026-11-21 15:00:00', 0, 0, 'Hadir normal'),
    (37, 37, 'hadir', '2026-11-16 15:00:00', '2026-11-16 23:00:00', 0, 0, 'Hadir normal'),
    (38, 38, 'hadir', '2026-11-17 15:00:00', '2026-11-17 23:00:00', 0, 0, 'Hadir normal'),
    (39, 39, 'hadir', '2026-11-18 15:00:00', '2026-11-18 23:00:00', 0, 0, 'Hadir normal'),
    (40, 40, 'hadir', '2026-11-19 15:00:00', '2026-11-19 23:00:00', 0, 0, 'Hadir normal'),
    (41, 41, 'perlu_diperiksa', '2026-11-20 15:00:00', NULL, 0, 0, 'Jam keluar belum dicatat'),
    (42, 42, 'hadir', '2026-11-21 15:00:00', '2026-11-21 23:00:00', 0, 0, 'Hadir normal'),
-- Periode 3 (Bulanan: Bima lembur & telat, Rina masuk tengah bulan)
    (43, 43, 'hadir', '2026-11-16 07:00:00', '2026-11-16 17:00:00', 0, 120, 'Lembur kontrol produksi'),
    (44, 44, 'hadir', '2026-11-17 07:20:00', '2026-11-17 15:00:00', 20, 0, 'Terlambat 20 menit'),
    (45, 45, 'hadir', '2026-11-18 07:00:00', '2026-11-18 15:00:00', 0, 0, 'Hadir normal'),
    (46, 46, 'hadir', '2026-11-16 07:00:00', '2026-11-16 15:00:00', 0, 0, 'Hadir normal'),
    (47, 47, 'hadir', '2026-11-17 07:00:00', '2026-11-17 15:00:00', 0, 0, 'Hadir normal');

-- 7. Kasbon Pekerja
INSERT INTO kasbon (id_kasbon, id_pekerja, tanggal, jumlah, keterangan) VALUES
    (1, 1, '2026-11-10', 500000.00, 'Biaya sekolah anak'),
    (2, 2, '2026-11-17', 250000.00, 'Perbaikan motor');

-- 8. Gaji Periode 1 (Seluruhnya dibayar)
INSERT INTO gaji (id_gaji, id_pekerja, id_periode, gaji_pokok, total_lembur, potongan_telat, total_potongan_kasbon, total_koreksi, gaji_bruto, gaji_bersih, status_bayar, dibayar_pada) VALUES
    (1, 1, 1, 600000.00, 0.00, 0.00, 180000.00, 0.00, 600000.00, 420000.00, 'dibayar', '2026-11-14 16:30:00'),
    (2, 2, 1, 660000.00, 0.00, 0.00, 0.00, 0.00, 660000.00, 660000.00, 'dibayar', '2026-11-14 16:30:00'),
    (3, 3, 1, 475000.00, 0.00, 0.00, 0.00, 0.00, 475000.00, 475000.00, 'dibayar', '2026-11-14 16:30:00'),
    (4, 6, 1, 600000.00, 0.00, 0.00, 0.00, 0.00, 600000.00, 600000.00, 'dibayar', '2026-11-14 16:30:00');

-- 9. Detail Gaji Periode 1
INSERT INTO detail_gaji (id_gaji, id_upah, id_absensi, tanggal, nominal_upah, tarif_per_jam, nilai_pokok, menit_telat, jam_lembur, nilai_lembur, potongan_telat) VALUES
-- Ayu (gaji 1, tarif 100.000/hari, 12.500/jam)
    (1, 1, 1, '2026-11-09', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (1, 1, 2, '2026-11-10', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (1, 1, 3, '2026-11-11', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (1, 1, 4, '2026-11-12', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (1, 1, 5, '2026-11-13', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (1, 1, 6, '2026-11-14', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
-- Rudi (gaji 2, tarif 110.000/hari, 13.750/jam)
    (2, 3, 7, '2026-11-09', 110000.00, 13750.00, 110000.00, 0, 0.000000, 0.00, 0.00),
    (2, 3, 8, '2026-11-10', 110000.00, 13750.00, 110000.00, 0, 0.000000, 0.00, 0.00),
    (2, 3, 9, '2026-11-11', 110000.00, 13750.00, 110000.00, 0, 0.000000, 0.00, 0.00),
    (2, 3, 10, '2026-11-12', 110000.00, 13750.00, 110000.00, 0, 0.000000, 0.00, 0.00),
    (2, 3, 11, '2026-11-13', 110000.00, 13750.00, 110000.00, 0, 0.000000, 0.00, 0.00),
    (2, 3, 12, '2026-11-14', 110000.00, 13750.00, 110000.00, 0, 0.000000, 0.00, 0.00),
-- Siti (gaji 3, tarif 95.000/hari, 11.875/jam; 14 Nov tidak hadir -> nilai_pokok = 0)
    (3, 4, 13, '2026-11-09', 95000.00, 11875.00, 95000.00, 0, 0.000000, 0.00, 0.00),
    (3, 4, 14, '2026-11-10', 95000.00, 11875.00, 95000.00, 0, 0.000000, 0.00, 0.00),
    (3, 4, 15, '2026-11-11', 95000.00, 11875.00, 95000.00, 0, 0.000000, 0.00, 0.00),
    (3, 4, 16, '2026-11-12', 95000.00, 11875.00, 95000.00, 0, 0.000000, 0.00, 0.00),
    (3, 4, 17, '2026-11-13', 95000.00, 11875.00, 95000.00, 0, 0.000000, 0.00, 0.00),
    (3, 4, 18, '2026-11-14', 95000.00, 11875.00, 0.00, 0, 0.000000, 0.00, 0.00),
-- Dedi (gaji 4, tarif 100.000/hari, 12.500/jam)
    (4, 7, 19, '2026-11-09', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (4, 7, 20, '2026-11-10', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (4, 7, 21, '2026-11-11', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (4, 7, 22, '2026-11-12', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (4, 7, 23, '2026-11-13', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00),
    (4, 7, 24, '2026-11-14', 100000.00, 12500.00, 100000.00, 0, 0.000000, 0.00, 0.00);

-- 10. Potongan Kasbon Periode 1 (Ayu: 30% x Rp600.000 = Rp180.000; sisa kasbon Rp320.000)
INSERT INTO potongan_kasbon (id_potongan, id_gaji, id_kasbon, jumlah) VALUES
    (1, 1, 1, 180000.00);

-- 11. Koreksi Gaji dari Periode 1 (1 diajukan untuk demo Persetujuan Pemilik, 1 disetujui siap masuk ke Periode 2)
INSERT INTO koreksi_gaji (id_koreksi, id_gaji_asal, id_gaji_tujuan, dicatat_oleh, disetujui_oleh, tanggal, nilai_selisih, alasan, status, disetujui_pada) VALUES
    (1, 1, NULL, 1, NULL, '2026-11-16', 25000.00, 'Penyesuaian lembur 11 Nov 2026 yang belum tercatat', 'diajukan', NULL),
    (2, 2, NULL, 1, 2, '2026-11-16', 15000.00, 'Kompensasi selisih perhitungan upah periode 1', 'disetujui', '2026-11-16 14:00:00');

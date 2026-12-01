package repository

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"log"

	"github.com/go-sql-driver/mysql"

	"github.com/naxgari/Konveksi_Mitra_Jaya/internal/model"
)

type PenggunaRepo struct {
	DB *sql.DB
}

func (r *PenggunaRepo) TambahPengguna(ctx context.Context, u model.Pengguna) (int64, error) {
	aktif := 0
	if u.Aktif {
		aktif = 1
	}

	res, err := r.DB.ExecContext(ctx,
		`INSERT INTO pengguna (username, password_hash, nama_lengkap, peran, aktif)
		 VALUES (?, ?, ?, ?, ?)`,
		u.Username, u.PasswordHash, u.NamaLengkap, string(u.Peran), aktif,
	)
	if err != nil {
		var mysqlErr *mysql.MySQLError
		if errors.As(err, &mysqlErr) && mysqlErr.Number == 1062 {
			return 0, model.ErrUsernameSudahDipakai
		}
		return 0, fmt.Errorf("tambah pengguna: %w", err)
	}
	return res.LastInsertId()
}

func (r *PenggunaRepo) CariByUsername(ctx context.Context, username string) (model.Pengguna, error) {
	var u model.Pengguna
	var peran string
	var aktif int

	err := r.DB.QueryRowContext(ctx,
		`SELECT id_pengguna, username, password_hash, nama_lengkap, peran, aktif, created_at
		 FROM pengguna
		 WHERE username = ? AND aktif = 1`,
		username,
	).Scan(&u.ID, &u.Username, &u.PasswordHash, &u.NamaLengkap, &peran, &aktif, &u.CreatedAt)

	if errors.Is(err, sql.ErrNoRows) {
		return u, model.ErrNotFound
	}
	if err != nil {
		return u, fmt.Errorf("cari pengguna %s: %w", username, err)
	}

	u.Peran = model.PeranPengguna(peran)
	u.Aktif = aktif == 1
	return u, nil
}

func (r *PenggunaRepo) CariByID(ctx context.Context, id int64) (model.Pengguna, error) {
	var u model.Pengguna
	var peran string
	var aktif int

	err := r.DB.QueryRowContext(ctx,
		`SELECT id_pengguna, username, password_hash, nama_lengkap, peran, aktif, created_at
		 FROM pengguna
		 WHERE id_pengguna = ?`,
		id,
	).Scan(&u.ID, &u.Username, &u.PasswordHash, &u.NamaLengkap, &peran, &aktif, &u.CreatedAt)

	if errors.Is(err, sql.ErrNoRows) {
		return u, model.ErrNotFound
	}
	if err != nil {
		return u, fmt.Errorf("cari pengguna id %d: %w", id, err)
	}

	u.Peran = model.PeranPengguna(peran)
	u.Aktif = aktif == 1
	return u, nil
}

func (r *PenggunaRepo) SimpanSesi(ctx context.Context, s model.Sesi) error {
	_, err := r.DB.ExecContext(ctx,
		`INSERT INTO sesi (token, id_pengguna, expired_at) VALUES (?, ?, ?)`,
		s.Token, s.IDPengguna, s.ExpiredAt,
	)
	if err != nil {
		return fmt.Errorf("simpan sesi: %w", err)
	}
	return nil
}

func (r *PenggunaRepo) CariSesiValid(ctx context.Context, token string) (model.Sesi, error) {
	var s model.Sesi
	var peran string
	var aktif int

	err := r.DB.QueryRowContext(ctx,
		`SELECT s.token, s.id_pengguna, s.expired_at, s.created_at,
		        p.id_pengguna, p.username, p.nama_lengkap, p.peran, p.aktif, p.created_at
		 FROM sesi s
		 JOIN pengguna p ON p.id_pengguna = s.id_pengguna
		 WHERE s.token = ? AND s.expired_at > NOW() AND p.aktif = 1`,
		token,
	).Scan(
		&s.Token, &s.IDPengguna, &s.ExpiredAt, &s.CreatedAt,
		&s.Pengguna.ID, &s.Pengguna.Username, &s.Pengguna.NamaLengkap, &peran, &aktif, &s.Pengguna.CreatedAt,
	)

	if errors.Is(err, sql.ErrNoRows) {
		return s, model.ErrSesiTidakValid
	}
	if err != nil {
		return s, fmt.Errorf("cari sesi valid: %w", err)
	}

	s.Pengguna.Peran = model.PeranPengguna(peran)
	s.Pengguna.Aktif = aktif == 1
	return s, nil
}

func (r *PenggunaRepo) HapusSesi(ctx context.Context, token string) error {
	_, err := r.DB.ExecContext(ctx, `DELETE FROM sesi WHERE token = ?`, token)
	if err != nil {
		return fmt.Errorf("hapus sesi: %w", err)
	}
	return nil
}

func (r *PenggunaRepo) HapusSesiKedaluwarsa(ctx context.Context) error {
	_, err := r.DB.ExecContext(ctx, `DELETE FROM sesi WHERE expired_at <= NOW()`)
	return err
}

func (r *PenggunaRepo) HitungPengguna(ctx context.Context) (int, error) {
	var total int
	err := r.DB.QueryRowContext(ctx, `SELECT COUNT(*) FROM pengguna`).Scan(&total)
	if err != nil {
		return 0, fmt.Errorf("hitung pengguna: %w", err)
	}
	return total, nil
}

// AmbilRingkasanDashboard mengambil ringkasan metrik utama untuk halaman Beranda.
func (r *PenggunaRepo) AmbilRingkasanDashboard(ctx context.Context) model.RingkasanDashboard {
	d := model.RingkasanDashboard{
		TotalGajiPeriodeBerjalan: "0.00",
		TotalSaldoKasbon:         "0.00",
	}

	const filterAktif = `tanggal_masuk <= CURDATE() AND (tanggal_keluar IS NULL OR tanggal_keluar >= CURDATE())`

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COUNT(*) FROM pekerja WHERE `+filterAktif,
	).Scan(&d.TotalPekerjaAktif); err != nil {
		log.Printf("dashboard total pekerja aktif: %v", err)
	}

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COUNT(*) FROM pekerja WHERE `+filterAktif+` AND jenis_pekerja = 'harian'`,
	).Scan(&d.PekerjaHarianAktif); err != nil {
		log.Printf("dashboard pekerja harian aktif: %v", err)
	}

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COUNT(*) FROM pekerja WHERE `+filterAktif+` AND jenis_pekerja = 'bulanan'`,
	).Scan(&d.PekerjaBulananAktif); err != nil {
		log.Printf("dashboard pekerja bulanan aktif: %v", err)
	}

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COUNT(*) FROM periode_gaji WHERE status = 'terbuka'`,
	).Scan(&d.PeriodeTerbuka); err != nil {
		log.Printf("dashboard periode terbuka: %v", err)
	}

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COUNT(*)
		 FROM jadwal_shift js
		 LEFT JOIN absensi a ON a.id_jadwal = js.id_jadwal
		 WHERE a.id_absensi IS NULL OR a.status_kehadiran = 'perlu_diperiksa'`,
	).Scan(&d.AbsensiPerluPeriksa); err != nil {
		log.Printf("dashboard absensi perlu periksa: %v", err)
	}

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COUNT(*)
		 FROM kasbon k
		 LEFT JOIN (
			SELECT pk.id_kasbon, SUM(pk.jumlah) AS total
			FROM potongan_kasbon pk
			JOIN gaji g ON g.id_gaji = pk.id_gaji
			WHERE g.status_bayar = 'dibayar'
			GROUP BY pk.id_kasbon
		 ) paid ON paid.id_kasbon = k.id_kasbon
		 WHERE k.jumlah > COALESCE(paid.total, 0)`,
	).Scan(&d.KasbonAktif); err != nil {
		log.Printf("dashboard kasbon aktif: %v", err)
	}

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COALESCE(SUM(g.gaji_bersih), 0)
		 FROM gaji g
		 JOIN periode_gaji p ON p.id_periode = g.id_periode
		 WHERE p.status = 'terbuka'`,
	).Scan(&d.TotalGajiPeriodeBerjalan); err != nil {
		log.Printf("dashboard total gaji periode berjalan: %v", err)
	}

	if err := r.DB.QueryRowContext(ctx,
		`SELECT COALESCE(SUM(GREATEST(k.jumlah - COALESCE((
			SELECT SUM(pk.jumlah)
			FROM potongan_kasbon pk
			JOIN gaji g ON g.id_gaji = pk.id_gaji
			WHERE pk.id_kasbon = k.id_kasbon AND g.status_bayar = 'dibayar'
		 ), 0), 0)), 0)
		 FROM kasbon k`,
	).Scan(&d.TotalSaldoKasbon); err != nil {
		log.Printf("dashboard total saldo kasbon: %v", err)
	}

	return d
}

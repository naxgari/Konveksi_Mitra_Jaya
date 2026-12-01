# Panduan Presentasi, Pemahaman Kode & Skrip Tanya-Jawab — Kelompok 3

Dokumen ini disusun sebagai panduan resmi kelompok untuk menghadapi presentasi **Sistem Manajemen Penggajian dan Absensi Konveksi Mitra Jaya** berdasarkan **job desc masing-masing anggota** pada form final project Kelompok 3.

---

## 1. Aturan Presentasi & Pembagian Waktu (Maksimal 15 Menit)

1. **Tanpa file/slide presentasi** (langsung maju saat giliran tiba, total maksimal 15 menit termasuk persiapan).
2. **Sesi 1 — Demo Program Langsung (±3 menit):**
   - Dilakukan oleh **1 perwakilan kelompok saja** (**Muhammad Naufal Alghifari**) — bukan bergantian.
   - Fokus menunjukkan **alur aplikasi berjalan di browser** menggunakan data dummy dari `db/schema.sql`, **tanpa menjelaskan logic isi kode program**.
3. **Sesi 2 — Tanya Jawab per Anggota (±10–12 menit):**
   - Dosen mengajukan pertanyaan kepada **masing-masing mahasiswa** sesuai job desc kode program yang didaftarkan.
   - Setiap anggota wajib memahami **struktur file**, **alur handler → service → repository → MySQL**, serta **validasi/aturan bisnis** di bagiannya masing-masing.

---

## 2. Skrip Demo Langsung ±3 Menit (Untuk Perwakilan / Koordinator)

### Persiapan Sebelum Maju
1. Pastikan MySQL berjalan dan import `db/schema.sql` ke database `konveksi_mitra_jaya` (sudah berisi **2 akun pengguna**, **2 shift**, **6 pekerja**, **3 periode gaji**, **47 jadwal & absensi**, **2 kasbon**, **1 potongan kasbon**, dan **2 koreksi gaji**).
2. Jalankan server dari root proyek:
   ```powershell
   go run ./cmd/web
   ```
3. Buka browser ke `http://localhost:8080`.

### Urutan Klik di Depan Dosen (±3 Menit)
1. **Login Admin (`admin` / `password123`) & Dashboard (`/`):**
   - Tunjukkan ringkasan KPI: **5 pekerja aktif** (`3` harian, `2` bulanan — Dedi nonaktif), **1 absensi perlu diperiksa**, **2 periode terbuka**, dan **saldo kasbon aktif**.
2. **Data Pekerja & Riwayat Upah (`/pekerja`):**
   - Klik **Ayu Lestari**: tunjukkan riwayat upahnya punya 2 baris (`Rp100.000` awal dan kenaikan `Rp120.000` mulai `18 Nov 2026`).
   - Tunjukkan juga **Rina Marlina** (`bulanan`, masuk `16 Nov 2026` untuk prorata) dan **Dedi Kurniawan** (status berhenti `14 Nov 2026` tapi datanya tetap tersimpan).
3. **Shift, Jadwal & Pemeriksaan Absensi (`/absensi/pemeriksaan`):**
   - Tunjukkan 1 baris milik **Siti Aminah** (`20 Nov 2026`) masih berstatus `Perlu diperiksa` (jam keluar belum diisi).
   - Klik **Catat** → lengkapi status `Hadir`, jam keluar `23:00` → **Simpan**. Kembali ke list, jelaskan status sudah `Hadir`.
4. **Penggajian Periode 2 Mingguan (`/periode/2`):**
   - Klik tombol **Hitung Semua Draf**.
   - Buka **Rincian** milik **Ayu**: tunjukkan hitungan otomatis tanggal `16–17 Nov` masih pakai tarif lama `Rp100.000`, sedangkan `18–21 Nov` sudah otomatis pakai tarif baru `Rp120.000`, telat `10 mnt` (`17 Nov`) tidak dipotong, telat `20 mnt` (`19 Nov`) dipotong 1 jam, lembur `2 jam` (`18 Nov`) dihitung `1,5×` jam pertama + `2×` jam kedua, serta potongan kasbon FIFO otomatis maksimal `30%` gaji bruto.
   - Buka **Rincian** milik **Rudi**: tunjukkan koreksi disetujui `+Rp15.000` dari Periode 1 otomatis ikut masuk ke gaji Periode 2.
   - Klik **Bayar** pada salah satu pekerja (atau semua pekerja di Periode 2 jika ingin sekalian mendemokan penutupan Periode 2).
5. **Penggajian Periode 3 Bulanan (`/periode/3`):**
   - Klik **Hitung Semua Draf** → tunjukkan gaji bulanan **Bima** (`Rp3.460.000`, `÷ 173 = Rp20.000/jam`) dan gaji prorata **Rina** (`15/30 × Rp3.000.000 = Rp1.500.000`).
6. **Ganti Akun Pemilik (`pemilik` / `password123`):**
   - Tunjukkan tombol mutasi (Tambah/Edit/Bayar) otomatis tidak muncul untuk Pemilik.
   - Buka `/koreksi` → klik **Setujui** pada koreksi milik **Ayu** (`+Rp25.000`).
   - Buka `/periode/1` (yang sudah `Tertutup`) dan tunjukkan slip gaji siap cetak (`/gaji/1/slip`, gunakan tombol cetak / Print Preview jika perlu) serta **Laporan Rekap** (`/laporan/rekap`).

---

## 3. Panduan Pemahaman & Skrip Penjelasan per Anggota

---

### Anggota 1: Muhammad Naufal Alghifari (`2404130057`) — Koordinator

**Job desc terdaftar:**
> *Membuat skema database MySQL (schema.sql), konfigurasi server dan routing utama (main.go), autentikasi login/logout (bcrypt dan session cookie), middleware otorisasi peran Admin/Pemilik serta proteksi CSRF, template layout/renderer bersama, dan halaman Dashboard ringkasan KPI.*

#### Peta File Tanggung Jawab
- `db/schema.sql` — Definisi 12 entitas tabel konveksi + tabel `sesi` beserta `FOREIGN KEY`, `UNIQUE`, `CHECK` constraint, dan data dummy demo.
- `.env` & `internal/config/config.go` — Membaca `ADDR`, `DB_DSN`, `COOKIE_SECURE`.
- `cmd/web/main.go` — Wiring repository/service/handler, pemisahan `rootMux` (publik: `/login`, `/register`) dan `privateMux` (dilindungi `RequireLogin` + `RequireRole`), connection pool MySQL (`loc=Local`), dan `http.NewCrossOriginProtection()`.
- `internal/model/pengguna.go`, `internal/repository/pengguna.go`, `internal/service/auth.go`, `internal/handler/auth.go` — Login, Register, Logout, auto-seeder, query KPI dashboard (`AmbilRingkasanDashboard`).
- `internal/middleware/auth.go`, `internal/middleware/logging.go` — `RequireLogin`, `UserResponseWriter`, `RequireRole`, dan logging request.
- `internal/handler/render.go`, `internal/handler/helper.go`, `internal/handler/halaman.go`, `templates/{layout,header,sidebar,footer,home,profil,auth/*}.html`.

#### Poin Kunci yang Wajib Dipahami
1. **Password & Sesi:** Password di-hash pakai `bcrypt.GenerateFromPassword`, diverifikasi saat login dengan `bcrypt.CompareHashAndPassword`. Token sesi dibuat acak `32 byte` hex (`crypto/rand`), disimpan di tabel `sesi` dengan `expired_at` 24 jam, lalu dikirim via cookie `session_token` (`HttpOnly`, `SameSiteLaxMode`).
2. **Otorisasi & CSRF:** Semua route operasional ada di `privateMux` yang dibungkus `middleware.RequireLogin`. Akses per fitur dibatasi lagi dengan `middleware.RequireRole(model.PeranAdmin)` atau `model.PeranPemilik`. Proteksi CSRF memakai `http.NewCrossOriginProtection().Handler(rootMux)` (bawaan Go 1.25+/1.26) yang memvalidasi header `Sec-Fetch-Site` dan `Origin` untuk request mutasi.
3. **Renderer Aman & Helper:** `Renderer.TampilStatus` me-render template ke `bytes.Buffer` lebih dulu sebelum menulis header HTTP supaya jika ada error template tidak menghasilkan HTML setengah jadi; fungsi `currentUser` disuntikkan via clone template dari `UserResponseWriter`.

#### Skrip Penjelasan (Siap Ucap)
> *"Bagian saya membangun pondasi aplikasi, skema database, keamanan akses, dan dashboard. Di `db/schema.sql`, saya merancang relasi 12 tabel utama beserta `sesi` dan constraint-nya agar aturan bisnis terjaga di level database. Pada `main.go` dan `config.go`, server membaca `.env`, membuka pool koneksi MySQL dengan zona waktu lokal, lalu memisahkan routing publik `/login` dan `/register` dari `privateMux` yang dilindungi middleware `RequireLogin`, `RequireRole`, dan proteksi CSRF `NewCrossOriginProtection`. Saat login, password dicek dengan `bcrypt`, lalu dibuat token acak 32 byte yang disimpan di tabel `sesi` dan cookie `HttpOnly`. Untuk tampilan bersama, `render.go` menyediakan `Renderer` dengan buffer dan menyuntikkan `currentUser` ke `layout.html` serta `sidebar.html`, dan `halaman.go` menampilkan ringkasan KPI pada `home.html`."*

#### Contoh Pertanyaan Dosen & Jawaban Singkat
1. **T: Kenapa tidak menyimpan password langsung atau memakai MD5?**  
   **J:** Karena tidak aman jika database bocor. Kami memakai `bcrypt` (`golang.org/x/crypto/bcrypt`) yang otomatis memberi *salt* unik per pengguna dan lambat terhadap *brute-force*.
2. **T: Bagaimana cara mencegah pengguna Admin memanggil endpoint khusus Pemilik (atau sebaliknya) lewat URL langsung?**  
   **J:** Selain menyembunyikan tombol di HTML, setiap route mutasi di `cmd/web/main.go` dibungkus `middleware.RequireRole(...)`. Jika perannya tidak cocok, server langsung mengembalikan `403 Forbidden`.
3. **T: Apa fungsi `http.NewCrossOriginProtection()`?**  
   **J:** Melindungi seluruh endpoint `POST` dari serangan CSRF lintas situs tanpa perlu menyisipkan hidden token manual di setiap form HTML, dengan memeriksa `Sec-Fetch-Site` dan `Origin` pada HTTP request.
4. **T: Kenapa `Renderer` merender ke `bytes.Buffer` dulu sebelum `WriteTo`?**  
   **J:** Supaya jika terjadi error saat eksekusi template, status `200 OK` dan HTML rusak tidak terlanjur terkirim ke browser, melainkan bisa diganti respon `500`.

---

### Anggota 2: Cahya Din Ramadhan (`2404130018`)

**Job desc terdaftar:**
> *Membuat fitur pengelolaan data pekerja harian dan bulanan, mulai dari tambah, lihat, edit, hingga penonaktifan pekerja. Selain itu, membuat fitur pencatatan upah awal, riwayat perubahan upah, validasi data, pencarian tarif upah sesuai tanggal kerja, serta tampilan kedua fitur tersebut.*

#### Peta File Tanggung Jawab
- `internal/model/pekerja.go` & `internal/model/riwayat_upah.go` — Struct `Pekerja` & `RiwayatUpah`.
- `internal/repository/pekerja.go` — Query CRUD `pekerja` (`Semua`, `CariByID`, `Tambah`, `TambahDenganUpahAwal`, `Ubah`, `Nonaktifkan`).
- `internal/repository/riwayat_upah.go` — Query `riwayat_upah` (`SemuaByPekerja`, `Tambah`, dan `TarifBerlaku`).
- `internal/service/pekerja.go` & `internal/service/riwayat_upah.go` — Validasi input, penetapan upah awal atomik (`BuatDenganUpahAwal`), dan validasi aturan bisnis `AB 01–02`.
- `internal/handler/pekerja.go` & `internal/handler/riwayat_upah.go` — Handler HTTP daftar, detail, form tambah/edit, nonaktif, dan riwayat upah.
- `templates/pekerja/{list,form,detail,upah_list,upah_form}.html` — Antarmuka pekerja & riwayat upah.

#### Poin Kunci yang Wajib Dipahami
1. **Tambah Pekerja + Upah Awal Atomik (`BuatDenganUpahAwal` / `TambahDenganUpahAwal`):** Saat Admin menambah pekerja baru di `/pekerja/form`, form langsung meminta `upah_awal` dan `keterangan_upah`. Service memvalidasi data pekerja dan nominal upah (`polaNominalUpah` `DECIMAL(15,2)` > 0), lalu repository menyimpannya dalam **1 transaksi SQL (`BeginTx`)**: insert ke `pekerja`, lalu insert ke `riwayat_upah` dengan `berlaku_mulai = tanggal_masuk`. Jika salah satu gagal, keduanya di-rollback.
2. **Soft-Deactive (`Nonaktifkan`):** Pekerja tidak pernah di-`DELETE` agar histori absensi, kasbon, dan gaji lama tetap utuh (`FOREIGN KEY ON DELETE RESTRICT`). Penonaktifan hanya mengisi `tanggal_keluar` (divalidasi tidak boleh sebelum `tanggal_masuk`).
3. **Riwayat Upah & `TarifBerlaku` (`AB 02`):** Satu pekerja hanya boleh punya 1 entri upah per `berlaku_mulai` (`UNIQUE(id_pekerja, berlaku_mulai)`, ditangani error MySQL `1062`), tanggal berlaku harus dalam masa aktif pekerja. Saat gaji menghitung tarif pada tanggal kerja tertentu, `TarifBerlaku` menjalankan query:
   `WHERE id_pekerja = ? AND berlaku_mulai <= ? ORDER BY berlaku_mulai DESC, id_upah DESC LIMIT 1`.

#### Skrip Penjelasan (Siap Ucap)
> *"Di bagian saya, saya menangani manajemen master pekerja dan riwayat upah pada `pekerja` dan `riwayat_upah`. Saat menambah pekerja baru (`harian` atau `bulanan`), fitur penetapan upah awal langsung disatukan lewat `BuatDenganUpahAwal` di `service/pekerja.go` dan disimpan secara atomik dalam satu transaksi database ke tabel `pekerja` dan `riwayat_upah` dengan `berlaku_mulai` sama dengan `tanggal_masuk`. Untuk penonaktifan pekerja, data tidak dihapus supaya histori gaji tetap utuh, melainkan diisi `tanggal_keluar` lewat `Nonaktifkan`. Pada modul riwayat upah, perubahan tarif tidak menimpa tarif lama, melainkan menambah baris baru dengan `berlaku_mulai` unik per pekerja (menangani duplikat MySQL 1062). Terakhir, fungsi `TarifBerlaku` mencari tarif terbaru yang `berlaku_mulai <= tanggal kerja`, sehingga jika ada kenaikan upah di tengah periode gaji, tanggal sebelum kenaikan tetap memakai tarif lama dan tanggal sesudahnya otomatis memakai tarif baru."*

#### Contoh Pertanyaan Dosen & Jawaban Singkat
1. **T: Kenapa saat pekerja keluar tidak dihapus (`DELETE`) saja datanya?**  
   **J:** Karena tabel `jadwal_shift`, `gaji`, `riwayat_upah`, dan `kasbon` memakai `FOREIGN KEY ... ON DELETE RESTRICT`. Jika dihapus, histori penggajian dan laporan periode lama akan hilang atau rusak. Jadi kami memakai `tanggal_keluar`.
2. **T: Bagaimana mencegah pekerja punya 2 tarif di tanggal berlaku yang sama?**  
   **J:** Di database ada `CONSTRAINT uk_pekerja_berlaku UNIQUE (id_pekerja, berlaku_mulai)`. Di `service/riwayat_upah.go`, error MySQL kode `1062` ditangkap dan diubah menjadi `ValidasiError` agar tampil rapi ke pengguna.
3. **T: Apa maksud `DECIMAL(15,2)` dan kenapa nominal divalidasi dengan regex `polaNominalUpah`?**  
   **J:** Supaya nominal rupiah disimpan presisi sebagai string/desimal di `riwayat_upah` tanpa error pembulatan `float64`, bernilai positif lebih dari nol, dan tidak melebihi batas kolom `15` digit total dengan maksimal `2` angka di belakang koma.
4. **T: Bagaimana alur `TarifBerlaku` menemukan tarif jika upah naik tanggal 18 November?**  
   **J:** Query memfilter `berlaku_mulai <= tanggal` lalu mengurutkan `berlaku_mulai DESC LIMIT 1`. Jadi tanggal 17 Nov mengambil tarif sebelumnya, sedangkan tanggal 18 Nov ke atas mengambil tarif baru.

---

### Anggota 3: Muhammad Falih Akbar (`2404130054`)

**Job desc terdaftar:**
> *Membuat modul shift, jadwal kerja, dan absensi (shift/jadwal/absensi repo, service, handler, UI): CRUD shift, penjadwalan tunggal dan rentang tanggal, catat absensi manual dan hadir normal massal, hitung telat/lembur otomatis, flag perlu diperiksa, dan kunci edit pascabayar.*

#### Peta File Tanggung Jawab
- `internal/model/absensi.go` — Struct `Shift`, `JadwalShift`, `Absensi`, dan `PekerjaJadwal`.
- `internal/repository/absensi.go` — Query CRUD `shift`, `jadwal_shift`, `absensi`, filter daftar jadwal & pemeriksaan, serta transaksi `AbsensiTx`.
- `internal/service/absensi.go` — Validasi shift & jadwal, `JadwalBuat` & `JadwalBuatRentang`, `AbsensiSimpan`, `AbsensiHadirNormal`, `AbsensiHadirNormalMassal`, `hitungAbsensi`, dan `periksaPekerja` / `periksaKunciAbsensi`.
- `internal/handler/absensi.go` — Handler HTTP untuk `/shift`, `/jadwal`, dan `/absensi/pemeriksaan`.
- `templates/absensi/{shift_list,shift_form,jadwal_list,jadwal_form,absensi_form,pemeriksaan}.html`.

#### Poin Kunci yang Wajib Dipahami
1. **Master Shift & Penjadwalan (`AB 03`):** Shift tidak boleh diubah atau dihapus jika sudah pernah dipakai oleh `jadwal_shift` (`JumlahJadwalShift > 0`). Penjadwalan mendukung mode **tunggal** (`JadwalBuat`) dan **rentang tanggal** (`JadwalBuatRentang`, dengan opsi lewati hari Minggu) dalam 1 transaksi. Setiap jadwal wajib berada dalam masa aktif pekerja (`tanggal_masuk` s.d. `tanggal_keluar`) dan maksimal 1 shift per pekerja per hari (`uk_jadwal_pekerja_tanggal`).
2. **Hitung Telat & Lembur Otomatis (`hitungAbsensi`):**
   - Jika status `tidak_hadir`, jam masuk & keluar wajib kosong dan telat/lembur = `0`.
   - Jika status `perlu_diperiksa`, salah satu atau kedua jam belum lengkap (ditandai agar dicek Admin di `/absensi/pemeriksaan`, tidak ikut lolos ke draf gaji sebelum lengkap).
   - Jika status `hadir`, `jam_masuk` dan `jam_keluar` wajib diisi pada tanggal kalender yang sama dan `jam_keluar >= jam_masuk`. `menit_terlambat = max(0, jam_masuk - jadwal.jam_mulai)` dan `menit_lembur = max(0, jam_keluar - jadwal.jam_selesai)`.
3. **Hadir Normal Cepat & Massal:** Tombol `Hadir Normal` satuan maupun `Tandai Semua Belum Dicatat: Hadir Normal` mengisi otomatis `jam_masuk = shift.jam_mulai`, `jam_keluar = shift.jam_selesai`, `status = 'hadir'`, telat `0`, lembur `0` sesuai `AB 03`.
4. **Kunci Edit Pascabayar / Periode Tertutup (`AB 07`):** Di `periksaPekerja`, sebelum menambah/ubah/hapus jadwal atau absensi, sistem mengecek tabel `periode_gaji` dan `gaji` pada tanggal terkait. Jika periode sudah `tertutup` atau gaji pekerja pada periode itu sudah `dibayar`, mutasi ditolak.

#### Skrip Penjelasan (Siap Ucap)
> *"Bagian saya mengurus master shift, penjadwalan kerja, dan pencatatan absensi pada tabel `shift`, `jadwal_shift`, dan `absensi`. Di master shift, shift yang sudah dipakai jadwal dikunci agar tidak bisa diubah atau dihapus sembarangan. Untuk penjadwalan di `/jadwal`, Admin bisa menjadwalkan satu hari atau rentang tanggal sekaligus lewat `JadwalBuatRentang` dengan opsi melewati hari Minggu, dan tetap dibatasi maksimal satu shift per pekerja per hari dalam masa aktifnya. Pada pencatatan absensi, selain input manual di `absensi_form`, tersedia tombol `Hadir Normal` satuan dan massal yang otomatis mengisi jam sesuai shift. Saat disimpan, `hitungAbsensi` langsung menghitung `menit_terlambat` dari selisih jam masuk terhadap awal shift, dan `menit_lembur` dari kelebihan jam keluar terhadap akhir shift. Jika data belum lengkap, status ditandai `perlu_diperiksa` dan terfilter di halaman pemeriksaan. Terakhir, `periksaPekerja` mengunci perubahan jadwal maupun absensi bila periode gaji sudah ditutup atau gaji pekerja tersebut sudah berstatus dibayar."*

#### Contoh Pertanyaan Dosen & Jawaban Singkat
1. **T: Bagaimana kalau jam keluar yang diinput lebih kecil dari jam masuk?**  
   **J:** Ditolak baik di layer Go (`validasiAbsensi` / `hitungAbsensi`) maupun di level MySQL (`CONSTRAINT chk_absensi_jam`) karena proyek menetapkan jam keluar tidak boleh mendahului jam masuk dan tidak ada shift lintas tengah malam.
2. **T: Apa bedanya status `perlu_diperiksa` dengan `tidak_hadir`?**  
   **J:** `tidak_hadir` adalah kondisi absensi final (pekerja tidak masuk sehingga upah harian Rp0 dan jam kosong), sedangkan `perlu_diperiksa` menandakan data belum lengkap (misal baru isi jam masuk tanpa jam keluar). Selama masih `perlu_diperiksa`, engine gaji akan menolak menghitung gaji pekerja tersebut.
3. **T: Kapan jadwal atau absensi dikunci dan tidak boleh diedit lagi?**  
   **J:** Saat tanggal jadwal tersebut masuk ke `periode_gaji` yang statusnya sudah `tertutup`, atau saat `gaji` pekerja pada periode itu sudah berstatus `dibayar` (`periksaPekerja` di `service/absensi.go`).
4. **T: Apa tujuan fitur `Hadir Normal` massal di `/absensi/pemeriksaan`?**  
   **J:** Mempercepat Admin mencatat absensi pekerja yang masuk normal tanpa harus mengisi jam satu per satu, sekaligus tetap menyimpan catatan absensi eksplisit (`hadir` dengan `jam_masuk` & `jam_keluar` terisi) sesuai aturan `AB 03`.

---

### Anggota 4: Daffa Azmi Ikhtiar Fadhil (`2404130059`)

**Job desc terdaftar:**
> *Membuat periode gaji mingguan/bulanan tanpa tumpang tindih, draf gaji dari riwayat upah dan absensi (gaji harian, prorata bulanan, mekanisme lembur dan potongan telat), pencatatan pembayaran dan pencegahan bayar ganda, penutupan periode oleh Pemilik yang mengunci absensi, serta halaman rincian gaji*

#### Peta File Tanggung Jawab
- `internal/model/periode_gaji.go` & `internal/model/penggajian.go` — Struct `PeriodeGaji`, `Gaji`, `DetailGaji`, `PekerjaGaji`.
- `internal/repository/periode_gaji.go` — Query periode (`Semua`, `CariByID`, `Tambah`, `Tutup`, `StatusGaji`, `PekerjaBelumDibayar`) dengan transaksi `SERIALIZABLE`.
- `internal/repository/penggajian.go` — Query gaji & `detail_gaji`, `KoreksiDisetujui`, `KasbonBersaldo`, `CatatPembayaran`, `TerapkanKoreksi`.
- `internal/service/periode_gaji.go` — Validasi mingguan/bulanan, anti-tumpang-tindih, `hitungHariAktif`, dan `Tutup`.
- `internal/service/perhitungan_gaji.go`, `internal/service/draf_gaji.go`, `internal/service/penggajian.go` — Kalkulasi presisi `big.Rat`, `HitungDraf`, `HitungSemuaDraf`, dan `Bayar`.
- `internal/handler/penggajian.go` & `templates/gaji/{periode_list,periode_form,periode_detail,gaji_detail}.html`.

#### Poin Kunci yang Wajib Dipahami
1. **Validasi Periode Tanpa Tumpang Tindih (`periode_gaji.go`):**
   - Periode `mingguan` harus tepat **Senin sampai Sabtu** dan tanggal bayar rencana = **Sabtu akhir periode**.
   - Periode `bulanan` harus dari **tanggal 1 sampai hari terakhir bulan** tersebut.
   - Cek tumpang tindih (`awalBaru <= akhirLama && akhirBaru >= awalLama`) dijalankan dalam transaksi `sql.LevelSerializable` agar aman dari kondisi balapan (*race condition*).
2. **Engine Hitung Gaji Presisi (`big.Rat`, tanpa `float64`):**
   - **Tarif per jam (`tarifPerJam`):** upah harian `÷ 8` untuk pekerja harian; gaji bulanan `÷ 173` untuk pekerja bulanan.
   - **Gaji pokok:**
     - `harian`: dibayar sejumlah hari hadir (`UpahBerlaku` sesuai tanggal kerja, mendukung kenaikan tarif di tengah minggu).
     - `bulanan`: jika penuh 1 bulan = utuh; jika masuk/keluar di tengah bulan = prorata `(hari_aktif_dalam_bulan / jumlah_hari_kalender_bulan) × nominal_upah_per_tanggal`, dihitung harian di `detail_gaji` supaya perubahan tarif di tengah bulan tetap akurat.
   - **Lembur progresif:** `1,5 × tarifPerJam` untuk `min(menitLembur, 60)` pertama dan `2 × tarifPerJam` untuk menit berikutnya (`(3*menitPertama + 4*menitBerikutnya) / 120`).
   - **Potongan telat:** `menitTerlambat > 15` dipotong tepat `1 jam × tarifPerJam`; jika `≤ 15` menit tidak dipotong (`0`).
   - **Pembulatan akhir:** `gaji_bersih` dibulatkan ke rupiah penuh dengan *half-up rounding* (`0,5` dibulatkan ke atas).
3. **Pembayaran Atomik & Anti Bayar Ganda (`Bayar` & `CatatPembayaran`):** Cek periode terbuka, cek `status_bayar == 'belum'`, validasi komponen, finalisasi `potongan_kasbon`, ubah status koreksi menjadi `diterapkan`, lalu update `status_bayar = 'dibayar' AND status_bayar = 'belum'` dengan cek `RowsAffected`.
4. **Penutupan Periode oleh Pemilik (`Tutup`):** Hanya peran `pemilik` yang bisa menutup periode `terbuka`. Wajib sudah ada data gaji, seluruh baris gaji berstatus `dibayar`, dan **tidak ada pekerja aktif yang belum dibayar gajinya** (`PekerjaBelumDibayar == 0`). Setelah ditutup, modul Absensi otomatis menolak pengeditan pada periode tersebut.

#### Skrip Penjelasan (Siap Ucap)
> *"Di bagian penggajian, saya bertanggung jawab mulai dari pembuatan periode, perhitungan draf gaji, pencatatan pembayaran, hingga penutupan periode. Pertama di `periode_gaji.go`, periode mingguan wajib Senin sampai Sabtu dan bulanan dari tanggal 1 sampai akhir bulan, dengan pengecekan anti-tumpang-tindih di transaksi `SERIALIZABLE`. Saat draf dihitung di `draf_gaji.go` dan `perhitungan_gaji.go`, seluruh angka memakai `math/big.Rat` bukan `float64` supaya tidak ada galat desimal. Untuk pekerja harian, tarif per jam adalah upah dibagi 8; sedangkan bulanan dibagi 173 dengan gaji pokok prorata per hari aktif dalam bulan kalender, sehingga perubahan tarif di tengah periode tetap terhitung akurat per tanggal pada `detail_gaji`. Lembur dihitung `1,5x` untuk jam pertama dan `2x` jam berikutnya, sedangkan keterlambatan lebih dari 15 menit dipotong 1 jam. Saat Admin menekan Bayar di `penggajian.go`, `status_bayar` dicek dan di-update secara atomik agar tidak bisa dibayar dua kali, sekaligus memfinalisasi potongan kasbon dan koreksi. Terakhir, penutupan periode hanya bisa dilakukan oleh Pemilik jika semua pekerja pada periode tersebut sudah dibayar, dan otomatis mengunci data absensi."*

#### Contoh Pertanyaan Dosen & Jawaban Singkat
1. **T: Kenapa perhitungan gaji memakai `big.Rat`, bukan `float64`?**  
   **J:** `float64` memiliki galat representasi biner (misalnya `0.1 + 0.2`) dan rawan selisih saat membagi pecahan seperti `/173` atau `/120`. `big.Rat` menjaga pecahan tetap eksak sampai pembulatan rupiah akhir (*half-up rounding*).
2. **T: Bagaimana sistem membedakan terlambat 15 menit dan 16 menit?**  
   **J:** Di `hitungKomponen` / `hitungGajiHarian`, syarat potongannya adalah `absensi.MenitTerlambat > 15`. Jadi `15` menit tidak kena potongan, sedangkan `16` menit ke atas langsung dipotong `1 × tarifPerJam`.
3. **T: Bagaimana mencegah gaji dibayar dua kali jika tombol Bayar diklik dua kali bersamaan?**  
   **J:** Di dalam transaksi database, `Bayar` memvalidasi `status_bayar` harus `'belum'`, lalu `CatatPembayaran` menjalankan `UPDATE gaji SET status_bayar = 'dibayar' ... WHERE id_gaji = ? AND status_bayar = 'belum'` dan memeriksa `RowsAffected()`. Request kedua akan mendapat 0 baris terdampak dan gagal.
4. **T: Apa syarat periode boleh ditutup oleh Pemilik?**  
   **J:** Pemilik hanya bisa menutup periode yang masih `terbuka`, memiliki minimal satu gaji `dibayar`, tidak ada draf yang masih `belum` dibayar, dan `PekerjaBelumDibayar == 0` (semua pekerja aktif di periode itu sudah diproses & dibayar).

---

### Anggota 5: Adel Bin Faris Abdat (`2404130169`)

**Job desc terdaftar:**
> *Membuat modul kasbon, koreksi gaji, dan laporan (kasbon/koreksi/laporan, repo, service, handler, dan ui) : mencatat kasbon dan sisa saldo, potongan FIFO maks 30% gaji, pengajuan koreksi admin dan persetujuan pemilik antar periode (termasuk pekerja keluar) slip ceta dan rekap gaji*

#### Peta File Tanggung Jawab
- `internal/model/kasbon.go` — Struct `Kasbon`, `PotonganKasbon`, `KoreksiGaji`, `SlipGaji`, `RekapBaris`, `RingkasanRekap`.
- `internal/repository/kasbon.go` — Query kasbon + hitung sisa saldo, `KasbonKandidatFIFO`, `PotongOtomatis`, CRUD & persetujuan `koreksi_gaji`, serta query `SlipGaji` & `RekapLaporan`.
- `internal/service/kasbon.go` — Validasi kasbon & koreksi, algoritma `hitungRencanaPotong` (FIFO maks 30%), `KoreksiAjukan`, `KoreksiSetujui`, `SlipGaji`, `RekapLaporan`.
- `internal/handler/kasbon.go` — Handler HTTP `/kasbon`, `/koreksi`, `/gaji/{id}/slip`, `/laporan/rekap`.
- `templates/kasbon/{kasbon_list,kasbon_form,kasbon_detail,koreksi_list,koreksi_form,slip,rekap}.html`.

#### Poin Kunci yang Wajib Dipahami
1. **Pelacakan Saldo Kasbon (`AB 08`):** Saldo kasbon dihitung dari `jumlah - SUM(potongan_kasbon)` **hanya untuk gaji yang `status_bayar = 'dibayar'`**. Jadi selama gaji masih draf (`belum`), saldo kasbon pekerja tidak berkurang dan potongan draf masih bisa dihitung ulang. Kasbon yang sudah pernah dipotong tidak boleh dihapus (`JumlahPotonganKasbon > 0`).
2. **Potongan FIFO Maksimal 30% Gaji Bruto:**
   - Diambil berurutan dari kasbon terlama (`ORDER BY tanggal ASC, id_kasbon ASC`), hanya kasbon yang `tanggal <= periode.tanggal_akhir`.
   - Batas potong = `floor(30% × gaji_bruto)` (dibulatkan ke bawah ke rupiah penuh).
   - Potongan juga dibatasi oleh dana tersedia (`gaji_bruto - potongan_telat + koreksi`); jika hasil sebelum kasbon negatif, potongan kasbon = `0` dan pembayaran gaji ditahan sampai diselesaikan.
3. **Koreksi Antarperiode (`AB 11`) — termasuk Pekerja Keluar:**
   - **Admin** mengajukan koreksi atas `id_gaji_asal` yang sudah `dibayar` (`nilai_selisih` tidak nol + `alasan`), status awal `'diajukan'`.
   - **Pemilik** yang berhak menyetujui (`/koreksi/{id}/setujui`), mengubah status menjadi `'disetujui'` (`disetujui_oleh`, `disetujui_pada`).
   - Satu pekerja maksimal punya 1 koreksi tertunda untuk mencegah salah penumpukan.
   - Saat gaji periode berikutnya untuk pekerja tersebut dihitung/dibayar (termasuk jika pekerja sudah nonaktif/keluar), koreksi `'disetujui'` otomatis dijumlahkan ke `total_koreksi`, lalu saat dibayar `id_gaji_tujuan` diisi dan status menjadi `'diterapkan'` (dipakai tepat satu kali).
4. **Slip Gaji Siap Cetak & Rekap Laporan:**
   - `/gaji/{id}/slip` menampilkan detail harian (tanggal, shift, jam masuk/keluar, upah berlaku, telat, lembur), daftar potongan kasbon, koreksi yang diterapkan, serta ringkasan Gaji Pokok + Lembur = Bruto → dikurangi telat & kasbon + koreksi = **Gaji Bersih**, lengkap dengan `@media print`.
   - `/laporan/rekap` memfilter berdasarkan `periode` dan `jenis_pekerja` (`harian`/`bulanan`) serta menghitung total seluruh komponen biaya gaji perusahaan.

#### Skrip Penjelasan (Siap Ucap)
> *"Bagian saya mencakup modul kasbon, koreksi gaji antarperiode, slip gaji, dan laporan rekap di `kasbon.go`. Pada pencatatan kasbon, tanggal pengajuan wajib berada dalam masa aktif pekerja, dan sisa saldo kasbon dihitung hanya dari potongan pada gaji yang sudah berstatus dibayar, bukan draf. Pemotongan otomatis memakai prinsip FIFO dari kasbon terlama dengan batas maksimal 30% dari gaji bruto (dibulatkan ke bawah ke rupiah), dan sisa saldo otomatis terbawa ke periode berikutnya. Jika ada kesalahan setelah gaji dibayar atau periode ditutup, Admin mengajukan koreksi atas gaji asal, lalu Pemilik menyetujuinya. Koreksi yang sudah disetujui otomatis masuk satu kali ke perhitungan gaji pekerja yang sama di periode berikutnya, termasuk untuk pekerja yang sudah berhenti bekerja meski tidak punya hari aktif baru. Terakhir, untuk pelaporan Pemilik, saya membuat slip gaji individual yang siap cetak beserta rincian harian, potongan kasbon, dan koreksi, serta halaman rekap biaya gaji dengan filter periode dan jenis pekerja."*

#### Contoh Pertanyaan Dosen & Jawaban Singkat
1. **T: Apa yang dimaksud potongan kasbon FIFO dan maksimal 30%?**  
   **J:** FIFO (*First-In First-Out*) berarti kasbon yang paling lama diambil akan dipotong lebih dulu (`ORDER BY k.tanggal ASC, k.id_kasbon ASC`). Total potongan dalam satu periode tidak boleh melebihi `30% × gaji_bruto` (dibulatkan ke bawah ke rupiah penuh) dan tidak boleh membuat gaji bersih negatif.
2. **T: Kalau gaji masih draf (`belum dibayar`), apakah saldo kasbon sudah berkurang?**  
   **J:** Belum. Di `kasbonSelect` dan `KasbonBersaldo`, query `SUM(potongan_kasbon.jumlah)` selalu memfilter `WHERE g.status_bayar = 'dibayar'`. Saldo baru benar-benar berkurang setelah Admin menekan Bayar.
3. **T: Bagaimana kalau ada pekerja yang sudah berhenti (`tanggal_keluar` sudah lewat), tapi masih punya koreksi gaji disetujui?**  
   **J:** Di `HitungDraf` dan `Bayar` (`draf_gaji.go` & `penggajian.go`), sistem tetap mengizinkan pembuatan/pembayaran gaji meski `hariAktif == 0` apabila pekerja tersebut memiliki koreksi `disetujui`. Gaji pokok & lemburnya Rp0, dan nilai koreksinya diterapkan di periode berikutnya.
4. **T: Siapa yang boleh mengajukan dan siapa yang boleh menyetujui koreksi gaji?**  
   **J:** Pengajuan (`POST /koreksi`) hanya untuk `Admin` atas gaji yang sudah `dibayar`, sedangkan persetujuan (`POST /koreksi/{id}/setujui`) khusus untuk `Pemilik`. Setelah masuk ke gaji periode tujuan dan dibayar, statusnya menjadi `diterapkan` dan `id_gaji_tujuan` tercatat permanen agar tidak terpakai dua kali.

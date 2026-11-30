# RoadSense Backend

REST API (FastAPI), inference video (YOLO + BoT-SORT), dan database (PostgreSQL).

Langkah setup dari nol untuk laptop baru ada di [README utama](../README.md#setup-dari-nol-laptop-baru). Dokumen ini berisi detailnya.

## Menjalankan (ringkas)

```bash
docker compose up -d                 # database
python -m venv venv
venv\Scripts\activate                # macOS/Linux: source venv/bin/activate
pip install -r requirements.txt
copy .env.example .env               # macOS/Linux: cp .env.example .env
python -m app.seed admin@test.com rahasia123 "Admin"
uvicorn app.main:app --reload
```

Swagger: http://localhost:8000/docs. Cek hidup: http://localhost:8000/health.

## Docker (PostgreSQL)

`docker-compose.yml` menjalankan satu container Postgres 16.

| Pengaturan | Nilai         |
| ---------- | ------------- |
| Host       | `localhost`   |
| Port       | `5433` (bukan 5432, supaya tidak bentrok dengan Postgres lokal) |
| Database   | `roadsense`   |
| User       | `roadsense`   |
| Password   | `roadsense`   |

| Perintah                          | Fungsi                                           |
| --------------------------------- | ------------------------------------------------ |
| `docker compose up -d`            | Nyalakan database (jalankan di folder ini)       |
| `docker compose ps`               | Cek status container                             |
| `docker compose logs db`          | Lihat log database                               |
| `docker compose stop`             | Matikan, **data tetap ada**                      |
| `docker compose down`             | Hapus container, **data tetap ada** (di volume)  |
| `docker compose down -v`          | Hapus container **dan semua data**               |

Masuk ke database lewat terminal:

```bash
docker compose exec db psql -U roadsense -d roadsense
```

Di dalam `psql`: `\dt` (daftar tabel), `select * from reports;`, `\q` (keluar). Bisa juga lewat pgAdmin / DBeaver dengan setelan di tabel atas.

Tabel: `users`, `videos`, `jobs`, `damage_events`, `reports`, `report_status_logs`. Semuanya dibuat otomatis saat backend start.

## Konfigurasi (`.env`)

Salin dari `.env.example`. Variabel penting:

| Variabel              | Keterangan                                                                 |
| --------------------- | -------------------------------------------------------------------------- |
| `DATABASE_URL`        | Postgres (default di contoh) atau SQLite (`sqlite:///./roadsense.db`)     |
| `STORAGE_DIR`         | Folder video, evidence, foto after-repair (dibuat otomatis, tidak ikut git) |
| `CORS_ORIGINS`        | Origin frontend yang diizinkan, pisah koma                                 |
| `MODEL_PATH`          | File model `.pt` (default `./weights/rdd_id_stage2.pt`, dilatih di 640 px) |
| `MODEL_CONF`          | Ambang confidence deteksi (default 0.25)                                   |
| `USE_DUMMY_INFERENCE` | `true` = deteksi palsu (cadangan demo), `false` = model asli               |
| `SECRET_KEY`          | Kunci penanda token login. **Wajib diganti** di setiap mesin               |

Setelah mengubah `.env`, **restart uvicorn** (auto-reload hanya memantau file `.py`).

## Akun & Akses

Ada dua role. Pendaftaran publik (`POST /auth/register`) selalu membuat `user`. Akun admin dibuat lewat seed atau oleh admin lain.

```bash
python -m app.seed EMAIL PASSWORD "Nama"
```

Kalau email sudah ada, role-nya dijadikan admin dan passwordnya diganti.

| Aksi                               | user (warga)                 | admin          |
| ---------------------------------- | ---------------------------- | -------------- |
| Upload video, lihat hasil deteksi  | milik sendiri                | semua          |
| Isi lokasi event (`PATCH /events`) | milik sendiri                | semua + koreksi tipe |
| Buat report                        | ya (event dari videonya)     | tidak          |
| Ubah status report, upload foto after-repair | tidak              | ya             |
| Kelola user, lihat semua report    | tidak                        | ya             |
| Statistik (`/stats`)               | data sendiri                 | seluruh sistem |

Login memakai form-encoded: `POST /api/v1/auth/login` dengan `username` (email) dan `password`. Hasilnya token yang dikirim sebagai `Authorization: Bearer <token>`.

## Alur Status Report

`New → Verified → In Progress → Completed`, atau `New → Rejected`. Foto after-repair hanya bisa diunggah saat `In Progress`/`Completed` dan wajib ada sebelum `Completed`. Report hanya bisa dibuat kalau event sudah punya lokasi (latitude/longitude).

## Mode Inference

- `USE_DUMMY_INFERENCE=false`: video diproses model di `MODEL_PATH` (YOLO + BoT-SORT). Kelas model: Longitudinal Crack (`D00`), Transverse Crack (`D10`), Alligator Crack (`D20`), Pothole (`D40`); nama kelas boleh berupa nama lengkap atau kodenya langsung. Model default `rdd_id_stage2.pt` (mAP50 0,61 di data validasinya, `MODEL_IMGSZ=640`). Model lama `budget80_map50_epoch79.pt` masih ada di `weights/` sebagai pembanding.
- `USE_DUMMY_INFERENCE=true`: hasil deteksi palsu, berguna sebagai cadangan demo.

Model sementara ini cukup lemah dan sering tidak mendeteksi apa pun pada footage sehari-hari. Untuk melihat apa yang sebenarnya dilihat model:

```bash
python diagnose_video.py path\ke\video.mp4          # setelan sama persis dengan backend
python diagnose_video.py path\ke\video.mp4 0.10     # coba confidence lebih rendah
```

## Live Scan dari HP

HP ditaruh di balik kaca depan mobil dan mengirim **frame kamera** (JPEG ±25 KB, default 2 per detik) ke server. Model jalan di server, bukan di HP, supaya HP tidak panas dan baterai awet.

| Endpoint | Fungsi |
| --- | --- |
| `POST /api/v1/live/sessions` | Mulai sesi → `{ video_id, job_id }` |
| `POST /api/v1/live/sessions/{video_id}/frames` | Multipart: `file` (JPEG), `t` (detik sejak mulai), `seq`, `lat`, `lng`, opsional `sim_labels` → deteksi frame itu |
| `POST /api/v1/live/sessions/{video_id}/end` | Akhiri sesi (job jadi `done`) |

- Satu sesi live disimpan sebagai **satu baris `videos`** (`path` = `live/<uuid>`, tanpa file video) + satu `jobs` berstatus `processing` selama sesi jalan. Jadi event, report, statistik, dan halaman admin yang lama tetap jalan **tanpa migrasi tabel**. `VideoOut.is_live` = `true` untuk sesi ini.
- Event langsung terisi `latitude`/`longitude` dari GPS HP, jadi bisa langsung dijadikan report.
- **Deduplikasi:** kerusakan yang sama terlihat di beberapa frame. Deteksi sejenis digabung ke event lama kalau terakhir terlihat ≤ `LIVE_MERGE_SEC` detik lalu atau berjarak ≤ `LIVE_MERGE_METERS`. Evidence yang disimpan = frame dengan confidence tertinggi.
- Model live memakai **instance YOLO terpisah** dari pemrosesan video upload, jadi video panjang yang sedang diproses tidak membuat live scan menunggu.
- **Filter kotak diam:** lubang asli bergerak turun & membesar di frame saat mobil mendekat. Kotak yang tetap di posisi yang sama ≥ 1,5 detik (kotoran, stiker, atau pantulan di kaca depan) dibuang, dan titik itu diabaikan selama sesi (sampai 60 detik tidak terlihat). Di video uji dashcam Jakarta, ini menurunkan total peringatan dari 38 menjadi 3 dalam 3 menit (1 saat kotoran kaca pertama muncul, 2 di aspal rusak/tambalan), sementara lubang asli di video uji lain tetap diperingatkan. Efek samping: lubang yang terlihat saat mobil berhenti total tidak diperingatkan.
- Inference per frame ±28 ms di CPU (frame 640 px). `USE_DUMMY_INFERENCE=true` juga berlaku untuk live scan: kerusakan palsu muncul 2-4 frame berturut-turut, jadi deduplikasi ikut teruji. Kalau HP mengirim `sim_labels` (mode simulasi dengan video demo berlabel), dummy memakai label itu, bukan kotak acak, supaya peringatan muncul tepat saat lubang di video terlihat. Model asli mengabaikan `sim_labels`.

Setelan di `.env`: `LIVE_CONF` (default 0.35), `LIVE_MERGE_METERS` (15), `LIVE_MERGE_SEC` (4), `MAX_FRAME_KB` (1500).

## Troubleshooting

| Gejala | Penyebab & solusi |
| ------ | ----------------- |
| `connection refused` ke `localhost:5433` saat backend start | Container database belum jalan. Buka Docker Desktop, lalu `docker compose up -d`, tunggu beberapa detik, jalankan ulang backend. |
| `Not authenticated` / 401 di frontend | Belum login atau token kedaluwarsa. Login ulang. |
| "Email atau password salah" untuk akun admin | Akunnya belum dibuat di database ini. Jalankan `python -m app.seed ...`. |
| Hasil deteksi 0 | Model tidak mengenali footage itu. Cek dengan `diagnose_video.py`, coba video lain, atau set `USE_DUMMY_INFERENCE=true`. |
| "Lokasi event belum diisi" saat submit report | Isi latitude/longitude di form komplain (atau tombol "Use my location"). |
| `Model tidak ditemukan` | File `.pt` tidak ada di `MODEL_PATH`. Pastikan `weights/` ikut ter-clone. |
| `ModuleNotFoundError` | Virtual environment belum aktif atau `pip install -r requirements.txt` belum dijalankan. |
| Frontend kena CORS error | Frontend harus di port 5173, atau tambahkan origin-nya ke `CORS_ORIGINS`. |

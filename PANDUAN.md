# Panduan Cepat RoadSense

Untuk yang baru mau mencoba di laptop Windows. Tidak perlu mengetik perintah.

## 1. Pasang dulu (sekali saja)

| Aplikasi | Link | Catatan |
| --- | --- | --- |
| Git | https://git-scm.com/downloads | untuk mengambil kode |
| Python 3.12 | https://www.python.org/downloads/ | saat instalasi **centang "Add python.exe to PATH"** |
| Node.js (LTS) | https://nodejs.org/ | pilih versi LTS |
| Docker Desktop | https://www.docker.com/products/docker-desktop/ | **opsional**, tanpa Docker juga bisa |

## 2. Ambil kode & setup

1. Clone repo: `git clone https://github.com/gracielajoel/roadsense.git` (atau Download ZIP dari GitHub lalu extract).
2. Buka foldernya, **klik dua kali `setup.bat`**.
3. Tunggu sampai muncul `Setup selesai`. Pertama kali bisa 5–15 menit karena library AI-nya besar.

Kalau setup berhenti dengan tanda `[X]`, baca pesannya (biasanya Python/Node belum terpasang atau internet putus), perbaiki, lalu klik `setup.bat` lagi. Langkah yang sudah selesai tidak diulang dari nol.

> Docker: kalau Docker Desktop sedang jalan saat setup, database memakai PostgreSQL. Kalau tidak, memakai file SQLite (`roadsense-backend/roadsense-local.db`). Dua-duanya bisa dipakai untuk demo.

## 3. Menjalankan

**Klik dua kali `start.bat`.** Akan muncul dua jendela hitam (backend & frontend), lalu browser terbuka sendiri ke http://localhost:5173.

- Jangan tutup dua jendela hitam itu selama memakai aplikasi.
- Untuk berhenti: tutup kedua jendela tersebut.
- Besok-besok cukup klik `start.bat` lagi (setup tidak perlu diulang).

## 4. Login

Pakai akun demo yang dibuat setup:

- **Email:** `demo@roadsense.local`
- **Password:** `rahasia123`

Atau klik **Register** untuk membuat akun sendiri (password minimal 6 karakter).

## 5. Mencoba di aplikasi

Setelah login langsung masuk ke **Live scan** (Live HUD).

### Simulasi tanpa menyetir (paling gampang)

1. Di **Video source**, pilih **Dashcam simulation**. Video dashcam bawaan akan dipakai sebagai "kamera".
   - Mau pakai rekaman sendiri? Klik **Choose video** dan pilih file video POV dari kaca depan mobil.
2. **Frames sent to the cloud**: biarkan **2 / sec** (paling cepat memberi peringatan).
3. Klik **Start simulation**.
4. Perhatikan layarnya:
   - **Kotak kuning** = retak. Hanya ditandai, tanpa suara.
   - **Kotak merah + bunyi bip + suara "Awas, lubang di depan" + layar berkedip merah** = lubang. Di video bawaan lubangnya muncul sekitar detik ke-15, dekat mobil pickup. **Nyalakan suara laptop.**
5. Saat video habis, muncul **Drive finished**: jumlah kerusakan, jumlah lubang, dan berapa kali peringatan diberikan.

Tombol di HUD:

| Tombol | Fungsi |
| --- | --- |
| **STOP & REVIEW** | akhiri perjalanan dan lihat ringkasan |
| **PAUSE / RESUME** | jeda pengiriman frame |
| **SOUND / MUTED** | nyalakan/matikan suara peringatan |
| **DIM** | gelapkan layar (scan tetap jalan), ketuk layar untuk menyalakan lagi |

### History

Klik **History** di atas (atau di tab bawah kalau di HP):

- Daftar semua perjalanan, total lubang dan kerusakan lain.
- Klik satu perjalanan untuk melihat setiap kerusakan: foto frame yang dilihat AI, waktu, dan tingkat keyakinan.
- **Map** membuka lokasi kerusakan di OpenStreetMap (saat simulasi lokasinya pura-pura, mulai dari Surabaya).
- Perjalanan bisa dihapus.

### Kamera HP sungguhan

Pilihan **Phone camera** butuh HTTPS, jadi tidak bisa langsung dari `http://localhost`. Caranya ada di [README frontend, bagian "Mencoba di HP"](roadsense-frontend/README.md#mencoba-di-hp). Untuk demo biasa, pakai **Dashcam simulation** saja.

## Kalau ada masalah

| Masalah | Solusi |
| --- | --- |
| `Python tidak ditemukan` | pasang Python 3.12 dan centang "Add python.exe to PATH", lalu buka ulang `setup.bat` |
| `Docker Desktop tidak jalan` | buka Docker Desktop, tunggu "Engine running", klik `start.bat` lagi |
| Jendela frontend: `Port 5173 is already in use` | RoadSense lain masih jalan; tutup jendela lamanya dulu |
| Halaman: `Could not reach the server` | jendela backend tertutup atau error; tutup semua lalu klik `start.bat` lagi |
| Tidak ada suara saat lubang | cek tombol **SOUND** di HUD dan volume laptop |
| Lupa password akun sendiri | belum ada fitur reset; Register akun baru atau pakai akun demo (`rahasia123`) |

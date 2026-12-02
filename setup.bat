@echo off
rem ================================================================
rem  RoadSense - setup sekali jalan (Windows). Klik dua kali file ini.
rem  Yang harus sudah terpasang: Python 3.10+ (disarankan 3.12) dan Node.js 20.19+.
rem  Docker Desktop opsional: kalau sedang jalan dipakai PostgreSQL, kalau tidak pakai SQLite.
rem ================================================================
setlocal EnableExtensions
cd /d "%~dp0"
title RoadSense setup

echo.
echo  ===== RoadSense setup =====
echo.

rem ---------- 1. Cek Python ----------
set "PY="
py -3.12 --version >nul 2>&1 && set "PY=py -3.12"
if not defined PY py -3 --version >nul 2>&1 && set "PY=py -3"
if not defined PY python --version >nul 2>&1 && set "PY=python"
if not defined PY (
  echo [X] Python tidak ditemukan.
  echo     Pasang Python 3.12 dari https://www.python.org/downloads/
  echo     dan centang "Add python.exe to PATH" saat instalasi.
  goto :fail
)
%PY% -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)"
if errorlevel 1 (
  echo [X] Versi Python terlalu lama, butuh 3.10 atau lebih baru. Disarankan 3.12.
  goto :fail
)
for /f "delims=" %%v in ('%PY% --version') do echo [OK] %%v

rem ---------- 2. Cek Node.js ----------
node -v >nul 2>&1
if errorlevel 1 (
  echo [X] Node.js tidak ditemukan. Pasang versi LTS dari https://nodejs.org/
  goto :fail
)
node -e "const [a,b]=process.versions.node.split('.').map(Number); process.exit(a>22||(a===22&&b>=12)||(a===20&&b>=19)?0:1)"
if errorlevel 1 (
  echo [X] Versi Node.js terlalu lama, butuh 20.19+ atau 22.12+. Pasang LTS terbaru dari https://nodejs.org/
  goto :fail
)
for /f "delims=" %%v in ('node -v') do echo [OK] Node.js %%v

rem ---------- 3. Backend: venv + library ----------
echo.
echo [..] Memasang library backend. Pertama kali bisa 5-15 menit (torch cukup besar)...
cd /d "%~dp0roadsense-backend"
if not exist "venv\Scripts\python.exe" (
  %PY% -m venv venv
  if errorlevel 1 goto :fail
)
venv\Scripts\python -m pip install --disable-pip-version-check -r requirements.txt
if errorlevel 1 (
  echo [X] pip install gagal. Cek koneksi internet lalu jalankan setup.bat lagi.
  goto :fail
)
echo [OK] Library backend terpasang

rem ---------- 4. Backend: database + .env ----------
set "DB=sqlite"
docker info >nul 2>&1 && set "DB=postgres"

if exist ".env" (
  echo [OK] roadsense-backend\.env sudah ada, tidak diubah
  findstr /b /c:"DATABASE_URL=postgresql" .env >nul && (set "DB=postgres") || (set "DB=sqlite")
  goto :db
)
venv\Scripts\python -c "import secrets, sys; s = open('.env.example', encoding='utf-8').read(); s = s.replace('SECRET_KEY=ganti-dengan-string-acak-panjang', 'SECRET_KEY=' + secrets.token_hex(32)); pg = 'DATABASE_URL=postgresql+psycopg2://roadsense:roadsense@localhost:5433/roadsense'; s = s if sys.argv[1] == 'postgres' else s.replace(pg, '# ' + pg).replace('# DATABASE_URL=sqlite:///./roadsense.db', 'DATABASE_URL=sqlite:///./roadsense-local.db'); open('.env', 'w', encoding='utf-8').write(s)" %DB%
if errorlevel 1 goto :fail
echo [OK] roadsense-backend\.env dibuat (database: %DB%)

:db
if /i "%DB%"=="postgres" (
  docker info >nul 2>&1
  if errorlevel 1 (
    echo [X] .env memakai PostgreSQL tapi Docker Desktop tidak jalan.
    echo     Buka Docker Desktop, tunggu "Engine running", lalu jalankan setup.bat lagi.
    goto :fail
  )
  echo [..] Menyalakan database PostgreSQL di Docker...
  docker compose up -d
  if errorlevel 1 goto :fail
  call :wait_pg
  if errorlevel 1 goto :fail
) else (
  echo [i] Docker tidak dipakai: database disimpan di file roadsense-backend\roadsense-local.db
)

rem Akun demo supaya bisa langsung login (password bisa diubah dengan app.seed)
venv\Scripts\python -c "from app.db import Base, SessionLocal, engine; from app import models; from app.security import hash_password; Base.metadata.create_all(bind=engine); db = SessionLocal(); e = 'demo@roadsense.local'; u = db.query(models.User).filter(models.User.email == e).first(); u or db.add(models.User(name='Demo Driver', email=e, password_hash=hash_password('rahasia123'), role='user')); db.commit(); print('[OK] Akun demo siap: ' + e + ' / rahasia123')"
if errorlevel 1 (
  echo [X] Gagal membuat tabel / akun demo. Lihat pesan error di atas.
  goto :fail
)

rem ---------- 5. Frontend ----------
echo.
echo [..] Memasang library frontend (npm install)...
cd /d "%~dp0roadsense-frontend"
if not exist ".env" copy /y .env.example .env >nul
call npm install --no-audit --no-fund --loglevel=error
if errorlevel 1 (
  echo [X] npm install gagal. Cek koneksi internet lalu jalankan setup.bat lagi.
  goto :fail
)
echo [OK] Library frontend terpasang

rem ---------- Selesai ----------
cd /d "%~dp0"
echo.
echo  ===== Setup selesai =====
echo  Mulai aplikasi kapan saja dengan klik dua kali start.bat
echo  Login: demo@roadsense.local / rahasia123   (atau klik Register untuk akun sendiri)
echo  Cara pakai aplikasi: buka PANDUAN.md
echo.
choice /c YN /m "Jalankan RoadSense sekarang"
if errorlevel 2 goto :end
call "%~dp0start.bat"
goto :end

rem ---------- Tunggu PostgreSQL siap menerima koneksi ----------
:wait_pg
for /l %%i in (1,1,30) do (
  docker compose exec -T db pg_isready -U roadsense >nul 2>&1 && (echo [OK] PostgreSQL siap& exit /b 0)
  ping -n 2 127.0.0.1 >nul
)
echo [X] PostgreSQL tidak siap setelah 30 detik. Cek Docker Desktop.
exit /b 1

:fail
echo.
echo  Setup berhenti karena ada masalah di atas. Perbaiki lalu jalankan setup.bat lagi.
echo  (Langkah yang sudah selesai tidak diulang dari nol.)
echo.
pause
exit /b 1

:end
endlocal

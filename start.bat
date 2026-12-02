@echo off
rem ================================================================
rem  RoadSense - jalankan aplikasi (Windows). Klik dua kali file ini.
rem  Membuka 2 jendela (backend & frontend) lalu browser ke http://localhost:5173
rem  Untuk berhenti: tutup kedua jendela itu.
rem ================================================================
setlocal EnableExtensions
cd /d "%~dp0"
title RoadSense

if not exist "roadsense-backend\venv\Scripts\python.exe" goto :need_setup
if not exist "roadsense-backend\.env" goto :need_setup
if not exist "roadsense-frontend\node_modules" goto :need_setup

rem ---------- Database PostgreSQL (hanya kalau .env memakainya) ----------
findstr /b /c:"DATABASE_URL=postgresql" "roadsense-backend\.env" >nul
if errorlevel 1 goto :servers
docker info >nul 2>&1
if errorlevel 1 (
  echo [X] Database memakai PostgreSQL di Docker, tapi Docker Desktop tidak jalan.
  echo     Buka Docker Desktop, tunggu "Engine running", lalu klik start.bat lagi.
  pause
  exit /b 1
)
echo [..] Menyalakan database...
pushd "roadsense-backend"
docker compose up -d
popd
for /l %%i in (1,1,30) do (
  docker compose -f "roadsense-backend\docker-compose.yml" exec -T db pg_isready -U roadsense >nul 2>&1 && goto :servers
  ping -n 2 127.0.0.1 >nul
)
echo [X] PostgreSQL tidak siap setelah 30 detik. Cek Docker Desktop.
pause
exit /b 1

rem ---------- Backend & frontend ----------
:servers
echo [..] Menyalakan backend (port 8000) dan frontend (port 5173)...
start "RoadSense backend - jangan ditutup" /d "%~dp0roadsense-backend" cmd /k venv\Scripts\python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
start "RoadSense frontend - jangan ditutup" /d "%~dp0roadsense-frontend" cmd /k npm run dev

echo [..] Menunggu server siap (model dimuat, bisa 10-30 detik)...
for /l %%i in (1,1,90) do (
  curl -s -o nul http://127.0.0.1:8000/health && curl -s -o nul http://localhost:5173 && goto :open
  ping -n 2 127.0.0.1 >nul
)
echo [!] Server belum menjawab setelah 90 detik. Lihat pesan error di jendela backend / frontend.
pause
exit /b 1

:open
start "" http://localhost:5173
echo.
echo  RoadSense jalan di http://localhost:5173
echo  Login: demo@roadsense.local / rahasia123  (atau Register akun sendiri)
echo  Berhenti: tutup jendela "RoadSense backend" dan "RoadSense frontend".
echo.
ping -n 6 127.0.0.1 >nul
exit /b 0

:need_setup
echo [X] RoadSense belum di-setup. Klik dua kali setup.bat dulu.
pause
exit /b 1

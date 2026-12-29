@echo off
setlocal
cd /d "%~dp0"

echo Checking prerequisites...
where node >nul 2>&1
if errorlevel 1 goto node_missing
node -e "process.exit(Number(process.versions.node.split('.')[0]) >= 18 ? 0 : 1)"
if errorlevel 1 goto node_old
where npm >nul 2>&1
if errorlevel 1 goto npm_missing

if not exist ".env" (
    if not exist ".env.example" goto env_example_missing
    copy /Y ".env.example" ".env" >nul
    if errorlevel 1 goto env_copy_failed
    echo Created .env from .env.example. Review it before using custom services.
)

where docker >nul 2>&1
if errorlevel 1 goto docker_missing
docker info >nul 2>&1
if errorlevel 1 goto docker_not_running

echo Checking LocModel at http://127.0.0.1:8686...
curl.exe --fail --silent --show-error --max-time 5 "http://127.0.0.1:8686/v1/models" >nul
if errorlevel 1 goto locmodel_not_ready

echo Starting ChromaDB...
docker ps -a --format "{{.Names}}" | findstr /x /c:"chromadb" >nul
if errorlevel 1 (
    docker run -d --name chromadb -p 8000:8000 -v chroma_data:/data chromadb/chroma
    if errorlevel 1 goto chroma_start_failed
) else (
    docker start chromadb >nul
    if errorlevel 1 goto chroma_start_failed
)

set "WAIT_COUNT=0"
:wait_chroma
curl.exe --fail --silent --show-error --max-time 3 "http://localhost:8000/api/v2/heartbeat" >nul 2>&1
if not errorlevel 1 goto chroma_ready
set /a WAIT_COUNT+=1
if %WAIT_COUNT% GEQ 30 goto chroma_not_ready
timeout /t 2 /nobreak >nul
goto wait_chroma

:chroma_ready
set "CHROMA_TENANT="
for /f "tokens=1,* delims==" %%A in ('findstr /b /c:"CHROMA_TENANT_UUID=" ".env"') do set "CHROMA_TENANT=%%B"
if not defined CHROMA_TENANT goto chroma_tenant_missing
curl.exe --fail --silent --show-error --max-time 5 "http://localhost:8000/api/v2/tenants/%CHROMA_TENANT%" >nul
if errorlevel 1 goto chroma_tenant_missing

echo Installing npm dependencies...
npm install
if errorlevel 1 goto npm_install_failed

echo Starting LongTermMemAI at http://localhost:3300
echo Keep this window open. Press Ctrl+C to stop the server.
node server.js
exit /b %errorlevel%

:node_missing
echo ERROR: Install Node.js 18 or newer, then reopen this window.
exit /b 1
:node_old
echo ERROR: Node.js 18 or newer is required.
exit /b 1
:npm_missing
echo ERROR: npm was not found. Reinstall Node.js with npm included.
exit /b 1
:env_example_missing
echo ERROR: .env.example is missing.
exit /b 1
:env_copy_failed
echo ERROR: Could not create .env.
exit /b 1
:docker_missing
echo ERROR: Install Docker Desktop and make sure docker.exe is on PATH.
exit /b 1
:docker_not_running
echo ERROR: Start Docker Desktop and wait for its engine to become ready.
exit /b 1
:locmodel_not_ready
echo ERROR: LocModel did not respond at http://127.0.0.1:8686/v1/models.
echo Start llama-server and check OPENROUTER_BASE_URL in .env.
exit /b 1
:chroma_start_failed
echo ERROR: Could not start ChromaDB. Check Docker Desktop and port 8000.
exit /b 1
:chroma_not_ready
echo ERROR: ChromaDB did not respond at http://localhost:8000/api/v2/heartbeat.
echo Check Docker Desktop and CHROMA_BASE_URL in .env.
exit /b 1
:chroma_tenant_missing
echo ERROR: The CHROMA_TENANT_UUID value in .env was not found by ChromaDB.
echo For a standard installation, set CHROMA_TENANT_UUID=default_tenant.
exit /b 1
:npm_install_failed
echo ERROR: npm install failed.
exit /b 1

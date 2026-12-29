@echo off
setlocal
cd /d "%~dp0"

echo Stop the LongTermMemAI and llama-server terminals before continuing.
echo This script preserves .env, telemetry.log, source files, and memory data by default.
echo.

choice /C YN /M "Remove this project's node_modules folder"
if errorlevel 2 goto chroma_question
if exist "%~dp0node_modules" (
    rmdir /S /Q "%~dp0node_modules"
    if exist "%~dp0node_modules" (
        echo ERROR: Could not remove node_modules. Close processes using it and retry.
        exit /b 1
    )
)
echo Removed node_modules.

:chroma_question
where docker >nul 2>&1
if errorlevel 1 goto done
docker info >nul 2>&1
if errorlevel 1 goto done
docker ps -a --format "{{.Names}}" | findstr /x /c:"chromadb" >nul
if errorlevel 1 goto volume_question

choice /C YN /M "Remove the chromadb container (the data volume will remain)"
if errorlevel 2 goto done
docker stop chromadb >nul 2>&1
docker rm chromadb
if errorlevel 1 (
    echo ERROR: Could not remove the chromadb container.
    exit /b 1
)

:volume_question
choice /C YN /M "PERMANENTLY delete the chroma_data volume and all stored memories"
if errorlevel 2 goto done
docker volume rm chroma_data
if errorlevel 1 (
    echo ERROR: Could not remove chroma_data. It may still be used by a container.
    exit /b 1
)

:done
echo.
echo Uninstall finished. Node.js, Docker Desktop, llama.cpp, and model files were not removed.
echo Remove the project folder manually if desired; back up .env and telemetry.log first.
exit /b 0

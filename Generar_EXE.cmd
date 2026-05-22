@echo off
setlocal

if "%~1"=="" (
    echo Uso:
    echo   Generar_EXE.cmd archivo.py
    echo.
    echo Ejemplo:
    echo   .\Generar_EXE.cmd DataFlow_sitio_Formulario.py
    pause
    exit /b 1
)

set SCRIPT=%~1
set SCRIPT_NAME=%~n1
set OUT_DIR=Ejecutables

if not exist "%SCRIPT%" (
    echo ERROR: No existe el archivo "%SCRIPT%".
    pause
    exit /b 1
)

echo Creando carpeta %OUT_DIR%...
if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"

echo Verificando PyInstaller...
py -m pip show pyinstaller >nul 2>&1
if errorlevel 1 (
    echo Instalando PyInstaller...
    py -m pip install pyinstaller
)

echo.
echo Generando ejecutable para: %SCRIPT%
echo Nombre del EXE: %SCRIPT_NAME%.exe
echo.

py -m PyInstaller ^
    --onefile ^
    --name "%SCRIPT_NAME%" ^
    --distpath "%OUT_DIR%" ^
    --workpath "build" ^
    --specpath "build" ^
    "%SCRIPT%"

if errorlevel 1 (
    echo.
    echo ERROR: Fallo la generacion del ejecutable.
    pause
    exit /b 1
)

if exist "config.ini" (
    echo Copiando config.ini a %OUT_DIR%...
    copy /Y "config.ini" "%OUT_DIR%\config.ini" >nul
)

echo.
echo Ejecutable generado correctamente:
echo %OUT_DIR%\%SCRIPT_NAME%.exe
echo.

pause

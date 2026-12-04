@echo off
REM ===================================================================
REM  configurar-hosts.bat  -  Equipo 2, Comunicaciones II
REM  Agrega los nombres del servidor al archivo hosts de Windows.
REM  Uso (CMD como administrador):
REM    configurar-hosts.bat          -> agrega las lineas y prueba
REM    configurar-hosts.bat quitar   -> borra las lineas del Equipo 2
REM ===================================================================
setlocal
set HOSTS=%SystemRoot%\System32\drivers\etc\hosts
set MARCA=# equipo2.lab - Proyecto Comunicaciones II (Equipo 2)

REM --- Verificar permisos de administrador ---
net session >nul 2>&1
if errorlevel 1 (
  echo.
  echo ERROR: ejecute este archivo como ADMINISTRADOR.
  echo Clic derecho en el .bat - Ejecutar como administrador.
  echo.
  pause
  exit /b 1
)

if /i "%~1"=="quitar" goto :quitar

REM --- No duplicar si ya estan ---
findstr /c:"mail.equipo2.lab" "%HOSTS%" >nul 2>&1
if not errorlevel 1 (
  echo Las lineas del Equipo 2 ya estaban en el archivo hosts.
  goto :probar
)

copy /y "%HOSTS%" "%HOSTS%.bak-equipo2" >nul
>>"%HOSTS%" echo.
>>"%HOSTS%" echo %MARCA%
>>"%HOSTS%" echo 10.10.2.34 srv-equipo2.equipo2.lab www.equipo2.lab mail.equipo2.lab equipo2.lab
>>"%HOSTS%" echo fd48:7277:3572:220::10 www6.equipo2.lab mail6.equipo2.lab
echo Lineas agregadas (copia de respaldo: hosts.bak-equipo2).

:probar
ipconfig /flushdns >nul
echo.
echo == Contenido del Equipo 2 en hosts ==
findstr /c:"equipo2" "%HOSTS%"
echo.
echo == ping mail.equipo2.lab (IPv4, debe responder 10.10.2.34) ==
ping -n 2 mail.equipo2.lab
echo == ping www.equipo2.lab (IPv4) ==
ping -n 2 www.equipo2.lab
echo == ping -6 mail6.equipo2.lab (IPv6, debe responder fd48:7277:3572:220::10) ==
ping -6 -n 2 mail6.equipo2.lab
echo.
pause
exit /b 0

:quitar
findstr /v /i /c:"equipo2" "%HOSTS%" > "%TEMP%\hosts-sin-equipo2"
copy /y "%TEMP%\hosts-sin-equipo2" "%HOSTS%" >nul
del "%TEMP%\hosts-sin-equipo2"
ipconfig /flushdns >nul
echo Lineas del Equipo 2 eliminadas del archivo hosts.
pause
exit /b 0

@echo off
REM ===================================================================
REM  prueba-correo.bat  -  Prueba T6 con curl (incluido en Windows 10/11)
REM  Uso:
REM    prueba-correo.bat enviar  A B [4^|6]   -> usuarioa envia a usuariob (SMTP TCP 25)
REM    prueba-correo.bat enviar  B A [4^|6]   -> usuariob responde a usuarioa
REM    prueba-correo.bat leer    B   [4^|6]   -> usuariob lee su buzon (POP3 TCP 110)
REM    prueba-correo.bat imap    B   [4^|6]   -> usuariob lista su buzon (IMAP TCP 143)
REM  El ultimo parametro elige IPv4 (mail.equipo2.lab) o IPv6 (mail6.equipo2.lab).
REM  La salida -v muestra el dialogo del protocolo: sirve como evidencia.
REM ===================================================================
setlocal EnableDelayedExpansion
set SRV=mail.equipo2.lab
REM Las contraseñas se toman de CLAVE_A / CLAVE_B o se piden por consola
if not defined CLAVE_A set /p CLAVE_A=Contrasena de usuarioa: 
if not defined CLAVE_B set /p CLAVE_B=Contrasena de usuariob: 
set ACC=%~1
set V=%~4
if /i "%ACC%"=="leer" set V=%~3
if /i "%ACC%"=="imap" set V=%~3
if "%V%"=="6" set SRV=mail6.equipo2.lab

if /i "%ACC%"=="enviar" goto :enviar
if /i "%ACC%"=="leer"   goto :leer
if /i "%ACC%"=="imap"   goto :imap
echo Uso: prueba-correo.bat enviar A B ^| leer B ^| imap B   [4^|6]
exit /b 1

:cuenta
if /i "%~1"=="A" (set U=usuarioa& set P=!CLAVE_A!) else (set U=usuariob& set P=!CLAVE_B!)
exit /b 0

:enviar
call :cuenta %~2 & set FROM=!U!
call :cuenta %~3 & set TO=!U!
set MSG=%TEMP%\correo-equipo2.txt
> "%MSG%" echo From: !FROM!@equipo2.lab
>>"%MSG%" echo To: !TO!@equipo2.lab
>>"%MSG%" echo Subject: Prueba T6 Equipo 2 - de !FROM! a !TO! (IPv%V%)
>>"%MSG%" echo Date: %DATE% %TIME%
>>"%MSG%" echo.
>>"%MSG%" echo Mensaje de prueba del Equipo 2 enviado por SMTP (TCP 25) a %SRV%.
echo == SMTP: !FROM! -^> !TO! via %SRV%:25 ==
curl -v --url smtp://%SRV%:25 --mail-from !FROM!@equipo2.lab --mail-rcpt !TO!@equipo2.lab --upload-file "%MSG%"
exit /b %ERRORLEVEL%

:leer
call :cuenta %~2
echo == POP3: buzon de !U! en %SRV%:110 ==
curl -v -u !U!:!P! pop3://%SRV%:110/
echo.
echo == Ultimo mensaje ==
for /f "tokens=1" %%n in ('curl -s -u !U!:!P! pop3://%SRV%:110/') do set ULT=%%n
if defined ULT curl -s -u !U!:!P! pop3://%SRV%:110/!ULT!
exit /b 0

:imap
call :cuenta %~2
echo == IMAP: buzon de !U! en %SRV%:143 ==
curl -v -u !U!:!P! imap://%SRV%:143/INBOX -X "EXAMINE INBOX"
exit /b 0

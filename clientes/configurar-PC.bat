@echo off
REM ===================================================================
REM  configurar-PC.bat  -  Cliente de la LAN de usuarios (Equipo 2)
REM  Uso (CMD como ADMINISTRADOR):   configurar-PC.bat 1     (para PC1)
REM                                  configurar-PC.bat 2     (para PC2)
REM  Opcional: nombre del adaptador  configurar-PC.bat 1 "Ethernet 2"
REM ===================================================================
setlocal
net session >nul 2>&1 || (echo [ERROR] Abre CMD como Administrador. & exit /b 1)

if "%~1"=="1" (set IP4=10.10.2.10& set IP6=fd48:7277:3572:210::10) else (
if "%~1"=="2" (set IP4=10.10.2.11& set IP6=fd48:7277:3572:210::11) else (
  echo Uso: configurar-PC.bat 1^|2 ["nombre adaptador"] & exit /b 1))

set NIC=Ethernet
if not "%~2"=="" set NIC=%~2

echo == Adaptadores disponibles ==
netsh interface show interface
echo.
echo == Configurando PC%~1 en "%NIC%": %IP4%/27 y %IP6%/64 ==

REM --- IPv4 estatica: IP, mascara /27, gateway R1 ---
netsh interface ipv4 set address name="%NIC%" static %IP4% 255.255.255.224 10.10.2.1 || goto :fallo

REM --- IPv6 estatica + ruta por defecto hacia R1 ---
netsh interface ipv6 add address "%NIC%" %IP6%/64 >nul 2>&1
netsh interface ipv6 delete route ::/0 "%NIC%" fd48:7277:3572:210::1 >nul 2>&1
netsh interface ipv6 add route ::/0 "%NIC%" fd48:7277:3572:210::1 || goto :fallo

REM --- Firewall: responder ping (necesario para que el servidor alcance al cliente en T4) ---
netsh advfirewall firewall delete rule name="Equipo2-ICMPv4-in" >nul 2>&1
netsh advfirewall firewall delete rule name="Equipo2-ICMPv6-in" >nul 2>&1
netsh advfirewall firewall add rule name="Equipo2-ICMPv4-in" protocol=icmpv4:8,any dir=in action=allow >nul
netsh advfirewall firewall add rule name="Equipo2-ICMPv6-in" protocol=icmpv6:128,any dir=in action=allow >nul

REM --- Archivo hosts: nombres de los servicios ---
set HOSTS=%SystemRoot%\System32\drivers\etc\hosts
findstr /c:"www.equipo2.lab" "%HOSTS%" >nul 2>&1 || (
  echo.>> "%HOSTS%"
  echo # Equipo 2 - Proyecto Comunicaciones II>> "%HOSTS%"
  echo 10.10.2.34              srv-equipo2.equipo2.lab www.equipo2.lab mail.equipo2.lab equipo2.lab>> "%HOSTS%"
  echo fd48:7277:3572:220::10  www6.equipo2.lab mail6.equipo2.lab>> "%HOSTS%"
)
ipconfig /flushdns >nul

echo.
echo == Resultado ==
ipconfig | findstr /i "IPv4 IPv6 Puerta Gateway"
echo.
echo Listo. Prueba: ping 10.10.2.1  y  ping fd48:7277:3572:210::1
exit /b 0

:fallo
echo [ERROR] No se pudo configurar "%NIC%". Revisa el nombre del adaptador (lista de arriba)
echo         y ejecuta: configurar-PC.bat %~1 "NOMBRE EXACTO"
exit /b 1

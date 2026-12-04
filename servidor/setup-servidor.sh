#!/bin/bash
# =====================================================================
#  setup-servidor.sh  -  Servidor integrado Web + Correo (Equipo 2)
#  Proyecto Final Comunicaciones II
#
#  Instala y configura en Debian 12/13 (o Ubuntu):
#    - Apache2   -> HTTP  TCP 80   (página del equipo)
#    - Postfix   -> SMTP  TCP 25   (envío de correo)
#    - Dovecot   -> POP3  TCP 110 / IMAP TCP 143 (consulta de correo)
#    - Cuentas de prueba usuarioa / usuariob @equipo2.lab
#    - Firewall (ufw) con solo los puertos necesarios
#    - Archivo /etc/hosts y perfiles de red "casa" (DHCP) y "lab" (IP fija)
#
#  Uso (requiere Internet, ejecutar ANTES de ir al laboratorio):
#      sudo bash setup-servidor.sh   (pide las contraseñas de las dos cuentas)
# =====================================================================
set -euo pipefail

# ----------------------------- Datos del equipo -----------------------
DOMINIO="equipo2.lab"
IPV4="10.10.2.34";  MASK4="28";  GW4="10.10.2.33"
IPV6="fd48:7277:3572:220::10"; MASK6="64"; GW6="fd48:7277:3572:220::1"
REDES_CONFIABLES="127.0.0.0/8 [::1]/128 10.10.2.0/24 [fd48:7277:3572::]/48"
USUARIO_A="usuarioa"; CLAVE_A="${CLAVE_A:-}"
USUARIO_B="usuariob"; CLAVE_B="${CLAVE_B:-}"
# ----------------------------------------------------------------------

[ "$(id -u)" -eq 0 ] || { echo "Ejecuta con sudo"; exit 1; }
# Las contraseñas de las cuentas de prueba no se guardan en el código: se piden al ejecutar.
[ -n "$CLAVE_A" ] || { read -rsp "Contraseña para ${USUARIO_A}: " CLAVE_A; echo; }
[ -n "$CLAVE_B" ] || { read -rsp "Contraseña para ${USUARIO_B}: " CLAVE_B; echo; }
export DEBIAN_FRONTEND=noninteractive
paso() { echo; echo "==== $* ===="; }

paso "1. Paquetes"
# Respuestas automáticas para el asistente de Postfix
echo "postfix postfix/main_mailer_type select Internet Site" | debconf-set-selections
echo "postfix postfix/mailname string ${DOMINIO}"            | debconf-set-selections
apt-get update
apt-get install -y apache2 postfix dovecot-imapd dovecot-pop3d \
                   mailutils ufw curl traceroute iputils-ping net-tools

paso "2. Página web (Apache, TCP 80)"
cat > /var/www/html/index.html <<'HTML'
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Equipo 2 - Comunicaciones II</title>
  <style>
    body{font-family:system-ui,Segoe UI,Arial,sans-serif;max-width:760px;margin:40px auto;padding:0 16px;color:#1f2933;background:#f7f9fb}
    h1{color:#0b4f8a;margin-bottom:4px} h2{margin-top:0;color:#334e68}
    table{border-collapse:collapse;width:100%;margin-top:16px;background:#fff}
    td,th{border:1px solid #cbd2d9;padding:8px;text-align:left} th{background:#e4ecf4}
    .ok{display:inline-block;background:#2f855a;color:#fff;padding:4px 10px;border-radius:4px}
  </style>
</head>
<body>
  <h1>Proyecto Final - Comunicaciones II</h1>
  <h2>Equipo de trabajo 2 (Grupo 2)</h2>
  <p class="ok">Servicio web operativo</p>
  <p><b>Integrantes:</b> Juan Esteban Agudelo &middot; Juan Alejandro Salgado &middot; Juan Camilo Castro Montoya</p>
  <table>
    <tr><th>Elemento</th><th>Valor</th></tr>
    <tr><td>Servidor integrado</td><td>srv-equipo2.equipo2.lab</td></tr>
    <tr><td>IPv4</td><td>10.10.2.34/28 (gateway 10.10.2.33)</td></tr>
    <tr><td>IPv6</td><td>fd48:7277:3572:220::10/64 (gateway fd48:7277:3572:220::1)</td></tr>
    <tr><td>Web</td><td>Apache - HTTP, TCP 80</td></tr>
    <tr><td>Correo</td><td>Postfix SMTP TCP 25 &middot; Dovecot POP3 TCP 110 / IMAP TCP 143</td></tr>
  </table>
</body>
</html>
HTML
chown www-data:www-data /var/www/html/index.html
systemctl enable --now apache2
systemctl reload apache2

paso "3. Postfix (SMTP, TCP 25)"
echo "${DOMINIO}" > /etc/mailname
postconf -e "myhostname = mail.${DOMINIO}"
postconf -e "mydomain = ${DOMINIO}"
postconf -e "myorigin = /etc/mailname"
postconf -e "mydestination = \$myhostname, ${DOMINIO}, srv-equipo2.${DOMINIO}, localhost.${DOMINIO}, localhost"
postconf -e "mynetworks = ${REDES_CONFIABLES}"
postconf -e "inet_interfaces = all"
postconf -e "inet_protocols = all"
postconf -e "relayhost ="
postconf -e "smtpd_banner = \$myhostname ESMTP Equipo2"
# Los buzones quedan en /var/mail/<usuario> (formato mbox), que es lo que Dovecot lee por defecto.
systemctl enable --now postfix
systemctl restart postfix

paso "4. Dovecot (POP3 TCP 110, IMAP TCP 143)"
DV=$(dovecot --version | cut -d. -f1,2)
CONF=/etc/dovecot/conf.d/99-equipo2.conf
if [ "$DV" = "2.4" ]; then
  # Dovecot 2.4 (Debian 13)
  cat > "$CONF" <<'EOF'
# Equipo 2 - laboratorio sin TLS: se permite usuario/contraseña en texto claro
protocols = imap pop3
listen = *, ::
auth_allow_cleartext = yes
EOF
else
  # Dovecot 2.3 (Debian 12 / Ubuntu 24.04)
  cat > "$CONF" <<'EOF'
# Equipo 2 - laboratorio sin TLS: se permite usuario/contraseña en texto claro
protocols = imap pop3
listen = *, ::
disable_plaintext_auth = no
EOF
fi
doveconf -n >/dev/null   # falla si la configuración tiene errores
systemctl enable --now dovecot
systemctl restart dovecot

paso "5. Cuentas de correo de prueba"
crear_usuario() {
  local u="$1" p="$2"
  id "$u" >/dev/null 2>&1 || useradd -m -s /usr/sbin/nologin -c "Cuenta de correo $u" "$u"
  echo "$u:$p" | chpasswd
  touch "/var/mail/$u"; chown "$u:mail" "/var/mail/$u"; chmod 660 "/var/mail/$u"
}
crear_usuario "$USUARIO_A" "$CLAVE_A"
crear_usuario "$USUARIO_B" "$CLAVE_B"

paso "6. Resolución de nombres local (/etc/hosts)"
sed -i '/# equipo2-inicio/,/# equipo2-fin/d' /etc/hosts
cat >> /etc/hosts <<EOF
# equipo2-inicio
${IPV4}  srv-equipo2.${DOMINIO} www.${DOMINIO} mail.${DOMINIO} ${DOMINIO}
${IPV6}  www6.${DOMINIO} mail6.${DOMINIO}
# equipo2-fin
EOF

paso "7. Perfiles de red (casa = DHCP / lab = IP fija)"
IFACE=$(ip -o link show | awk -F': ' '$2!="lo"{print $2; exit}')
mkdir -p /etc/network/perfiles
cat > /etc/network/perfiles/casa <<EOF
# Perfil CASA: DHCP (VirtualBox en NAT, con Internet)
source /etc/network/interfaces.d/*
auto lo
iface lo inet loopback

allow-hotplug ${IFACE}
iface ${IFACE} inet dhcp
iface ${IFACE} inet6 auto
EOF
cat > /etc/network/perfiles/lab <<EOF
# Perfil LAB: LAN de servicios del Equipo 2 (VirtualBox en Adaptador puente)
source /etc/network/interfaces.d/*
auto lo
iface lo inet loopback

auto ${IFACE}
iface ${IFACE} inet static
    address ${IPV4}/${MASK4}
    gateway ${GW4}

iface ${IFACE} inet6 static
    address ${IPV6}/${MASK6}
    gateway ${GW6}
    accept_ra 0
    autoconf 0
EOF
cat > /usr/local/sbin/modo-red <<'EOF'
#!/bin/bash
# Uso: sudo modo-red lab   |   sudo modo-red casa   |   modo-red (muestra el actual)
set -e
P=/etc/network/perfiles
IFACE=$(ip -o link show | awk -F': ' '$2!="lo"{print $2; exit}')
if [ -z "${1:-}" ]; then
  head -1 /etc/network/interfaces; ip -br addr show "$IFACE"; exit 0
fi
[ -f "$P/$1" ] || { echo "Perfil desconocido: $1 (usa lab o casa)"; exit 1; }
[ "$(id -u)" -eq 0 ] || { echo "Ejecuta con sudo"; exit 1; }
ifdown "$IFACE" 2>/dev/null || true
ip addr flush dev "$IFACE" || true
cp "$P/$1" /etc/network/interfaces
ifup "$IFACE"
sleep 2
echo "Perfil '$1' aplicado:"; ip -br addr show "$IFACE"; ip route; ip -6 route | grep -v fe80 || true
EOF
chmod 755 /usr/local/sbin/modo-red

paso "8. Firewall (ufw)"
ufw --force reset >/dev/null
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp  comment 'SSH administracion'
ufw allow 80/tcp  comment 'HTTP'
ufw allow 25/tcp  comment 'SMTP'
ufw allow 110/tcp comment 'POP3'
ufw allow 143/tcp comment 'IMAP'
ufw --force enable            # ICMP / ICMPv6 (ping) se permiten por defecto en ufw

paso "9. Resumen"
systemctl is-active apache2 postfix dovecot
ss -tlnp | grep -E ':(22|25|80|110|143)\s' || true
echo
echo "Listo. Prueba local:  bash /usr/local/sbin/verificar-servidor"

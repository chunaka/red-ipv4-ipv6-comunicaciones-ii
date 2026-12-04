#!/bin/bash
# =====================================================================
#  respaldo-servidor.sh  -  Respaldo de configuración y evidencias (Paso 5)
#  Uso:  sudo respaldo-servidor      -> crea /root/respaldo-equipo2-FECHA.tar.gz
# =====================================================================
set -e
F=$(date +%Y%m%d-%H%M)
D=/tmp/respaldo-equipo2-$F
mkdir -p "$D"
postconf -n         > "$D/postfix-postconf-n.txt"
doveconf -n         > "$D/dovecot-doveconf-n.txt" 2>&1
ufw status verbose  > "$D/ufw-status.txt"
ip addr             > "$D/ip-addr.txt"
ip route            > "$D/ip-route.txt"
ip -6 route         > "$D/ip6-route.txt"
ss -tlnp            > "$D/puertos.txt"
tar czf /root/respaldo-equipo2-$F.tar.gz \
    /var/www/html /etc/postfix /etc/dovecot /etc/network /etc/hosts /etc/mailname \
    /var/mail "$D" 2>/dev/null
rm -rf "$D"
echo "Respaldo creado: /root/respaldo-equipo2-$F.tar.gz"

#!/bin/bash
# =====================================================================
#  verificar-servidor.sh  -  Comprobación rápida del servidor (Equipo 2)
#  Uso:  sudo verificar-servidor          (sirve como evidencia para T2/T5/T6)
# =====================================================================
DOMINIO="equipo2.lab"
IFACE=$(ip -o link show | awk -F': ' '$2!="lo"{print $2; exit}')
t() { echo; echo "---- $* ----"; }

t "Red ($IFACE)"
ip -br addr show "$IFACE"
echo "Rutas IPv4:"; ip route
echo "Rutas IPv6:"; ip -6 route | grep -v '^fe80' || true

t "Servicios"
for s in apache2 postfix dovecot; do printf '%-8s %s\n' "$s" "$(systemctl is-active $s)"; done

t "Puertos escuchando (IPv4 e IPv6)"
ss -tln | awk 'NR==1 || /:(22|25|80|110|143) /'

t "Firewall"
ufw status | head -20

t "Web local"
for u in http://127.0.0.1 "http://[::1]"; do
  printf '%-22s ' "$u"; curl -s -o /dev/null -w 'HTTP %{http_code}\n' -g "$u" || echo "FALLA"
done

t "Gateways (solo responde en el laboratorio)"
ping -c 2 -W 1 10.10.2.33 >/dev/null 2>&1 && echo "IPv4 10.10.2.33 OK" || echo "IPv4 10.10.2.33 sin respuesta"
ping -6 -c 2 -W 1 fd48:7277:3572:220::1 >/dev/null 2>&1 && echo "IPv6 fd48:7277:3572:220::1 OK" || echo "IPv6 fd48:7277:3572:220::1 sin respuesta"

t "Buzones"
for u in usuarioa usuariob; do
  n=$(grep -c '^From ' /var/mail/$u 2>/dev/null || echo 0)
  echo "$u@$DOMINIO: $n mensaje(s)"
done

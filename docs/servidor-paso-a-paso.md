# Práctica: construir el servidor Web + Correo a mano (rama de aprendizaje)

**Objetivo:** armar tú mismo, desde cero, la misma VM que está en `srv-equipo2.ova`, entendiendo cada pieza.
**Red de seguridad:** la VM de referencia (`srv-equipo2`) y la `.ova` **no se tocan**. Si tu VM no queda
lista a tiempo, el miércoles llevas la de referencia. Si tu VM pasa todas las verificaciones (Etapa 10),
puedes llevar la tuya.

| Rama | Nombre de la VM | Para qué |
|---|---|---|
| Referencia (main) | `srv-equipo2` / `srv-equipo2.ova` | La que ya funciona. No tocar. |
| Práctica (esta) | `srv-practica` | La que construyes tú. |

> Regla: **nunca enciendas las dos VMs a la vez** en la misma red del lab, porque las dos usarían 10.10.2.34.

Cada paso tiene: 🎯 **qué** · 💡 **por qué** · ⌨️ **comandos** · ✅ **cómo verificar** · 🎤 **pregunta de sustentación**.
Tiempo estimado: 2 a 3 horas. Necesitas Internet hasta la Etapa 9.

**Mapa de lo que vas a construir**

```
 PC1/PC2 (LAN usuarios) ──R1──R2── S2 ── [ srv-practica  10.10.2.34 / fd48:7277:3572:220::10 ]
                                          ├─ Apache   HTTP  TCP 80    (página web)
                                          ├─ Postfix  SMTP  TCP 25    (recibe y entrega correo)
                                          ├─ Dovecot  POP3  TCP 110 / IMAP TCP 143 (leer correo)
                                          └─ ufw      firewall (solo deja entrar lo necesario)
```

---

## Etapa 1. Crear la máquina virtual en VirtualBox

🎯 Crear una VM vacía y conectarle la ISO de Debian.

💡 Una VM es un computador simulado: VirtualBox le presta CPU, RAM y un disco (un archivo `.vdi`).
**No usaremos la "instalación desatendida"**: quieres ver cada pregunta del instalador.

⌨️ En VirtualBox:
1. **Máquina → Nueva**.
   - Nombre: `srv-practica`
   - Imagen ISO: **déjala vacía** (así VirtualBox no activa la instalación desatendida).
   - Tipo: Linux · Versión: **Debian (64-bit)**
2. Hardware: **1024 MB** de RAM, **1 CPU**.
3. Disco duro: crear uno nuevo de **10 GB** (VDI, reservado dinámicamente).
4. Terminar. Luego, con la VM seleccionada, ir a **Configuración**:
   - **Almacenamiento** → controlador → lector óptico (vacío) → icono de disco → *Seleccionar archivo de disco*
     → `Descargas\debian-13.7.0-amd64-netinst.iso`.
   - **Red → Adaptador 1**: *Conectado a* **NAT**.
   - **Red → Adaptador 1 → Avanzado → Reenvío de puertos**: agrega estas reglas (IP anfitrión `127.0.0.1`, IP invitado vacía):

     | Nombre | Protocolo | Puerto anfitrión | Puerto invitado |
     |---|---|---|---|
     | ssh | TCP | 2222 | 22 |
     | http | TCP | 8080 | 80 |
     | smtp | TCP | 2525 | 25 |
     | pop3 | TCP | 1110 | 110 |
     | imap | TCP | 1143 | 143 |

💡 **NAT** le da Internet a la VM a través de tu PC (para descargar paquetes). Pero desde fuera nadie
puede iniciar conexiones hacia la VM, salvo por los **reenvíos de puertos**: "lo que llegue a
127.0.0.1:8080 de mi PC, mándalo al puerto 80 de la VM". Así puedes probar los servicios desde Windows.

✅ La VM aparece apagada en la lista, con la ISO en el lector y 5 reglas de reenvío.

🎤 *¿Por qué en el laboratorio la VM no usa NAT sino "Adaptador puente"?* Con NAT la VM queda escondida detrás del PC anfitrión, en otra red (10.0.2.0/24). Con puente, la VM se conecta directo a S2 como si fuera un equipo físico más de la LAN de servicios, con su propia MAC e IP 10.10.2.34.

---

## Etapa 2. Instalar Debian 13 (instalación manual)

🎯 Instalar un Debian **mínimo, sin entorno gráfico**, con servidor SSH.

💡 Un servidor no necesita escritorio: menos paquetes significa menos RAM, menos fallos y menos superficie de ataque.

⌨️ **Iniciar** la VM → elegir **Install** (no "Graphical install", da igual cuál, pero la de texto es más liviana).
Usa ↑↓, Tab, Espacio (marcar) y Enter.

| Pantalla                   | Qué elegir                                                                                                                       | Por qué                                                 |
| -------------------------- | -------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| Idioma                     | Español                                                                                                                          | —                                                       |
| Ubicación                  | Colombia                                                                                                                         | zona horaria y servidor de paquetes cercano             |
| Teclado                    | Latinoamericano                                                                                                                  | que coincidan los símbolos `- / \| :`                   |
| Nombre de la máquina       | `srv-equipo2`                                                                                                                    | nombre del servidor                                     |
| Nombre de dominio          | `equipo2.lab`                                                                                                                    | dominio del laboratorio (el del correo)                 |
| Contraseña de root         | **déjala vacía** (Enter dos veces)                                                                                               | así root queda deshabilitado y tu usuario recibe `sudo` |
| Nombre completo / usuario  | `Practica` / `practica`                                                                                                          | tu usuario administrador                                |
| Contraseña del usuario     | una que recuerdes (ej. `<TU_CLAVE>`)                                                                                           | —                                                       |
| Particionado               | **Guiado - utilizar todo el disco** → el disco de 10 GB → **Todos los ficheros en una partición** → *Finalizar* → **Sí**         | lo más simple                                           |
| ¿Analizar otro medio?      | No                                                                                                                               | —                                                       |
| Réplica de Debian          | Colombia → `deb.debian.org` → proxy vacío                                                                                        | de dónde descarga paquetes                              |
| Encuesta de popularidad    | No                                                                                                                               | —                                                       |
| **Selección de programas** | **Desmarca** "Entorno de escritorio Debian" y "GNOME". **Marca** solo **"servidor SSH"** y **"utilidades estándar del sistema"** | servidor sin escritorio; SSH para administrarlo         |
| GRUB                       | Sí → `/dev/sda`                                                                                                                  | el gestor de arranque                                   |
| Terminar                   | Continuar (reinicia)                                                                                                             | —                                                       |

✅ Tras reiniciar aparece `srv-equipo2 login:`. Entra con `practica` y tu contraseña. Prueba:
```bash
cat /etc/debian_version        # 13.x
ip a                           # enp0s3 con una IP 10.0.2.15 (la da el NAT por DHCP)
sudo whoami                    # root  → tienes sudo
```

🎤 *¿Qué es `sudo`?* Ejecutar un comando como administrador (root) usando **tu** contraseña. Queda registrado quién hizo qué.

---

## Etapa 3. Trabajar cómodo: entrar por SSH desde Windows

🎯 Administrar la VM desde PowerShell de Windows, con copiar y pegar.

💡 La consola de VirtualBox no permite pegar texto. Por SSH sí, y además practicas lo que harás con R1/R2 (T7).

⌨️ En **PowerShell** de Windows:
```powershell
ssh -p 2222 practica@127.0.0.1
```
Responde `yes` a la huella digital la primera vez y escribe tu contraseña.

✅ Ves el prompt `practica@srv-equipo2:~$`. **Desde aquí, todo se hace por esta ventana.**

🎤 *¿Por qué SSH y no Telnet?* SSH cifra la sesión, incluida la contraseña. Telnet la envía en texto plano;
cualquiera con Wireshark en la red la vería. Por eso el PDF exige rechazar Telnet en los routers.

---

## Etapa 4. Actualizar e instalar el software

🎯 Instalar Apache, Postfix, Dovecot y herramientas de prueba.

💡 `apt` es el gestor de paquetes de Debian: descarga el software de los repositorios oficiales con sus dependencias.

⌨️
```bash
sudo apt update                 # actualiza la LISTA de paquetes disponibles
sudo apt -y upgrade             # actualiza lo ya instalado
sudo apt -y install apache2 dovecot-imapd dovecot-pop3d ufw telnet curl mailutils
sudo apt install postfix        # SIN -y: quiero que veas el asistente
```
En el asistente de Postfix:
- Tipo de configuración: **Sitio de Internet** (*Internet Site*)
- Nombre del sistema de correo: **`equipo2.lab`**

💡 "Sitio de Internet" significa que el servidor envía y recibe correo directamente por SMTP, sin
reenviarlo a otro servidor ("relay"). El "nombre del sistema de correo" es lo que va después de la `@`.

✅
```bash
systemctl status apache2 postfix dovecot --no-pager | grep -E "●|Active"
```
Los tres deben decir `active (running)`.

🎤 *¿Qué es un "servicio" o "daemon"?* Un programa que corre en segundo plano esperando conexiones en un
puerto. `systemctl` los arranca, detiene y habilita al inicio.

---

## Etapa 5. Servicio Web (Apache, HTTP TCP 80)

🎯 Publicar la página que identifica al equipo.

💡 Apache ya está escuchando en el puerto 80 y sirve los archivos de `/var/www/html/`. Cuando un
navegador pide `http://servidor/`, Apache responde con `index.html`.

⌨️
```bash
ss -tlnp | grep :80             # ¿quién escucha en el 80?  (*:80 = todas las IPv4 e IPv6)
sudo nano /var/www/html/index.html
```
En nano: **Ctrl+K** varias veces para borrar todo, y escribe (o pega con clic derecho):
```html
<!DOCTYPE html>
<html lang="es">
<head><meta charset="utf-8"><title>Equipo 2 - Comunicaciones II</title></head>
<body>
  <h1>Proyecto Final - Comunicaciones II</h1>
  <h2>Equipo de trabajo 2 (Grupo 2)</h2>
  <p>Integrantes: Juan Esteban Agudelo, Juan Alejandro Salgado, Juan Camilo Castro Montoya</p>
  <p>Servidor 10.10.2.34 / fd48:7277:3572:220::10 - HTTP TCP 80 (Apache)</p>
</body>
</html>
```
Guardar: **Ctrl+O**, Enter. Salir: **Ctrl+X**.

✅
- En la VM: `curl http://localhost` muestra tu HTML.
- En Windows: abre el navegador en **http://127.0.0.1:8080**. Ves tu página (llega por el reenvío de puertos).

🎤 *¿Qué protocolo y puerto usa la web?* HTTP sobre TCP, puerto 80. El navegador abre una conexión TCP
(three-way handshake), envía `GET / HTTP/1.1` y Apache responde `200 OK` con el HTML.

---

## Etapa 6. Correo, parte 1: Postfix (SMTP, TCP 25)

🎯 Que el servidor acepte correo para `@equipo2.lab` y lo deje en el buzón de cada usuario.

💡 **SMTP** sirve para *enviar y transportar* correo. Postfix es el "cartero": recibe un mensaje, mira el destinatario y, si el dominio es suyo (`mydestination`), lo guarda en `/var/mail/<usuario>`.

⌨️ Primero mira la configuración actual (solo lo que difiere de los valores por defecto):
```bash
postconf -n
```
Ahora ajústala. Cada línea tiene su explicación:
```bash
sudo postconf -e "myhostname = mail.equipo2.lab"     # nombre del servidor de correo
sudo postconf -e "mydomain = equipo2.lab"            # dominio
sudo postconf -e "mydestination = \$myhostname, equipo2.lab, localhost.\$mydomain, localhost"
#                 ^ dominios cuyo correo se ENTREGA aquí (los demás se rechazan o reenvían)
sudo postconf -e "mynetworks = 127.0.0.0/8 [::1]/128 10.10.2.0/24 [fd48:7277:3572::]/48"
#                 ^ redes de confianza: las del Equipo 2, en IPv4 e IPv6
sudo postconf -e "inet_interfaces = all"             # escuchar en todas las interfaces
sudo postconf -e "inet_protocols = all"              # IPv4 **e** IPv6 (doble pila, lo pide el PDF)
sudo systemctl restart postfix
postconf -n                                          # verifica que quedó
```

Crea las dos cuentas de prueba. Son usuarios Linux **sin acceso a consola**: solo sirven para el correo.
```bash
sudo adduser --shell /usr/sbin/nologin usuarioa      # contraseña <CLAVE_CORREO_A> (Enter en los demás datos)
sudo adduser --shell /usr/sbin/nologin usuariob      # contraseña <CLAVE_CORREO_B>
```

✅ **Habla SMTP a mano** (así se ve el protocolo por dentro). Escribe las líneas sin prefijo; las que empiezan con número son respuestas del servidor:
```text
telnet localhost 25
220 mail.equipo2.lab ESMTP Postfix (Debian/GNU)
HELO prueba
250 mail.equipo2.lab
MAIL FROM:<usuarioa@equipo2.lab>
250 2.1.0 Ok
RCPT TO:<usuariob@equipo2.lab>
250 2.1.5 Ok
DATA
354 End data with <CR><LF>.<CR><LF>
Subject: Mi primer correo a mano

Hola B, esto lo escribí hablando SMTP.
.
250 2.0.0 Ok: queued as ...
QUIT
```
(La línea con **solo un punto** termina el mensaje.)

Comprueba que llegó:
```bash
sudo cat /var/mail/usuariob
```

🎤 *¿Cuál es la diferencia entre SMTP y POP3/IMAP?* SMTP **envía** (cliente → servidor y servidor → servidor, puerto 25). POP3 (110) e IMAP (143) sirven para que el usuario **lea** su buzón. POP3 descarga los mensajes; IMAP los deja en el servidor y sincroniza carpetas.

---

## Etapa 7. Correo, parte 2: Dovecot (POP3 TCP 110, IMAP TCP 143)

🎯 Que los usuarios puedan leer su buzón desde otro equipo.

💡 Dovecot lee el **mismo** archivo `/var/mail/<usuario>` donde Postfix entrega. Autentica con el usuario y la contraseña de Linux (vía PAM).

⌨️ **Primero, un experimento.** Desde **Windows** (PowerShell), intenta leer el buzón **antes** de configurar nada:
```powershell
curl.exe -u usuariob:<CLAVE_CORREO_B> pop3://127.0.0.1:1110/
```
❌ Falla: Dovecot, por seguridad, **no acepta contraseñas en texto plano** desde fuera si la conexión no
tiene TLS. Desde la propia VM (`localhost`) sí lo permitiría, porque considera segura la conexión local.

Como el laboratorio es una red aislada sin certificados, lo permitimos de forma explícita (y lo
justificamos en el informe). Crea un archivo propio de configuración, en vez de tocar los originales:
```bash
sudo nano /etc/dovecot/conf.d/99-equipo2.conf
```
```text
# Equipo 2 - laboratorio aislado sin TLS
protocols = imap pop3
listen = *, ::
auth_allow_cleartext = yes
```
- `protocols`: qué servicios ofrece (IMAP y POP3).
- `listen = *, ::`: escuchar en todas las direcciones IPv4 (`*`) e IPv6 (`::`).
- `auth_allow_cleartext = yes`: aceptar usuario y contraseña sin cifrar (esta opción es de Dovecot 2.4, la de Debian 13;
  en Dovecot 2.3 se llamaba `disable_plaintext_auth = no`).

```bash
sudo doveconf -n | head -20        # ¿la configuración es válida? (si hay error, lo dice)
sudo systemctl restart dovecot
ss -tlnp | grep -E ":(110|143) "   # debe escuchar en 0.0.0.0 y en [::]
```

✅ Repite el `curl` de Windows: ahora responde `1 <tamaño>` (hay 1 mensaje).
Y **habla POP3 e IMAP a mano** desde la VM:
```text
telnet localhost 110
USER usuariob
PASS <CLAVE_CORREO_B>
LIST
RETR 1
QUIT
```
```text
telnet localhost 143
a1 LOGIN usuariob <CLAVE_CORREO_B>
a2 SELECT INBOX
a3 FETCH 1 (BODY[HEADER.FIELDS (FROM SUBJECT)])
a4 LOGOUT
```
(En IMAP cada comando lleva una etiqueta, `a1`, `a2`..., y el servidor responde con la misma etiqueta.)

🎤 *¿Por qué usuario y contraseña viajan "en claro" y es aceptable?* Porque la red del laboratorio está aislada
y es de prueba. En producción se usaría TLS (POP3S 995, IMAPS 993, SMTP con STARTTLS en el puerto 587).

---

## Etapa 8. Firewall (ufw)

🎯 Bloquear todo lo entrante excepto los servicios del proyecto.

💡 Un firewall "deny by default" reduce la superficie de ataque. ufw es una interfaz sencilla sobre
nftables/iptables y aplica las reglas en IPv4 e IPv6 a la vez.

⌨️ ⚠️ **Permite primero el 22**, o te quedarás sin SSH al activarlo:
```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp comment 'SSH'
sudo ufw allow 80/tcp comment 'HTTP'
sudo ufw allow 25/tcp comment 'SMTP'
sudo ufw allow 110/tcp comment 'POP3'
sudo ufw allow 143/tcp comment 'IMAP'
sudo ufw enable
sudo ufw status verbose
```

✅ Desde Windows siguen funcionando `http://127.0.0.1:8080` y el `curl` de POP3.
**Experimento:** `sudo ufw delete allow 80/tcp` → la web deja de cargar → `sudo ufw allow 80/tcp` → vuelve.
Ese es el síntoma de la falla típica "ping OK pero el servicio no".

🎤 *Si el ping al servidor funciona pero la página no, ¿qué revisas?* Que el servicio esté activo
(`systemctl status apache2`), que escuche en el puerto (`ss -tlnp`) y el firewall (`ufw status`).
El ping (ICMP) no usa puertos: solo prueba la capa de red.

---

## Etapa 9. Nombres y prueba completa en "modo casa"

🎯 Resolver `www.equipo2.lab` y `mail.equipo2.lab` sin DNS, y probar todo junto desde Windows.

💡 El PDF permite usar el archivo **hosts** en vez de un DNS: una tabla local nombre → IP que el
sistema consulta antes que el DNS.

⌨️
```bash
sudo nano /etc/hosts
```
Agrega al final:
```text
10.10.2.34              www.equipo2.lab mail.equipo2.lab equipo2.lab
fd48:7277:3572:220::10  www6.equipo2.lab mail6.equipo2.lab
```
(Los `www6`/`mail6` sirven para forzar IPv6 en las pruebas.)

✅ Prueba completa desde **Windows** (PowerShell). Es la misma secuencia de T6, pero a mano:
```powershell
# Mensaje de A para B
"From: usuarioa@equipo2.lab`r`nTo: usuariob@equipo2.lab`r`nSubject: T6 de A a B`r`n`r`nHola B" | Out-File -Encoding ascii m1.txt
curl.exe smtp://127.0.0.1:2525 --mail-from usuarioa@equipo2.lab --mail-rcpt usuariob@equipo2.lab --upload-file m1.txt
curl.exe -u usuariob:<CLAVE_CORREO_B> pop3://127.0.0.1:1110/          # B ve sus mensajes
# B responde a A
"From: usuariob@equipo2.lab`r`nTo: usuarioa@equipo2.lab`r`nSubject: Re: T6`r`n`r`nRecibido, A" | Out-File -Encoding ascii m2.txt
curl.exe smtp://127.0.0.1:2525 --mail-from usuariob@equipo2.lab --mail-rcpt usuarioa@equipo2.lab --upload-file m2.txt
curl.exe -u usuarioa:<CLAVE_CORREO_A> "imap://127.0.0.1:1143/INBOX" -X "EXAMINE INBOX"   # A ve "EXISTS"
curl.exe -u usuarioa:mala pop3://127.0.0.1:1110/                 # debe decir "Login denied"
```
Si todo sale bien, vacía los buzones para empezar limpio el miércoles:
```bash
sudo truncate -s 0 /var/mail/usuarioa /var/mail/usuariob
```

---

## Etapa 10. Red del laboratorio: IP fija

🎯 Darle a la VM la dirección del PDF: `10.10.2.34/28` gw `10.10.2.33` y `fd48:7277:3572:220::10/64` gw `fd48:7277:3572:220::1`.

💡 En Debian la red se configura en `/etc/network/interfaces` (ifupdown). Hoy dice `dhcp` (la IP la
da el NAT). En el lab no hay DHCP: se usa direccionamiento estático y la puerta de enlace es R2.

⌨️ Guarda una copia del modo casa y edita:
```bash
sudo cp /etc/network/interfaces /etc/network/interfaces.casa
sudo nano /etc/network/interfaces
```
Deja el archivo así (revisa con `ip a` que tu interfaz se llame `enp0s3`):
```text
source /etc/network/interfaces.d/*

auto lo
iface lo inet loopback

auto enp0s3
iface enp0s3 inet static
    address 10.10.2.34/28
    gateway 10.10.2.33

iface enp0s3 inet6 static
    address fd48:7277:3572:220::10/64
    gateway fd48:7277:3572:220::1
    accept_ra 0
    autoconf 0
```
- `/28` = 255.255.255.240 → la LAN de servicios va de .33 a .46.
- `gateway` = la interfaz Gi0/0 de **R2**: todo lo que no es de la LAN se le entrega a R2.
- `accept_ra 0` y `autoconf 0`: no tomar direcciones IPv6 automáticas; solo la del PDF.

Guarda una copia como "lab" y **apaga** la VM (con NAT ya no te podrás conectar por SSH):
```bash
sudo cp /etc/network/interfaces /etc/network/interfaces.lab
sudo poweroff
```
Para volver a modo casa algún día: `sudo cp /etc/network/interfaces.casa /etc/network/interfaces` y reiniciar.

### 10.1 (Opcional, muy recomendable) Simular la LAN de servicios en casa
VirtualBox puede crear una **Red NAT** cuya puerta de enlace es la primera IP de la red. Si la red es
10.10.2.32/28, la puerta de enlace queda en **10.10.2.33**, igual que R2. Así pruebas la IP fija sin ir al lab.

1. VirtualBox → **Archivo → Herramientas → Administrador de red → Redes NAT → Crear**:
   - Nombre `lab-practica`, Prefijo IPv4 `10.10.2.32/28`, **DHCP desactivado**.
   - Reenvío de puertos IPv4: `ssh` TCP, IP anfitrión `127.0.0.1`, puerto `2222` → IP invitado `10.10.2.34`, puerto `22`.
     Haz lo mismo con `http` 8080 → 80.
2. VM → Configuración → Red → Adaptador 1 → **Red NAT** → `lab-practica`.
3. Encender la VM, entrar por consola y probar:
   ```bash
   ip a                 # 10.10.2.34/28 y fd48:7277:3572:220::10/64
   ip route             # default via 10.10.2.33
   ping -c 3 10.10.2.33 # responde (aquí lo contesta VirtualBox; en el lab lo hará R2)
   ```
4. Desde Windows: `ssh -p 2222 practica@127.0.0.1` y `http://127.0.0.1:8080` deben funcionar.
5. Al terminar: apagar la VM, volver el adaptador a **NAT** y borrar la red NAT `lab-practica`.
   ⚠️ No uses la red `lab-practica` con la VM de referencia encendida a la vez.

🎤 *¿Por qué el servidor necesita puerta de enlace si R2 está en la misma LAN?* Para hablar con su
propia LAN (10.10.2.32/28) no la necesita: usa ARP directo. Pero PC1 y PC2 están en **otra red**
(10.10.2.0/27). Para responderles, el servidor envía los paquetes a su gateway (R2), y R2, por su ruta
estática, los manda a R1. Sin gateway, el ping de PC1 llegaría, pero la respuesta nunca volvería.

---

## Etapa 11. Verificación final: ¿tu VM es apta para el miércoles?

Marca cada punto. Si **todos** están OK, tu VM puede reemplazar a la de referencia.

| # | Verificación | Comando | ✅ |
|---|---|---|---|
| 1 | Servicios activos | `systemctl is-active apache2 postfix dovecot` → 3× `active` | ☐ |
| 2 | Escucha en IPv4 e IPv6 | `ss -tln` → 25, 80, 110, 143 en `0.0.0.0`/`*` **y** `[::]` | ☐ |
| 3 | Firewall | `sudo ufw status` → 22, 25, 80, 110, 143 ALLOW (v4 y v6) | ☐ |
| 4 | Página con integrantes | `curl http://localhost` | ☐ |
| 5 | Postfix | `postconf -n` muestra mydestination con equipo2.lab e inet_protocols=all | ☐ |
| 6 | Dovecot | `sudo doveconf -n` muestra auth_allow_cleartext = yes | ☐ |
| 7 | Cuentas | `id usuarioa; id usuariob` | ☐ |
| 8 | Correo A→B, B→A, POP3, IMAP | Etapa 9 | ☐ |
| 9 | Clave mala rechazada | Etapa 9 | ☐ |
| 10 | IP fija y gateway | `ip a`, `ip route`, `ip -6 route` (Etapa 10) | ☐ |
| 11 | Hosts | `getent hosts www.equipo2.lab mail6.equipo2.lab` | ☐ |

Comparación con la referencia: abre `..\Servidor\setup-servidor.sh` y busca cada paso que hiciste a mano.
Ese script es exactamente esta guía, automatizada.

### Exportar tu VM
VM apagada, adaptador en **NAT** → **Archivo → Exportar servicio virtualizado** → `srv-practica` → formato
OVF 2.0 → `Documents\VM-Proyecto\srv-practica.ova`. **No sobrescribas `srv-equipo2.ova`.**

---

## Banco de preguntas para la sustentación (respóndelas sin mirar)

1. ¿Qué software usa cada servicio y en qué puerto/protocolo de transporte?
2. ¿Cómo llega un correo de A a B? (cliente → SMTP 25 → Postfix → /var/mail/usuariob → Dovecot → POP3/IMAP → cliente B)
3. ¿Por qué la VM usa adaptador puente en el lab?
4. ¿Qué pasa con la página si se desconecta el cable R1–R2 (T9) y por qué? ¿En qué capa está la falla?
5. ¿Cómo sabe el servidor a dónde mandar la respuesta a PC1 (10.10.2.10)?
6. ¿Qué diferencia hay entre `ping` exitoso y servicio funcionando?
7. ¿Por qué la máscara de la LAN de servicios es /28 y no /24?
8. ¿Qué hace `inet_protocols = all` y `listen = *, ::`? (doble pila)
9. ¿Por qué se permitió la autenticación en texto claro y qué se haría en producción?
10. ¿Qué haría `ufw default deny incoming` si olvidas `ufw allow 25/tcp`?

## Si te atascas
- Un servicio no arranca: `sudo journalctl -u <servicio> -n 30 --no-pager` (dice la línea con error).
- Correo: `sudo journalctl -u postfix -n 30 --no-pager` y `sudo journalctl -u dovecot -n 30 --no-pager`.
- Te equivocaste en un archivo: compáralo con el de la referencia en `..\Servidor\respaldo\respaldo-servidor-equipo2.tar.gz`.
- Pregúntame en cualquier etapa y lo revisamos juntos.

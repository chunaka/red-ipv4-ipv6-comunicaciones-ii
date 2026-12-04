# Red de doble pila IPv4/IPv6 con servicios web y correo

Proyecto final de **Comunicaciones II** (Ingeniería de Sistemas y Computación, Universidad
Tecnológica de Pereira, diciembre de 2026). La materia sigue el currículo CCNA de Cisco
Networking Academy.

Se diseñó, montó y validó en el laboratorio una red física de **dos LAN unidas por dos
routers Cisco**. Los usuarios de una LAN usan la **web** y el **correo** de un servidor
Linux que está en la otra, tanto por **IPv4 como por IPv6**. La red superó las **9
pruebas de validación** (T1 a T9) en la sustentación del 2 de diciembre de 2026.

> English summary at the end.

## Topología

```mermaid
flowchart LR
    PC1["PC1 · Windows<br/>10.10.2.10/27<br/>fd48:7277:3572:210::10"] --- S1[S1 · switch]
    PC2["PC2 · Windows<br/>10.10.2.11/27<br/>fd48:7277:3572:210::11"] --- S1
    S1 ---|"Gi0/0"| R1["R1 · router<br/>10.10.2.1 · 10.10.2.49"]
    R1 ---|"Gi0/1 ↔ Gi0/1<br/>tránsito /30 · 2ff::/64"| R2["R2 · router<br/>10.10.2.50 · 10.10.2.33"]
    R2 ---|"Gi0/0"| S2[S2 · switch]
    S2 --- SRV["Servidor Debian 13 (VM)<br/>10.10.2.34/28<br/>fd48:7277:3572:220::10<br/>Apache · Postfix · Dovecot · ufw"]
```

| Red | IPv4 | IPv6 |
|---|---|---|
| LAN de usuarios (R1) | `10.10.2.0/27` | `fd48:7277:3572:210::/64` |
| LAN de servicios (R2) | `10.10.2.32/28` | `fd48:7277:3572:220::/64` |
| Enlace R1–R2 | `10.10.2.48/30` | `fd48:7277:3572:2ff::/64` |

Direcciones privadas según RFC 1918 (IPv4) y direcciones ULA según RFC 4193 (IPv6). Detalle
completo en [`docs/direccionamiento.md`](docs/direccionamiento.md).

**Enrutamiento:** una ruta estática por router y por versión de IP hacia la LAN remota
(`ipv6 unicast-routing` activado). **Administración:** SSH con usuario local, modo
privilegiado protegido y Telnet rechazado.

## Servicios

| Servicio | Software | Protocolo y puerto |
|---|---|---|
| Web (página del equipo) | Apache 2.4 | HTTP, TCP 80 |
| Envío de correo | Postfix 3.10 | SMTP, TCP 25 |
| Lectura de correo | Dovecot 2.4 | POP3 TCP 110 · IMAP TCP 143 |
| Administración | OpenSSH | SSH, TCP 22 |
| Firewall | ufw | Solo 22, 25, 80, 110 y 143 de entrada |

Todos escuchan en IPv4 e IPv6. Los nombres (`www.equipo2.lab`, `mail.equipo2.lab`) se
resuelven con el archivo `hosts` en el servidor y en los clientes; el enunciado no exigía
DNS. En los clientes se usó Thunderbird para enviar y leer el correo.

## Contenido del repositorio

| Ruta | Qué es |
|---|---|
| [`docs/servidor-paso-a-paso.md`](docs/servidor-paso-a-paso.md) | Construcción **manual** del servidor: instalación de Debian 13 en VirtualBox, Apache, Postfix, Dovecot, ufw y red del laboratorio, con verificaciones en cada etapa |
| [`servidor/setup-servidor.sh`](servidor/setup-servidor.sh) | Script que reproduce la configuración del servidor desde cero |
| [`servidor/verificar-servidor.sh`](servidor/verificar-servidor.sh) | Comprueba red, servicios, puertos, firewall, web y buzones (evidencia para T2, T5 y T6) |
| [`servidor/respaldo-servidor.sh`](servidor/respaldo-servidor.sh) | Empaqueta la configuración y el estado del servidor |
| [`clientes/`](clientes) | Scripts de Windows: IP fija IPv4/IPv6, regla de firewall para ping, archivo `hosts` y prueba de correo con `curl` |
| [`packet-tracer/`](packet-tracer) | Simulación en Cisco Packet Tracer con la misma topología, direcciones y configuración |
| [`docs/guia-montaje-laboratorio.md`](docs/guia-montaje-laboratorio.md) | Guía de montaje en el laboratorio: configuración de routers y switches, pruebas y recolección de evidencias |

## Cómo reproducir el servidor

1. Seguir [`docs/servidor-paso-a-paso.md`](docs/servidor-paso-a-paso.md) para instalarlo a
   mano, o bien, sobre un Debian 13 recién instalado:
   ```bash
   sudo bash servidor/setup-servidor.sh   # pide las contraseñas de las dos cuentas de prueba
   sudo modo-red lab                      # aplica 10.10.2.34/28 y fd48:7277:3572:220::10/64
   sudo verificar-servidor
   ```
2. En VirtualBox, conectar la VM en **adaptador puente** a la tarjeta Ethernet del PC que va
   al switch S2.
3. En cada PC de la LAN de usuarios (CMD como administrador): `clientes\configurar-PC.bat 1`
   (o `2`).

Las contraseñas no están en el repositorio: los scripts las piden al ejecutarse y las guías
usan marcadores como `<CLAVE_CORREO_A>`.

## Validación

| ID | Prueba | Resultado |
|---|---|---|
| T1 | Enlaces e interfaces activos; velocidad y dúplex del enlace R1–R2 | Cumple |
| T2 | Cada equipo alcanza su puerta de enlace (IPv4 e IPv6) | Cumple |
| T3 | R1 y R2 se alcanzan en ambos sentidos (IPv4 e IPv6) | Cumple |
| T4 | Clientes y servidor se alcanzan entre LAN; rutas y traceroute | Cumple |
| T5 | PC1 abre la página web por nombre y por dirección IPv6 | Cumple |
| T6 | Cuenta A envía a B y B responde (SMTP + IMAP/POP3) | Cumple |
| T7 | Sesiones SSH a R1 y R2 con cuenta autorizada | Cumple |
| T8 | Contraseña incorrecta y Telnet rechazados | Cumple |
| T9 | Se desconecta R1–R2: se pierde el servicio y se recupera al reconectar | Cumple |

**Orden de diagnóstico usado ante fallas:** enlace → direcciones y máscaras → puertas de
enlace → rutas → servicio. Así se distingue un problema de red (no hay ping), de nombres
(hay ping por IP pero no por nombre) o de servicio (hay ping pero el puerto no responde).

## Lo que aprendimos

- La ruta de regreso en R2 es tan necesaria como la de ida en R1: sin ella los paquetes
  llegan al servidor pero las respuestas no vuelven.
- En IPv6 no basta con direcciones y rutas: el router necesita `ipv6 unicast-routing` para
  reenviar paquetes.
- El enlace R1–R2 es un punto único de falla (T9). La redundancia requeriría un segundo
  enlace y enrutamiento dinámico o rutas flotantes.
- Preparar el servidor como máquina virtual permitió llegar al laboratorio con todo probado
  y reconstruirlo con sus archivos de configuración.

## Equipo y responsabilidades

Equipo 2: **Juan Esteban Agudelo**, **Juan Alejandro Salgado** y **Juan Camilo Castro Montoya**.

- **Juan Camilo Castro Montoya:** instalación y configuración manual del servidor Debian
  (Apache, Postfix, Dovecot, ufw, perfiles de red), scripts de configuración, verificación y
  respaldo, simulación en Packet Tracer y configuración de los clientes Windows (`hosts`,
  Thunderbird, pruebas de correo).
- **En equipo:** montaje y configuración de routers y switches Cisco, pruebas en el
  laboratorio e informe técnico (el informe no se incluye en este repositorio).

---

## English summary

Final project for *Communications II* (Systems and Computer Engineering, Universidad
Tecnológica de Pereira, December 2026; the course follows Cisco's CCNA curriculum). A
three-person team built and validated a physical **dual-stack IPv4/IPv6 network**: two
LANs joined by two Cisco routers with static routing and SSH-only management (Telnet
refused). Users on one LAN reach a **web server (Apache) and mail server (Postfix SMTP,
Dovecot POP3/IMAP)** on the other LAN over both IPv4 and IPv6. The network passed all
**9 validation tests (T1–T9)**, including a controlled link failure and recovery.

My part: manual installation and configuration of the Debian 13 server in VirtualBox
(Apache, Postfix, Dovecot, ufw firewall, network profiles), Bash scripts to provision,
verify and back up the server, the Cisco Packet Tracer simulation, and the Windows client
setup (`hosts` file, Thunderbird, `curl` mail tests). Router and switch configuration and
the written report were team work.

Credentials are not stored in the repository: scripts prompt for them and the guides use
placeholders.

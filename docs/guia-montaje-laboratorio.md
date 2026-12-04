# Guía de montaje paso a paso: Proyecto Final Comunicaciones II (Equipo 2)

**Integrantes:** Juan Esteban Agudelo · Juan Alejandro Salgado · Juan Camilo Castro Montoya

Simulación de apoyo: `Proyecto_Final_Equipo2.pkt` (misma topología, direcciones y configuraciones).

**Orden de trabajo**

| Fase | Cuándo | Secciones |
|---|---|---|
| A. Servidor web/correo (VM lista ✅) | Ya hecho | 0 |
| B. Reconocimiento y diseño (Paso 1 del PDF) | En el lab | 1, 2 |
| C. Montaje y conectividad local (Paso 2) | En el lab | 3, 4, 5, 6 (6.6 al terminar) |
| D. Enrutamiento estático (Paso 3) | En el lab | 4 (incluido en la config) y 7 |
| E. Servicios (Paso 4) | En el lab | 8 |
| F. Protección y respaldo (Paso 5) | En el lab | 9 |
| G. Validación T1 a T9 (Paso 6) | En el lab | 10, 11 |
| H. Informe y carpeta de respaldo | Después | 12 |

Datos del equipo 2 (g = 2):

| Elemento | Valor |
|---|---|
| Bloque IPv4 | 10.10.2.0/24 |
| LAN usuarios | 10.10.2.0/27 · fd48:7277:3572:210::/64 |
| LAN servicios | 10.10.2.32/28 · fd48:7277:3572:220::/64 |
| Tránsito R1-R2 | 10.10.2.48/30 · fd48:7277:3572:2ff::/64 |
| Dominio de laboratorio | equipo2.lab |

Credenciales de laboratorio (cámbienlas si quieren, y **no** las pongan en el informe):

| Uso | Usuario | Contraseña |
|---|---|---|
| Modo privilegiado (enable) R1/R2/S1/S2 | — | <CLAVE_ENABLE> |
| SSH y consola R1/R2 | admin | <CLAVE_ADMIN_ROUTER> |
| Correo cuenta A | usuarioa | <CLAVE_CORREO_A> |
| Correo cuenta B | usuariob | <CLAVE_CORREO_B> |

---

## 0. Servidor web y de correo: YA PREPARADO ✅

La VM del servidor ya está creada, configurada y probada (detalles y explicación en `Servidor/LEEME.md`):

- **VM:** `srv-equipo2.ova` (no incluida en el repositorio) (Debian 13, Apache, Postfix, Dovecot).
  Login `srvadmin` / `<CLAVE_ADMIN_VM>`. Ya arranca con 10.10.2.34/28 y fd48:7277:3572:220::10/64.
- **Reproducir desde cero:** `Servidor/setup-servidor.sh` (es el respaldo de "archivos para reproducir los servicios").
- **Probado:** web IPv4/IPv6, SMTP A→B y B→A, POP3, IMAP, IPv6 en correo, rechazo de contraseña errónea.

Pendiente antes del miércoles:
- [x] Nombres de los integrantes en la página web (Juan Esteban Agudelo, Juan Alejandro Salgado, Juan Camilo Castro Montoya).
- [ ] Copiar a la USB: `srv-equipo2.ova`, la carpeta `Servidor/clientes`, esta guía y el `.pkt`.
- [ ] PuTTY en una USB o instalado (consola serial y SSH).
- [ ] Thunderbird Portable en la USB, extraído en dos carpetas: `Thunderbird-A` y `Thunderbird-B` (sección 8.2).
- [ ] Al llegar al lab: preguntar si hay **cuenta de administrador** en los PCs (la necesita `configurar-PC.bat`).
- [ ] Cable de consola (y adaptador USB-serial si el PC no tiene DB9) y 6 cables UTP (5 directos + 1 cruzado).

> Este portátil solo tiene Wi-Fi: la VM debe correr en un PC del laboratorio con puerto Ethernet
> conectado a S2 (o en un portátil con adaptador USB-Ethernet).

---

## 1. Reconocimiento de equipos (Paso 1)

1. Identificar cuáles son R1, R2, S1 y S2 y marcarlos con cinta.
2. Conectarse por consola (sección 3) a cada equipo y ejecutar:

   | Comando | Dónde | Para qué sirve |
   |---|---|---|
   | `show version` | todos | Modelo, versión de IOS, memoria y número de interfaces (para el inventario del informe) |
   | `show inventory` | todos | Número de serie y módulos instalados |
   | `show ip interface brief` | routers | Nombres **reales** de las interfaces y si están up/down |
   | `show interfaces status` | switches | Puertos, si están conectados, velocidad y dúplex |
3. Anotar en la tabla del informe:

| Equipo | Modelo | Versión IOS | Interfaz hacia LAN | Interfaz hacia el otro router |
|---|---|---|---|---|
| R1 | | | Gi0/0 (supuesto) | Gi0/1 (supuesto) |
| R2 | | | Gi0/0 (supuesto) | Gi0/1 (supuesto) |
| S1 | | | Fa0/1, Fa0/2 a PCs; Gi0/1 a R1 | — |
| S2 | | | Fa0/1 al servidor; Gi0/1 a R2 | — |

> ⚠️ La guía supone Cisco 2911 + 2960. **Si los nombres reales son otros, reemplácenlos en todas las
> configuraciones** antes de pegarlas (ej.: 1941 → Gi0/0 y Gi0/1; ISR4321 → Gi0/0/0 y Gi0/0/1;
> 1841/2811 → Fa0/0 y Fa0/1, en cuyo caso el enlace R1-R2 será Fast Ethernet).

4. Elegir el enlace R1-R2: Gigabit si ambos puertos son Gi, si no Fast Ethernet (lo que pide el PDF).

## 2. Diseño y tabla de direccionamiento

| Dispositivo   | Interfaz              | IPv4       | Máscara               | IPv6                               | Gateway IPv4 | Gateway IPv6          |
| ------------- | --------------------- | ---------- | --------------------- | ---------------------------------- | ------------ | --------------------- |
| R1            | Gi0/0 (LAN usuarios)  | 10.10.2.1  | 255.255.255.224 (/27) | fd48:7277:3572:210::1/64 · fe80::1 | —            | —                     |
| R1            | Gi0/1 (a R2)          | 10.10.2.49 | 255.255.255.252 (/30) | fd48:7277:3572:2ff::1/64           | —            | —                     |
| R2            | Gi0/1 (a R1)          | 10.10.2.50 | 255.255.255.252 (/30) | fd48:7277:3572:2ff::2/64           | —            | —                     |
| R2            | Gi0/0 (LAN servicios) | 10.10.2.33 | 255.255.255.240 (/28) | fd48:7277:3572:220::1/64 · fe80::1 | —            | —                     |
| PC1           | Ethernet              | 10.10.2.10 | 255.255.255.224       | fd48:7277:3572:210::10/64          | 10.10.2.1    | fd48:7277:3572:210::1 |
| PC2           | Ethernet              | 10.10.2.11 | 255.255.255.224       | fd48:7277:3572:210::11/64          | 10.10.2.1    | fd48:7277:3572:210::1 |
| Servidor (VM) | enp0s3                | 10.10.2.34 | 255.255.255.240       | fd48:7277:3572:220::10/64          | 10.10.2.33   | fd48:7277:3572:220::1 |

Subredes: usuarios 10.10.2.0/27 (hosts .1 a .30, broadcast .31) · servicios 10.10.2.32/28 (.33 a .46, broadcast .47) · tránsito 10.10.2.48/30 (.49 y .50, broadcast .51).

Justificación para el informe: el /24 del equipo se divide según los hosts que necesita cada red
(/27 = 30 hosts para usuarios, /28 = 14 para servicios, /30 = 2 para el enlace punto a punto), sin
solaparse. En IPv6 cada red es un /64 (necesario para SLAAC/EUI-64) dentro del ULA fd48:7277:3572::/48
(RFC 4193); el cuarto hexteto `2x0` identifica grupo (2) y función (10 usuarios, 20 servicios, ff tránsito).
El servidor va en la LAN de R2 para que el tráfico de los usuarios atraviese obligatoriamente ambos routers.

## 3. Cableado físico (Paso 2)

| # | Desde | Puerto | Hacia | Puerto | Cable |
|---|---|---|---|---|---|
| 1 | PC1 | NIC Ethernet | S1 | Fa0/1 | Directo |
| 2 | PC2 | NIC Ethernet | S1 | Fa0/2 | Directo |
| 3 | S1 | Gi0/1 | R1 | Gi0/0 | Directo |
| 4 | R1 | Gi0/1 | R2 | Gi0/1 | Cruzado (los puertos Gigabit hacen auto MDI-X, así que un directo también sirve) |
| 5 | R2 | Gi0/0 | S2 | Gi0/1 | Directo |
| 6 | S2 | Fa0/1 | PC anfitrión de la VM | NIC Ethernet | Directo |

**Acceso por consola (PuTTY):**
1. Conectar el cable de consola (RJ45 al puerto *CONSOLE* azul del equipo; DB9/USB al PC).
2. Administrador de dispositivos → Puertos (COM y LPT) → ver el número, p. ej. `COM3`.
3. PuTTY → *Serial* → línea `COM3`, velocidad `9600` → Open → Enter.
4. Para guardar evidencia: PuTTY → Session → Logging → *All session output* → archivo `.log`.

## 4. Configuración de los routers

### 4.0 Borrar la configuración previa (equipos del lab pueden traer config de otros grupos)
En cada router y switch:
```
enable
erase startup-config
reload
```
(Responder `confirm` con Enter; si pregunta "Save?" responder `no`.) En los switches, antes del reload:
`delete flash:vlan.dat` (Enter dos veces). Al arrancar, a la pregunta *initial configuration dialog* responder `no`.

| Comando | Para qué sirve |
|---|---|
| `enable` | Entrar al modo privilegiado (`#`), necesario para borrar y reiniciar |
| `erase startup-config` | Borrar la configuración guardada en NVRAM (la que carga al arrancar) |
| `delete flash:vlan.dat` | Solo switches: borrar las VLAN que hayan creado otros grupos (no están en la startup-config) |
| `reload` | Reiniciar el equipo; arranca vacío, como de fábrica |

> ⚠️ **Por qué no hay comentarios dentro de los bloques:** IOS no acepta comentarios al final de una línea.
> `hostname R1 ! nombre` daría error. Por eso los bloques se pegan tal cual y la explicación va en la tabla de debajo.

### 4.1 R1 (pegar en consola)
```
enable
configure terminal
hostname R1
no ip domain-lookup
ip domain-name equipo2.lab
enable secret <CLAVE_ENABLE>
username admin privilege 15 secret <CLAVE_ADMIN_ROUTER>
service password-encryption
banner motd #Acceso restringido - Equipo 2#
ipv6 unicast-routing
interface GigabitEthernet0/0
 description LAN usuarios (S1)
 ip address 10.10.2.1 255.255.255.224
 ipv6 address fd48:7277:3572:210::1/64
 ipv6 address fe80::1 link-local
 no shutdown
exit
interface GigabitEthernet0/1
 description Enlace a R2
 ip address 10.10.2.49 255.255.255.252
 ipv6 address fd48:7277:3572:2ff::1/64
 no shutdown
exit
ip route 10.10.2.32 255.255.255.240 10.10.2.50
ipv6 route fd48:7277:3572:220::/64 fd48:7277:3572:2ff::2
crypto key generate rsa general-keys modulus 2048
ip ssh version 2
ip ssh time-out 60
ip ssh authentication-retries 3
line console 0
 login local
exit
line vty 0 4
 login local
 transport input ssh
exit
end
write memory
```

**Qué hace cada comando (R1; en R2 son los mismos con otras IP y rutas):**

| Comando | Para qué sirve |
|---|---|
| `enable` | Pasar de modo usuario (`>`) a modo privilegiado (`#`) |
| `configure terminal` | Entrar al modo de configuración global (`(config)#`) |
| `hostname R1` | Ponerle nombre al router; aparece en el prompt y lo necesitan las llaves SSH |
| `no ip domain-lookup` | Si escribes mal un comando, no intenta resolverlo como nombre DNS (evita esperas de ~30 s) |
| `ip domain-name equipo2.lab` | Dominio del router; junto con el hostname, da nombre a las llaves RSA de SSH |
| `enable secret <CLAVE_ENABLE>` | Contraseña del modo privilegiado, guardada con hash (protección del modo privilegiado que pide el PDF) |
| `username admin privilege 15 secret <CLAVE_ADMIN_ROUTER>` | Usuario local para SSH y consola; `privilege 15` entra directo a `#`; `secret` guarda la clave con hash |
| `service password-encryption` | Cifra las contraseñas que aún estén en texto plano (para que el informe no las muestre) |
| `banner motd #...#` | Mensaje de aviso que aparece al conectarse |
| `ipv6 unicast-routing` | **Activa el reenvío de paquetes IPv6.** Sin esto el router no enruta IPv6 |
| `interface GigabitEthernet0/0` | Entrar a la configuración de la interfaz hacia la LAN de usuarios (S1) |
| ` description LAN usuarios (S1)` | Etiqueta de la interfaz (documentación; se ve en `show interfaces`) |
| ` ip address 10.10.2.1 255.255.255.224` | IPv4 de la interfaz: es el **gateway** de PC1 y PC2 (/27) |
| ` ipv6 address fd48:7277:3572:210::1/64` | IPv6 global de la interfaz: gateway IPv6 de la LAN de usuarios |
| ` ipv6 address fe80::1 link-local` | Dirección link-local fija y fácil de recordar (alternativa de gateway IPv6) |
| ` no shutdown` | **Encender la interfaz.** En los routers vienen apagadas por defecto |
| `exit` | Volver al modo de configuración global |
| `interface GigabitEthernet0/1` | Entrar a la interfaz del enlace hacia R2 |
| ` ip address 10.10.2.49 255.255.255.252` | IPv4 del enlace de tránsito (/30: solo 2 hosts, R1 y R2) |
| ` ipv6 address fd48:7277:3572:2ff::1/64` | IPv6 del enlace de tránsito |
| `ip route 10.10.2.32 255.255.255.240 10.10.2.50` | **Ruta estática IPv4:** "para llegar a la LAN de servicios, envía a R2 (10.10.2.50)" |
| `ipv6 route fd48:7277:3572:220::/64 fd48:7277:3572:2ff::2` | **Ruta estática IPv6:** lo mismo en IPv6, siguiente salto R2 |
| `crypto key generate rsa general-keys modulus 2048` | Crear las llaves RSA que necesita SSH para cifrar (2048 bits) |
| `ip ssh version 2` | Usar solo SSH versión 2 (la v1 es insegura) |
| `ip ssh time-out 60` | Cortar el intento de login si no se completa en 60 s |
| `ip ssh authentication-retries 3` | Máximo 3 intentos de contraseña por conexión |
| `line console 0` | Configurar el puerto de consola |
| ` login local` | Pedir usuario y contraseña locales (`admin`) también por consola |
| `line vty 0 4` | Configurar las 5 líneas de acceso remoto (sesiones SSH simultáneas) |
| ` login local` | Autenticación con los usuarios locales (lo que pide el PDF) |
| ` transport input ssh` | **Aceptar solo SSH:** Telnet queda rechazado (prueba T8) |
| `end` | Salir del modo configuración al modo privilegiado |
| `write memory` | Guardar la configuración (running → startup) para que sobreviva a un reinicio |

### 4.2 R2
```
enable
configure terminal
hostname R2
no ip domain-lookup
ip domain-name equipo2.lab
enable secret <CLAVE_ENABLE>
username admin privilege 15 secret <CLAVE_ADMIN_ROUTER>
service password-encryption
banner motd #Acceso restringido - Equipo 2#
ipv6 unicast-routing
interface GigabitEthernet0/0
 description LAN servicios (S2)
 ip address 10.10.2.33 255.255.255.240
 ipv6 address fd48:7277:3572:220::1/64
 ipv6 address fe80::1 link-local
 no shutdown
exit
interface GigabitEthernet0/1
 description Enlace a R1
 ip address 10.10.2.50 255.255.255.252
 ipv6 address fd48:7277:3572:2ff::2/64
 no shutdown
exit
ip route 10.10.2.0 255.255.255.224 10.10.2.49
ipv6 route fd48:7277:3572:210::/64 fd48:7277:3572:2ff::1
crypto key generate rsa general-keys modulus 2048
ip ssh version 2
ip ssh time-out 60
ip ssh authentication-retries 3
line console 0
 login local
exit
line vty 0 4
 login local
 transport input ssh
exit
end
write memory
```

**Lo que cambia en R2 respecto a R1** (el resto de comandos hace lo mismo, ver tabla de 4.1):

| Comando en R2 | Para qué sirve |
|---|---|
| `hostname R2` | Nombre del router |
| `interface GigabitEthernet0/0` → ` ip address 10.10.2.33 255.255.255.240` | Gateway IPv4 del **servidor** (LAN de servicios /28) |
| ` ipv6 address fd48:7277:3572:220::1/64` | Gateway IPv6 del servidor |
| `interface GigabitEthernet0/1` → ` ip address 10.10.2.50 255.255.255.252` | Su lado del enlace de tránsito |
| ` ipv6 address fd48:7277:3572:2ff::2/64` | Su lado del enlace de tránsito en IPv6 |
| `ip route 10.10.2.0 255.255.255.224 10.10.2.49` | **Ruta de regreso:** "para llegar a la LAN de usuarios, envía a R1". Sin ella, los pings llegarían al servidor pero las respuestas no volverían |
| `ipv6 route fd48:7277:3572:210::/64 fd48:7277:3572:2ff::1` | La misma ruta de regreso en IPv6 |

> Si el IOS no acepta `line vty 0 4` completo, usar también `line vty 5 15` con las mismas líneas.
> Si `ipv6 unicast-routing` da error, el IOS no tiene IPv6: avisar al profesor.

### 4.3 Verificar cada router
```
show ip interface brief
show ipv6 interface brief
show interfaces GigabitEthernet0/1 | include duplex|BW
show ip route
show ipv6 route
```

| Comando | Para qué sirve | Qué esperar |
|---|---|---|
| `show ip interface brief` | Resumen de interfaces con su IPv4 y su estado | Gi0/0 y Gi0/1 `up` / `up` con su IP |
| `show ipv6 interface brief` | Lo mismo para IPv6 | Cada interfaz con su `fd48:...` y su `FE80::...` |
| `show interfaces GigabitEthernet0/1 \| include duplex\|BW` | Filtrar velocidad y dúplex del enlace R1–R2 (T1) | `Full-duplex, 1000Mb/s` (o 100Mb/s si es Fast Ethernet) |
| `show ip route` | Tabla de rutas IPv4 | `C` y `L` para las redes conectadas, `S` para la ruta estática a la LAN remota |
| `show ipv6 route` | Tabla de rutas IPv6 | Igual: `C`, `L` y una `S` hacia la otra LAN |

## 5. Configuración de los switches (solo capa 2)

**S1:**
```
enable
configure terminal
hostname S1
no ip domain-lookup
enable secret <CLAVE_ENABLE>
service password-encryption
interface range FastEthernet0/1 - 2
 description PCs usuarios
 switchport mode access
 spanning-tree portfast
exit
end
write memory
```
**S2:**
```
enable
configure terminal
hostname S2
no ip domain-lookup
enable secret <CLAVE_ENABLE>
service password-encryption
interface FastEthernet0/1
 description Servidor Web-Correo
 switchport mode access
 spanning-tree portfast
exit
end
write memory
```
**Qué hace cada comando de los switches:**

| Comando | Para qué sirve |
|---|---|
| `enable` / `configure terminal` | Modo privilegiado y luego modo de configuración |
| `hostname S1` | Nombre del switch |
| `no ip domain-lookup` | No intentar resolver por DNS los comandos mal escritos |
| `enable secret <CLAVE_ENABLE>` | Proteger el modo privilegiado con contraseña cifrada |
| `service password-encryption` | Cifrar cualquier contraseña que esté en texto plano |
| `interface range FastEthernet0/1 - 2` | Configurar a la vez los puertos de PC1 y PC2 (en S2: `interface FastEthernet0/1`, el del servidor) |
| ` description ...` | Etiqueta del puerto (documentación) |
| ` switchport mode access` | Puerto de **acceso**: pertenece a una sola VLAN (la 1) y conecta un equipo final, no es un enlace troncal |
| ` spanning-tree portfast` | El puerto pasa a reenviar **de inmediato**, sin esperar los ~30 s de STP (solo en puertos hacia equipos finales) |
| `end` / `write memory` | Salir y guardar la configuración |

> Los switches trabajan en capa 2: **no llevan IP** en este proyecto (el PDF lo pide así). Los puertos hacia los
> routers (Gi0/1) quedan con la configuración de fábrica, que ya funciona.

**Verificar:**

| Comando | Para qué sirve | Qué esperar |
|---|---|---|
| `show interfaces status` | Estado, velocidad y dúplex de cada puerto | Puertos usados en `connected` |
| `show mac address-table` | Qué MAC aprendió el switch en cada puerto | En S1, las MAC de PC1, PC2 y R1; en S2, las de la VM y R2 |

## 6. Configuración de los equipos finales

### 6.1 PC1 y PC2 (Windows): IP estática IPv4 e IPv6

> ⚠️ Todo lo de 6.1, 6.2 y 6.3 **requiere permisos de administrador**. Si no los tienen, pedir ayuda al monitor del lab.

**Forma rápida:** copiar `Servidor/clientes` al PC, abrir CMD **como administrador** y ejecutar
`configurar-PC.bat 1` (en PC2: `configurar-PC.bat 2`). Si el adaptador no se llama `Ethernet`:
`configurar-PC.bat 1 "Ethernet 2"`. El script hace **4 cosas**, que se pueden hacer a mano:

| # | Qué hace | Sección |
|---|---|---|
| 1 | IPv4 estática (IP, máscara /27, gateway R1) | 6.1 B |
| 2 | IPv6 estática (dirección /64 y ruta por defecto hacia R1) | 6.1 C |
| 3 | Permite que el PC responda al ping (firewall) | 6.2 |
| 4 | Agrega los nombres del servidor al archivo hosts | 6.3 |

Valores de cada PC:

|              | PC1                        | PC2                       |
| ------------ | -------------------------- | ------------------------- |
| IPv4         | 10.10.2.10                 | 10.10.2.11                |
| Máscara      | 255.255.255.224 (/27)      | igual                     |
| Gateway IPv4 | 10.10.2.1 (R1)             | igual                     |
| IPv6         | fd48:7277:3572:210::10/64  | fd48:7277:3572:210::11/64 |
| Gateway IPv6 | fd48:7277:3572:210::1 (R1) | igual                     |

#### 6.1 A. Abrir consola de administrador y elegir el adaptador
Clic derecho en Inicio → **Terminal (Administrador)** o **Símbolo del sistema (Administrador)**:
```
netsh interface show interface
```
Buscar el adaptador **cableado** que diga *Conectado* (normalmente `Ethernet`; si se llama distinto, cambiarlo
en todos los comandos). **Desactivar el Wi-Fi** del PC, para que el tráfico no salga por otra red.

#### 6.1 B. IPv4 estática
💡 En el lab no hay DHCP: cada equipo lleva su IP fija según el PDF. El gateway es R1 (Gi0/0), por donde
salen los paquetes hacia otras redes, como la del servidor.

**Gráfico:** `Win + R` → `ncpa.cpl` → clic derecho en **Ethernet** → Propiedades →
**Protocolo de Internet versión 4 (TCP/IPv4)** → Propiedades → *Usar la siguiente dirección IP*:
IP `10.10.2.10` · Máscara `255.255.255.224` · Puerta de enlace `10.10.2.1` · DNS: **vacío** (se usa el archivo hosts).

**Comando** (PC1; en PC2 usar `.11`):
```
netsh interface ipv4 set address name="Ethernet" static 10.10.2.10 255.255.255.224 10.10.2.1
```

#### 6.1 C. IPv6 estática
💡 El PDF exige doble pila. La "ruta por defecto `::/0`" es el gateway en IPv6: todo lo que no es de mi red va a R1.

**Gráfico:** en las mismas propiedades → **Protocolo de Internet versión 6 (TCP/IPv6)** → Propiedades →
*Usar la siguiente dirección IPv6*: Dirección `fd48:7277:3572:210::10` · Longitud del prefijo `64` ·
Puerta de enlace `fd48:7277:3572:210::1`.

**Comando** (PC1; en PC2 usar `::11`):
```
netsh interface ipv6 add address "Ethernet" fd48:7277:3572:210::10/64
netsh interface ipv6 add route ::/0 "Ethernet" fd48:7277:3572:210::1
```

### 6.2 Permitir ping entrante en Windows (necesario para T4)
💡 El firewall de Windows **bloquea por defecto** el ping entrante. Sin esto, PC1 hace ping al servidor,
pero el servidor no puede hacer ping a PC1, y T4 exige que el servidor alcance a ambos clientes.

**Gráfico:** `Win + R` → `wf.msc` → **Reglas de entrada** → clic derecho → **Habilitar regla** en:
- *Compartir archivos e impresoras (petición eco: ICMPv4 de entrada)*
- *Compartir archivos e impresoras (petición eco: ICMPv6 de entrada)*

(Puede haber varias, una por perfil: habilitarlas todas.)

**Comando** (crea reglas propias, con nombre para poder borrarlas después):
```
netsh advfirewall firewall add rule name="Equipo2-ICMPv4-in" protocol=icmpv4:8,any dir=in action=allow
netsh advfirewall firewall add rule name="Equipo2-ICMPv6-in" protocol=icmpv6:128,any dir=in action=allow
```
(`icmpv4:8` es la solicitud de eco del ping en IPv4; `icmpv6:128` es la misma en IPv6.)

### 6.3 Archivo hosts de PC1 y PC2
💡 Thunderbird y el navegador usan **nombres** (`mail.equipo2.lab`, `www.equipo2.lab`). Como no hay DNS
(el PDF no lo exige), cada PC tiene su tabla nombre → IP en el archivo hosts, que Windows consulta antes que el DNS.

1. Inicio → *Bloc de notas* → clic derecho → **Ejecutar como administrador**.
2. Archivo → Abrir → `C:\Windows\System32\drivers\etc\` → abajo cambiar *Documentos de texto (\*.txt)* por
   **Todos los archivos** → abrir `hosts`.
3. Agregar al final:
   ```
   # Equipo 2 - Proyecto Comunicaciones II
   10.10.2.34              srv-equipo2.equipo2.lab www.equipo2.lab mail.equipo2.lab equipo2.lab
   fd48:7277:3572:220::10  www6.equipo2.lab mail6.equipo2.lab
   ```
4. Guardar (Ctrl+S). Revisar que siga llamándose `hosts`, **sin** `.txt` al final.
5. En CMD: `ipconfig /flushdns` (borra la caché de nombres para que Windows lea el archivo nuevo).

(`www6`/`mail6` apuntan a la IPv6 del servidor: sirven para forzar las pruebas por IPv6.)

### 6.4 Servidor: PC anfitrión + VM
1. Conectar el cable de S2 a la NIC Ethernet del PC anfitrión.
2. VirtualBox → Archivo → **Importar servicio virtualizado** → `srv-equipo2.ova`.
3. Configuración de la VM → Red → Adaptador 1:
   - Conectado a: **Adaptador puente**
   - Nombre: la tarjeta **Ethernet** del PC (no la Wi-Fi)
   - Avanzado → Modo promiscuo: **Permitir todo**
4. Iniciar la VM, entrar con `srvadmin` / `<CLAVE_ADMIN_VM>` y ejecutar:
   ```bash
   sudo verificar-servidor
   ```
   Debe mostrar `10.10.2.34/28` y `fd48:7277:3572:220::10/64`, apache2/postfix/dovecot `active`,
   y "Gateways OK" cuando R2 ya esté configurado. Si no tiene la IP: `sudo modo-red lab`.
5. El PC anfitrión **no necesita IP** en esa NIC. Si Windows le asigna una, que no sea .34.

### 6.5 Verificar los PCs (lo que muestra el script al final)
```
ipconfig                                  ← IPv4, IPv6 y gateways correctos
ping 10.10.2.1                            ← llego a R1 (IPv4)
ping fd48:7277:3572:210::1                ← llego a R1 (IPv6)
ping mail.equipo2.lab                     ← el hosts funciona y responde 10.10.2.34
ping -6 mail6.equipo2.lab                 ← el servidor responde por IPv6
```
- *"No pudo encontrar el host"* → problema en el **archivo hosts** (6.3).
- Resuelve la IP pero no responde → problema de **red**: cable, gateway, rutas o VM (sección 7).

### 6.6 Al terminar: dejar los PCs del lab como estaban
Buena práctica en un laboratorio compartido (CMD como administrador; en PC2 usar `::11`):
```
netsh interface ipv4 set address name="Ethernet" dhcp
netsh interface ipv6 delete address "Ethernet" fd48:7277:3572:210::10
netsh interface ipv6 delete route ::/0 "Ethernet" fd48:7277:3572:210::1
netsh advfirewall firewall delete rule name="Equipo2-ICMPv4-in"
netsh advfirewall firewall delete rule name="Equipo2-ICMPv6-in"
```
Borrar las 3 líneas del Equipo 2 del archivo hosts y, si se habilitaron las reglas de ping por `wf.msc`,
volver a deshabilitarlas. Thunderbird Portable no deja rastro: basta con cerrar y llevarse la USB.

## 7. Conectividad local y enrutamiento (Pasos 2 y 3)

Probar en este orden y no avanzar hasta que funcione cada paso:
1. Cada PC a su gateway: `ping 10.10.2.1` y `ping fd48:7277:3572:210::1`
2. Servidor a su gateway: `ping -c 4 10.10.2.33` y `ping -6 -c 4 fd48:7277:3572:220::1`
3. R1 a R2: `ping 10.10.2.50` y `ping fd48:7277:3572:2ff::2` (y al revés desde R2)
4. PC1 al servidor: `ping 10.10.2.34` y `ping fd48:7277:3572:220::10`

Si algo falla, revisar en este orden: **enlace → IP y máscara → gateway → rutas → servicio/firewall**.

## 8. Servicios desde los clientes (Paso 4)

Probar primero desde la propia LAN (en la VM: `curl http://10.10.2.34`, `curl -g "http://[fd48:7277:3572:220::10]"`), y después desde PC1/PC2:

### 8.1 Web (HTTP, TCP 80)
- IPv4: navegador → `http://www.equipo2.lab`
- IPv6: navegador → `http://[fd48:7277:3572:220::10]` o `http://www6.equipo2.lab`
- En CMD: `curl -v http://www.equipo2.lab` muestra la conexión al puerto 80 (sirve de evidencia).

### 8.2 Correo con Thunderbird (demostración tipo Gmail, recomendada)

Probado contra el servidor: IMAP permite crear la carpeta **Enviados** en el servidor, guardar copias e
**IDLE** (los correos nuevos aparecen solos, sin pulsar "Recibir"). El servidor **no** ofrece cifrado
(STARTTLS), así que la seguridad debe ser **"Ninguna"**.

**Usar Thunderbird Portable (recomendado).**
El problema en el lab no es descargar (todo se lleva en la USB), sino **instalar**: el instalador normal
suele pedir permisos de administrador. La versión portable **no se instala**: es una carpeta que se
abre con `ThunderbirdPortable.exe`, desde la USB o copiada al escritorio, y no deja rastro en el PC.

**Antes de ir al lab (necesita Internet):**
1. Descargar **Mozilla Thunderbird, Portable Edition** desde `portableapps.com` (Mozilla no publica
   una versión portable oficial; esta es la más conocida).
2. Ejecutar el `.paf.exe` y extraerlo en la USB **dos veces**, en dos carpetas:
   `Thunderbird-A` (para PC1, cuenta usuarioa) y `Thunderbird-B` (para PC2, cuenta usuariob).
   Cada carpeta guarda su propia cuenta y sus correos, así no se mezclan A y B.

**Plan B** si Thunderbird no abre: `prueba-correo.bat` (sección 8.3), que usa `curl` de Windows y no instala nada.

> ⚠️ **Permisos de administrador:** Thunderbird Portable no los necesita, pero `configurar-PC.bat`
> **sí** (cambia la IP y el archivo hosts). Si en el lab no hay cuenta de administrador, tampoco se
> podrá poner la IP a los PCs. **Preguntar al llegar** si pueden usar una cuenta de administrador o si el
> monitor les ayuda con eso.

**Configurar la cuenta** (PC1 = usuarioa, PC2 = usuariob). Primero debe estar el archivo hosts (6.3):
1. Abrir `Thunderbird-A\ThunderbirdPortable.exe` en PC1 (`Thunderbird-B` en PC2) → *Configurar su dirección de correo existente* (o menú ☰ → Nueva cuenta → Correo existente).
2. Nombre: `Usuario A` · Correo: `usuarioa@equipo2.lab` · Contraseña: `<CLAVE_CORREO_A>` → **Configurar manualmente**
   (no esperes la detección automática: busca en Internet y no la hay).
3. Llenar:

|              | Protocolo | Servidor           | Puerto | Seguridad de la conexión | Método de identificación | Usuario    |
| ------------ | --------- | ------------------ | ------ | ------------------------ | ------------------------ | ---------- |
| **Entrante** | IMAP      | `mail.equipo2.lab` | 143    | Ninguna                  | Contraseña normal        | `usuarioa` |
| **Saliente** | SMTP      | `mail.equipo2.lab` | 25     | Ninguna                  | Sin autenticación        | —          |

4. **Volver a probar** → **Hecho** → aparece la advertencia de conexión sin cifrar → marcar
   *"Entiendo los riesgos"* → **Confirmar**. (Es una red de laboratorio aislada; se justifica en el informe.)
5. En PC2, igual con `Usuario B`, `usuariob@equipo2.lab`, `<CLAVE_CORREO_B>` y usuario `usuariob`.

**Demostración T6:**
1. PC1 → **Redactar** → Para: `usuariob@equipo2.lab` → Asunto: `Prueba T6 Equipo 2` → **Enviar**.
2. PC2: el mensaje aparece en la Bandeja de entrada → abrirlo → **Responder** → **Enviar**.
3. PC1: llega la respuesta. En **Enviados** de cada uno queda la copia.
4. Evidencia: captura de la bandeja de cada PC, y de *Configuración de la cuenta → Configuración del servidor*
   (muestra IMAP 143) y *Servidor de salida (SMTP)* (muestra puerto 25).

**Repetir por IPv6:** en *Configuración de la cuenta → Configuración del servidor* cambiar el servidor a
`mail6.equipo2.lab`, y en *Servidor de salida (SMTP) → Editar* también → enviar y responder otra vez.
(Luego se puede dejar como estaba.)

Si Thunderbird no conecta: `ping mail.equipo2.lab` (hosts), y en la VM `sudo verificar-servidor`.

### 8.3 Correo con `prueba-correo.bat` (sin instalar nada; usa `curl` de Windows y deja evidencia)
En la carpeta `clientes`:
```
prueba-correo.bat enviar A B        (PC1: usuarioa envía a usuariob, SMTP TCP 25)
prueba-correo.bat leer B            (PC2: usuariob lee por POP3 TCP 110)
prueba-correo.bat enviar B A        (PC2: usuariob responde)
prueba-correo.bat imap A            (PC1: usuarioa ve su buzón por IMAP TCP 143)
```
Agregar `6` al final para la versión IPv6 (`prueba-correo.bat enviar A B 6`, `prueba-correo.bat leer B 6`).
La salida `-v` muestra el diálogo SMTP/POP3/IMAP con el puerto: sirve como captura para T6.

## 9. Seguridad y respaldo (Paso 5)

### 9.1 SSH desde PC1 a R1 y R2
Con PuTTY: tipo **SSH**, host `10.10.2.1` (R1) o `10.10.2.50` (R2), puerto 22, usuario `admin`.
Con CMD (Windows 10/11):
```
ssh admin@10.10.2.1
```
Si sale error de algoritmos (IOS antiguo):
```
ssh -o KexAlgorithms=+diffie-hellman-group14-sha1 -o HostKeyAlgorithms=+ssh-rsa admin@10.10.2.1
```
Por IPv6: `ssh admin@fd48:7277:3572:210::1`.

### 9.2 Rechazo de acceso (T8)
- SSH con una contraseña incorrecta → debe decir *Access denied* / *Permission denied*.
- Telnet: en PuTTY elegir tipo **Telnet** a `10.10.2.1` → la conexión debe cerrarse o ser rechazada.
  (O en CMD, tras habilitar el cliente: `dism /online /Enable-Feature /FeatureName:TelnetClient`, y luego `telnet 10.10.2.1`.)
- Repetir en R2 (`10.10.2.50`) y comprobar que el SSH autorizado sigue funcionando.
- En el router: `show ssh` y `show users` muestran las sesiones.

### 9.3 Respaldo de configuraciones
En cada router y switch:
```
copy running-config startup-config
show running-config
```
| Comando | Para qué sirve |
|---|---|
| `copy running-config startup-config` | Guardar la configuración activa en la NVRAM (igual que `write memory`) |
| `show running-config` | Mostrar la configuración completa (es la que va al respaldo y al informe) |

Con logging de PuTTY activo, guardar cada salida como `R1-running-config.txt`, etc. Las contraseñas
aparecen cifradas (`secret 5/9 ...` y `password 7 ...`), así que se pueden poner en el informe.

En la VM: `sudo respaldo-servidor` → crea `/root/respaldo-equipo2-FECHA.tar.gz` (configs de Apache,
Postfix, Dovecot, red, firewall y buzones). Ya hay uno en `Servidor/respaldo/`. Más la `.ova`.

## 10. Pruebas de validación T1 a T9 (Paso 6)

Para cada prueba anotar: **origen, destino, versión IP, comando, resultado esperado, resultado obtenido, evidencia** (captura o log).

| ID | Qué hacer | Resultado esperado |
|---|---|---|
| **T1** Enlaces | R1/R2: `show ip interface brief`, `show interfaces gi0/1` (línea "Full-duplex, 1000Mb/s"). S1/S2: `show interfaces status` | 6 enlaces up; velocidad y dúplex del enlace R1-R2 anotados |
| **T2** Direcciones locales | PC1, PC2: `ipconfig /all`, `ping 10.10.2.1`, `ping fd48:7277:3572:210::1`. Servidor: `ip a`, `ping -c 4 10.10.2.33`, `ping -6 -c 4 fd48:7277:3572:220::1`. Duplicados: `arp -a` y `show ipv6 neighbors` en el router (una MAC por IP) | Todas responden; prefijos /27, /28 y /64 correctos |
| **T3** Tránsito | R1: `ping 10.10.2.50`, `ping fd48:7277:3572:2ff::2`. R2: `ping 10.10.2.49`, `ping fd48:7277:3572:2ff::1` | 5/5 (!!!!!) en ambos sentidos |
| **T4** Entre LAN | PC1 y PC2 → servidor (v4 y v6). Servidor → PC1 y PC2 (`ping -c 4 10.10.2.10`, `ping -6 -c 4 fd48:7277:3572:210::10`, igual para .11). `show ip route` y `show ipv6 route` en R1/R2. `tracert 10.10.2.34` y `tracert fd48:7277:3572:220::10` desde PC1 | Todo responde; tracert: 10.10.2.1 → 10.10.2.50 → 10.10.2.34 |
| **T4 medición** | En PC1, primero un ping suelto (resuelve ARP/ND), luego `ping -n 10 10.10.2.34` y `ping -6 -n 10 fd48:7277:3572:220::10` | 10/10 en cada serie; anotar % pérdida y RTT promedio |
| **T5** Web | PC1 navegador: `http://www.equipo2.lab` y `http://[fd48:7277:3572:220::10]` | Página "Equipo 2" con la URL visible en la captura; HTTP, TCP 80 |
| **T6** Correo | A (PC1) envía a B; B (PC2) recibe y responde; A recibe la respuesta. Por IPv4 y por IPv6 | Mensajes en ambas bandejas; SMTP TCP 25, IMAP TCP 143 / POP3 TCP 110 |
| **T7** SSH | Desde PC1: SSH a R1 (10.10.2.1) y R2 (10.10.2.50) con admin | Prompt `R1#` / `R2#` |
| **T8** Rechazo | Contraseña errónea, Telnet a R1 y R2, luego SSH correcto | Denegado, Telnet rechazado, SSH sigue funcionando |
| **T9** Falla y recuperación | 1) PC1 abre la web OK. 2) Desconectar el cable R1-R2. 3) `ping 10.10.2.34` falla, la web no carga; en R1 `show ip interface brief` muestra Gi0/1 down y `show ip route` ya no tiene la ruta S. 4) Reconectar el cable. 5) Esperar ~5 s, `ping` OK, recargar la web OK | Pérdida y recuperación demostradas |

### Verificado en la simulación (Packet Tracer)
| ID | Resultado en PT |
|---|---|
| T1 | ✅ interfaces up/up (la velocidad y el dúplex hay que verlos en el equipo real) |
| T2 a T4 | ✅ pings IPv4/IPv6 OK, 10/10, tracert 10.10.2.1 → 10.10.2.50 → 10.10.2.34 |
| T5 | ✅ página por nombre (IPv4) y por dirección IPv6 |
| T6 | ⚠️ envío OK; la recepción no se pudo leer automáticamente (revisar a mano en PT) |
| T7 | ✅ SSH a R2 desde PC1 |
| T8 | ✅ Telnet rechazado (la contraseña incorrecta no se probó) |
| T9 | Pendiente: hacer en vivo |

## 11. Tabla de fallas (llenar si algo falla)

| Síntoma | Causa | Corrección | Resultado de repetir la prueba |
|---|---|---|---|
| | | | |

Fallas típicas:
- **Ping al servidor falla pero el gateway responde:** falta ruta estática, o hay un error en el siguiente salto (`show ip route`).
- **El servidor no responde desde ninguna parte:** la VM no está en *Adaptador puente* o eligió la tarjeta equivocada, o no tiene el perfil lab (`sudo modo-red lab`).
- **Ping OK pero no carga la web o el correo:** firewall (`sudo ufw status`), servicio caído (`systemctl status apache2 postfix dovecot`).
- **El servidor no hace ping a los PCs:** firewall de Windows (sección 6.2).
- **`ping mail.equipo2.lab` no encuentra el host:** archivo hosts mal guardado (quedó como `hosts.txt`) o falta `ipconfig /flushdns` (sección 6.3).
- **IPv6 no funciona y IPv4 sí:** falta `ipv6 unicast-routing`, falta la ruta IPv6, o falta el gateway IPv6 en el host (`route print -6`, `ip -6 route`).
- **El enlace R1-R2 queda down:** cable equivocado o interfaz en `shutdown`.

## 12. Entregables

### Carpeta de respaldo (organizada por componente y por prueba)
```
Respaldo_Equipo2/
├── 01_Configuraciones/   R1.txt  R2.txt  S1.txt  S2.txt
├── 02_Servicios/         srv-equipo2.ova  respaldo-servicios.tar.gz  index.html
├── 03_Simulacion/        Proyecto_Final_Equipo2.pkt
└── 04_Evidencias/        T1/ T2/ T3/ T4/ T5/ T6/ T7/ T8/ T9/
```

### Informe (Word o PDF): contenido mínimo
1. Identificación del equipo, integrantes y propósito de la red.
2. Requerimientos y topología física y lógica con nombres de interfaces (captura del `.pkt` + diagrama).
3. Inventario real: modelos, versión IOS (`show version`), interfaces y capacidad (sección 1).
4. Tabla completa IPv4/IPv6, prefijos y gateways (sección 2).
5. Justificación del direccionamiento, rutas y ubicación de servicios (sección 2).
6. Configuración aplicada (`show running-config`) y servicios: Debian 13 en VirtualBox (adaptador puente), Apache 2.4.71 (HTTP 80), Postfix 3.10.13 (SMTP 25), Dovecot 2.4.1 (POP3 110 / IMAP 143), resolución por archivo hosts. Explicación en `Servidor/LEEME.md`.
7. Acceso administrativo (SSH v2, usuarios locales, enable secret, Telnet deshabilitado) y resultados de T7/T8.
8. Matriz T1 a T9 con estado y referencia a evidencia, mediciones de T4 y tabla de fallas.

### Rúbrica (para no perder puntos)
- Diseño 35 %: tabla de direcciones y justificación completas.
- Implementación 35 %: llegar con la VM lista; la demostración tiene que pasar por ambos routers físicos.
- Informe 30 %: cada prueba con evidencia asociada; sin contraseñas en texto plano.

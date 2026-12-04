## Subredes

|Red|IPv4|Máscara|Hosts útiles|Broadcast|IPv6|
|---|---|---|---|---|---|
|LAN usuarios (R1)|10.10.2.0/27|255.255.255.224|.1 – .30|.31|fd48:7277:3572:210::/64|
|LAN servicios (R2)|10.10.2.32/28|255.255.255.240|.33 – .46|.47|fd48:7277:3572:220::/64|
|Tránsito R1–R2|10.10.2.48/30|255.255.255.252|.49 – .50|.51|fd48:7277:3572:2ff::/64|

## IPv4

| Dispositivo              | Interfaz / rol        | Dirección     | Máscara         | Puerta de enlace |
| ------------------------ | --------------------- | ------------- | --------------- | ---------------- |
| R1                       | Gi0/0 → LAN usuarios  | 10.10.2.1/27  | 255.255.255.224 | —                |
| PC1                      | LAN usuarios          | 10.10.2.10/27 | 255.255.255.224 | 10.10.2.1        |
| PC2                      | LAN usuarios          | 10.10.2.11/27 | 255.255.255.224 | 10.10.2.1        |
| R2                       | Gi0/0 → LAN servicios | 10.10.2.33/28 | 255.255.255.240 | —                |
| Servidor integrado (web) | LAN servicios         | 10.10.2.34/28 | 255.255.255.240 | 10.10.2.33       |
| Correo electrónico       | LAN servicios         | 10.10.2.36/28 | 255.255.255.240 | 10.10.2.33       |
| R1                       | Gi0/1 → R2            | 10.10.2.49/30 | 255.255.255.252 | —                |
| R2                       | Gi0/1 → R1            | 10.10.2.50/30 | 255.255.255.252 | —                |

> [!warning] Correo en .36 En la guía de montaje el correo (Postfix + Dovecot) corre en la **misma VM** que la web, en 10.10.2.34, y el archivo hosts apunta `mail.equipo2.lab` a .34. La dirección .36 solo aplica si el correo va en un equipo aparte.

## IPv6

|Dispositivo|Interfaz / rol|Dirección|Link-local|Puerta de enlace|
|---|---|---|---|---|
|R1|Gi0/0 → LAN usuarios|fd48:7277:3572:210::1/64|fe80::1|—|
|PC1|LAN usuarios|fd48:7277:3572:210::10/64|automática|fd48:7277:3572:210::1|
|PC2|LAN usuarios|fd48:7277:3572:210::11/64|automática|fd48:7277:3572:210::1|
|R2|Gi0/0 → LAN servicios|fd48:7277:3572:220::1/64|fe80::1|—|
|Servidor integrado (web + correo)|LAN servicios|fd48:7277:3572:220::10/64|automática|fd48:7277:3572:220::1|
|Correo electrónico (si va aparte)|LAN servicios|no definida en la guía|automática|fd48:7277:3572:220::1|
|R1|Gi0/1 → R2|fd48:7277:3572:2ff::1/64|automática (EUI-64)|—|
|R2|Gi0/1 → R1|fd48:7277:3572:2ff::2/64|automática (EUI-64)|—|

> [!info] Cómo leer `fd48:7277:3572:210::1`
> 
> - `fd` → ULA (privada, como 10.x.x.x)
> - `48:7277:3572` → Global ID aleatorio (prefijo /48 del laboratorio)
> - `210` → grupo **2** + función **10** (usuarios). `220` = servicios, `2ff` = tránsito
> - `::1` → host (gateway = primera dirección)
> - `/64` → tamaño estándar de LAN, obligatorio para SLAAC

## Rutas estáticas

|Router|Destino|IPv4|IPv6|
|---|---|---|---|
|R1|LAN servicios|`ip route 10.10.2.32 255.255.255.240 10.10.2.50`|`ipv6 route fd48:7277:3572:220::/64 fd48:7277:3572:2ff::2`|
|R2|LAN usuarios|`ip route 10.10.2.0 255.255.255.224 10.10.2.49`|`ipv6 route fd48:7277:3572:210::/64 fd48:7277:3572:2ff::1`|

> [!tip] Por qué hacen falta Cada router solo conoce sus redes conectadas. R1 no sabe que la LAN de servicios existe, y R2 no sabe que existe la de usuarios. Se necesita ruta **en ambos routers** (ida y vuelta) y **en ambas versiones**, porque IPv4 e IPv6 usan tablas de rutas separadas.
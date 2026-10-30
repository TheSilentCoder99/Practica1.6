# Práctica: HTTPS con Let's Encrypt y Certbot

**Módulo:** Implantación de Aplicaciones Web (IAW) · Curso 2026/2027
**Autor:** Alan Sepúlveda
**Dominio utilizado:** `otrapracticadaw.ddns.net`

## 1. Descripción

En esta práctica se instala la pila LAMP en una instancia EC2 de AWS con Ubuntu Server y se configura un certificado SSL/TLS emitido por **Let's Encrypt** en el servidor web **Apache**, usando el cliente ACME **Certbot**. El proceso se ha automatizado con scripts de Bash.

## 2. Estructura del repositorio

```
.
├── README.md
├── conf
│   └── virtualhost.conf.template
└── scripts
    ├── .env
    ├── install_lamp.sh
    └── setup_letsencrypt_certificate.sh
```

| Archivo | Descripción |
|---|---|
| `conf/virtualhost.conf.template` | Plantilla del VirtualHost del puerto 80. Las variables se sustituyen con `envsubst`. |
| `scripts/.env` | Variables de configuración (`LETS_ENCRYPT_DOMAIN`, `LETS_ENCRYPT_EMAIL`). |
| `scripts/install_lamp.sh` | Instala Apache, MySQL y PHP. |
| `scripts/setup_letsencrypt_certificate.sh` | Instala Certbot, crea el VirtualHost y obtiene el certificado. |

## 3. Conceptos básicos

- **HTTPS:** HTTP sobre TLS. Cifra la comunicación entre el navegador y el servidor y necesita un certificado emitido por una autoridad de certificación (AC).
- **Let's Encrypt:** AC gratuita y automatizada que emite certificados X.509.
- **ACME:** protocolo con el que un cliente demuestra a la AC que controla un dominio.
- **Certbot:** cliente ACME que obtiene el certificado, configura Apache y programa la renovación.
- **Reto `http-01`:** Let's Encrypt pide por el **puerto 80** un archivo en `/.well-known/acme-challenge/` del dominio. Si el contenido coincide, se considera demostrado el control del dominio.

## 4. Proceso paso a paso

### 4.1 Instancia EC2 y grupo de seguridad

Se creó una instancia EC2 con la última versión de Ubuntu Server y un grupo de seguridad con estas reglas de entrada:

| Puerto | Protocolo | Uso |
|---|---|---|
| 22 | SSH | Administración remota |
| 80 | HTTP | Sitio web y validación del reto `http-01` |
| 443 | HTTPS | Sitio web cifrado |

El puerto 80 debe seguir abierto aunque todo el tráfico acabe en HTTPS: Let's Encrypt lo necesita para validar y renovar el certificado.

### 4.2 Instalación de LAMP y del sitio web

Se instaló la pila LAMP con `scripts/install_lamp.sh` y se desplegó el sitio web en `/home/ubuntu/misitioweb`.

### 4.3 Dominio y registros DNS

Se registró el dominio gratuito `otrapracticadaw.ddns.net` en **No-IP** y se apuntó a la IP pública de la instancia EC2. Al ser un hostname único de No-IP, no existe un `www.` que resuelva por separado, así que el certificado se pidió solo para ese nombre.

Comprobación de la resolución:

```bash
dig +short otrapracticadaw.ddns.net
```

### 4.4 VirtualHost con `ServerName`

Certbot busca el dominio en la configuración de Apache. Si no lo encuentra, no puede instalar el certificado. Por eso el VirtualHost debe tener `ServerName` con **solo el nombre de host** (sin `https://` ni `/`):

```apache
<VirtualHost *:80>
    ServerName otrapracticadaw.ddns.net
    ServerAdmin webmaster@localhost
    DocumentRoot /home/ubuntu/misitioweb

    <Directory /home/ubuntu/misitioweb>
        Options Indexes FollowSymLinks
        AllowOverride None
        Require all granted
    </Directory>

    ErrorLog ${APACHE_LOG_DIR}/error.log
    CustomLog ${APACHE_LOG_DIR}/access.log combined
</VirtualHost>
```

### 4.5 Instalación de Certbot

```bash
sudo snap install core
sudo snap refresh core
sudo apt remove certbot -y
sudo snap install --classic certbot
sudo ln -fs /snap/bin/certbot /usr/bin/certbot
```

Se instala con `snap` para tener la versión oficial y actualizada, y se elimina antes cualquier versión instalada con `apt`.

### 4.6 Obtención del certificado

```bash
sudo certbot --apache
```

Certbot pide el email, la aceptación de los términos y el dominio. Después:

1. Solicita el certificado a Let's Encrypt.
2. Resuelve el reto `http-01` por el puerto 80.
3. Guarda el certificado en `/etc/letsencrypt/live/otrapracticadaw.ddns.net/` (`fullchain.pem` y `privkey.pem`).
4. Crea el VirtualHost SSL del puerto 443 y configura la redirección de HTTP a HTTPS.

### 4.7 Renovación automática

```bash
systemctl list-timers | grep -i certbot
sudo certbot renew --dry-run
```

El primer comando muestra el temporizador de renovación y el segundo simula una renovación sin emitir ningún certificado.

## 5. Problemas encontrados y soluciones

| Problema | Causa | Solución |
|---|---|---|
| Error `403` en la validación del reto | Certbot se ejecutó en el portátil y no en la instancia EC2 a la que apunta el DNS | Ejecutar Certbot por SSH en la instancia EC2 |
| `unable to find a vhost with a ServerName` | `ServerName` comentado y escrito como URL (`https://.../`) | Descomentarlo y dejar solo el nombre de host |
| `would conflict with other HTTPS VirtualHosts` | `default-ssl.conf` (autofirmado de una práctica anterior) ocupaba el puerto 443 sin `ServerName` | En el script se deshabilitan los VirtualHost por defecto y se crea uno propio con el dominio |

## 6. Automatización con scripts

### `.env`

```bash
LETS_ENCRYPT_DOMAIN=otrapracticadaw.ddns.net
LETS_ENCRYPT_EMAIL=tu_email@ejemplo.com
```

### `setup_letsencrypt_certificate.sh`

El script realiza estas tareas:

1. Comprueba que se ejecuta como root.
2. Carga `.env` y comprueba que las variables obligatorias tienen valor.
3. Instala `snapd` y Certbot, y crea el alias del comando.
4. Deshabilita los VirtualHost por defecto (`000-default.conf` y `default-ssl.conf`).
5. Genera el VirtualHost del dominio a partir de la plantilla con `envsubst` y lo habilita.
6. Reinicia Apache.
7. Ejecuta Certbot sin interacción:

```bash
certbot --apache -m "$LETS_ENCRYPT_EMAIL" --agree-tos --no-eff-email \
  -d "$LETS_ENCRYPT_DOMAIN" --non-interactive --redirect
```

### Uso

```bash
cd scripts
sudo ./install_lamp.sh
sudo ./setup_letsencrypt_certificate.sh
```

## 7. Comprobaciones

```bash
sudo apache2ctl -S                              # VirtualHost 80 y 443 del dominio
curl -I http://otrapracticadaw.ddns.net         # 301 con Location: https://...
curl -I https://otrapracticadaw.ddns.net        # 200
sudo certbot certificates                       # dominio y fecha de caducidad
sudo certbot renew --dry-run                    # renovación simulada
```

## 8. Capturas

![Activando-Certbot](ActivandoCertBot.png)
![Instalando-Certbot](instalandoCertbot.png)
![Certbot-Existo](certBotExitoso.png)
![URL-Activa](URLActiva.png)
![Certificado-Creado](CertificadoCreado.png)
![InfoCertificados](InfoCertificados.png)

## 9. Referencias

- [Let's Encrypt: cómo funciona](https://letsencrypt.org/how-it-works/)
- [Tipos de reto de Let's Encrypt](https://letsencrypt.org/docs/challenge-types/)
- [Certbot](https://certbot.eff.org)
- [Práctica original](https://josejuansanchez.org/iaw/practica-https/index.html)

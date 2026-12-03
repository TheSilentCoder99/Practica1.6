# Práctica 1.6: Despliegue de WordPress en AWS con HTTPS

**Módulo:** Implantación de Aplicaciones Web (IAW) · Curso 2026/2027  
**Autor:** Alan Sepúlveda  
**Dominio utilizado:** `deploy-wordpress.ddns.net`  
**Repositorio:** [Practica1.6](https://github.com/TheSilentCoder99/Practica1.6)

## 1. Descripción

En esta práctica se realiza el despliegue de una página web WordPress en una instancia EC2 de Amazon Web Services (AWS) con Ubuntu Server.

Para ello, se instala la pila LAMP (Linux, Apache, MySQL y PHP), se configura el servidor web Apache y se crea una base de datos para WordPress.

Posteriormente, se instala y configura WordPress mediante WP-CLI y se prepara el servidor para utilizar HTTPS mediante un certificado gratuito de Let's Encrypt y Certbot.

El proceso se organiza en varios scripts de Bash para facilitar su ejecución y automatizar las tareas.

## 2. Estructura del proyecto

```text
.
├── README.md
├── conf/
│   └── 000-default.conf
├── php/
│   └── index.php
└── scripts/
    ├── .env
    ├── .env.example
    ├── install_lamp.sh
    ├── deploy_wordpress.sh
    └── main.sh
```

| Archivo | Descripción |
|---|---|
| `conf/000-default.conf` | Configuración del sitio web en Apache. |
| `php/index.php` | Archivo PHP utilizado para comprobar el funcionamiento inicial del servidor. |
| `scripts/.env` | Contiene las variables necesarias para configurar WordPress y el dominio. |
| `scripts/.env.example` | Ejemplo de las variables necesarias, sin contraseñas reales. |
| `scripts/install_lamp.sh` | Instala Apache, PHP y MySQL y prepara el servidor. |
| `scripts/deploy_wordpress.sh` | Descarga e instala WordPress, crea la base de datos y configura la aplicación. |
| `scripts/main.sh` | Ejecuta los scripts anteriores en el orden correspondiente. |

## 3. Conceptos básicos

- **AWS EC2:** servicio de AWS que permite crear servidores virtuales en la nube.
- **Ubuntu Server:** sistema operativo instalado en nuestra instancia EC2.
- **LAMP:** conjunto de programas formado por Linux, Apache, MySQL y PHP, utilizado para alojar páginas web.
- **Apache:** servidor web encargado de recibir las peticiones de los visitantes y mostrar el contenido de la página.
- **MySQL:** sistema que permite almacenar y gestionar los datos de WordPress.
- **PHP:** lenguaje de programación utilizado por WordPress.
- **WordPress:** gestor de contenidos que permite crear y administrar páginas web.
- **WP-CLI:** herramienta que permite instalar y administrar WordPress mediante comandos.
- **VirtualHost:** configuración de Apache que indica cómo debe atender las peticiones dirigidas a una página web.
- **HTTPS:** versión segura de HTTP que cifra la comunicación entre el navegador y el servidor.
- **Let's Encrypt:** entidad que proporciona certificados SSL/TLS gratuitos.
- **Certbot:** herramienta que permite obtener y renovar certificados de Let's Encrypt.

## 4. Proceso paso a paso

### 4.1. Creación de la instancia EC2

En primer lugar, se accede a AWS y se crea una instancia EC2 con Ubuntu Server.

Durante su configuración se establece un grupo de seguridad con las siguientes reglas de entrada:

| Puerto | Protocolo | Uso |
|---|---|---|
| 22 | SSH | Permite conectarse al servidor de forma remota. |
| 80 | HTTP | Permite acceder a la página web y validar el dominio para Let's Encrypt. |
| 443 | HTTPS | Permite acceder a la página web mediante una conexión segura. |

Es importante que los puertos 80 y 443 estén abiertos para que los visitantes puedan acceder a la página web.

### 4.2. Conexión a la instancia mediante SSH

Una vez creada la instancia, se descarga el archivo de clave privada `.pem` proporcionado por AWS.

Se ajustan sus permisos:

```bash
chmod 400 ~/.ssh/labsuser.pem
```

Para conectarse a la instancia desde el terminal se utiliza:

```bash
ssh -i ~/.ssh/labsuser.pem ubuntu@IP_PUBLICA
```

En este caso, se utiliza el usuario `ubuntu`, que es el usuario predeterminado de la imagen Ubuntu de EC2.

También se puede utilizar Visual Studio Code mediante la extensión Remote - SSH para trabajar directamente con los archivos del servidor.

### 4.3. Conexión del repositorio de GitHub

Se conecta el proyecto de la instancia EC2 con el repositorio de GitHub:

```bash
git remote -v
```

Si ya existe un remoto llamado `origin`, se modifica su dirección:

```bash
git remote set-url origin https://github.com/TheSilentCoder99/Practica1.6.git
```

Se comprueba que la dirección es correcta:

```bash
git remote -v
```

Después, se obtiene la información del repositorio remoto:

```bash
git fetch origin
```

### 4.4. Configuración del dominio

Se utiliza el dominio gratuito `deploy-wordpress.ddns.net`, registrado mediante No-IP.

Se configura para que apunte a la dirección IP pública de nuestra instancia EC2.

Para comprobar que el dominio resuelve correctamente, se utiliza:

```bash
dig +short deploy-wordpress.ddns.net
```

El resultado debe mostrar la IP pública de la instancia.

Es importante comprobar que el dominio apunta a la dirección correcta antes de solicitar el certificado HTTPS.

### 4.5. Configuración del archivo VirtualHost

Apache utiliza los VirtualHost para determinar cómo debe atender las peticiones que recibe.

Se crea el archivo `conf/000-default.conf` con la siguiente configuración:

```apache
<VirtualHost *:80>
    ServerName deploy-wordpress.ddns.net
    ServerAdmin webmaster@localhost
    DocumentRoot /var/www/html
    DirectoryIndex index.php index.html

    <Directory /var/www/html>
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog ${APACHE_LOG_DIR}/error.log
    CustomLog ${APACHE_LOG_DIR}/access.log combined
</VirtualHost>
```

Las instrucciones más importantes son:

- `ServerName`: establece el dominio que identifica nuestra página web.
- `DocumentRoot`: indica dónde se encuentran los archivos de la página.
- `DirectoryIndex`: establece qué archivos se buscan cuando se accede al directorio.
- `AllowOverride All`: permite que Apache utilice las reglas definidas en archivos `.htaccess`.

### 4.6. Configuración del archivo `.env`

El archivo `.env` almacena los datos que necesitan los scripts para realizar la instalación.

Se encuentra dentro de la carpeta `scripts` y contiene variables como:

```bash
LETS_ENCRYPT_DOMAIN=deploy-wordpress.ddns.net
LETS_ENCRYPT_EMAIL=tu_email@ejemplo.com

DB_NAME=wordpress
DB_USER=wordpress_user
DB_PASSWORD=tu_contrasena
DB_HOST=localhost
IP_CLIENTE_MYSQL=localhost

WORDPRESS_TITLE="Mi sitio WordPress"
WORDPRESS_ADMIN_USER=wpadmin
WORDPRESS_ADMIN_PASSWORD=tu_contrasena
ADMIN_EMAIL=tu_email@ejemplo.com
```

Las contraseñas deben sustituirse por otras seguras.

Este archivo no debe subirse a GitHub porque contiene información privada. Para evitarlo, se añade `scripts/.env` al archivo `.gitignore`.

### 4.7. Instalación de la pila LAMP

Se ejecuta el script `install_lamp.sh`:

```bash
cd scripts
sudo ./install_lamp.sh
```

Este script realiza las siguientes operaciones:

1. Comprueba que se está ejecutando con permisos de administrador.
2. Actualiza la lista de paquetes de Ubuntu.
3. Instala el servidor web Apache.
4. Copia el archivo de configuración del VirtualHost.
5. Habilita el módulo `rewrite` de Apache.
6. Instala PHP y las extensiones necesarias para trabajar con MySQL.
7. Reinicia Apache para aplicar los cambios.
8. Prepara el directorio `/var/www/html`.
9. Instala MySQL Server.

De esta forma queda instalada la infraestructura necesaria para ejecutar WordPress.

### 4.8. Comprobación de LAMP

Antes de instalar WordPress, se comprueba que los servicios funcionan correctamente:

```bash
sudo systemctl status apache2
sudo systemctl status mysql
```

También se comprueba que PHP está instalado:

```bash
php -v
```

Se puede acceder a la IP pública de la instancia desde un navegador para comprobar que Apache está funcionando.

### 4.9. Instalación de WordPress mediante WP-CLI

Una vez instalada la pila LAMP, se ejecuta el script `deploy_wordpress.sh`.

Este script realiza las siguientes operaciones:

1. Carga las variables de configuración del archivo `.env`.
2. Descarga WP-CLI y lo instala en el servidor.
3. Descarga los archivos de WordPress en `/var/www/html`.
4. Crea una base de datos en MySQL.
5. Crea un usuario para acceder a esa base de datos.
6. Asigna los permisos necesarios al usuario de MySQL.
7. Genera el archivo `wp-config.php` con los datos de conexión.
8. Instala WordPress utilizando los datos definidos en `.env`.
9. Configura los enlaces permanentes para utilizar el nombre de las entradas.
10. Instala y activa el plugin WPS Hide Login.
11. Cambia la dirección de acceso al panel de administración.
12. Asigna la propiedad de los archivos al usuario `www-data`.

La estructura de los enlaces permanentes se configura con:

```bash
wp rewrite structure '/%postname%/' \
  --path=/var/www/html \
  --allow-root
```

Esto permite utilizar direcciones más sencillas, por ejemplo:

```text
https://deploy-wordpress.ddns.net/mi-articulo/
```

### 4.10. Automatización de la instalación

Para no tener que ejecutar los dos scripts manualmente cada vez, se utiliza `main.sh`.

Su contenido es:

```bash
#!/bin/bash

set -e

./install_lamp.sh
./deploy_wordpress.sh
```

Este archivo ejecuta primero la instalación de LAMP y, cuando termina correctamente, continúa con la instalación de WordPress.

Para ejecutar todo el proceso:

```bash
cd scripts
sudo ./main.sh
```

La opción `set -e` hace que el script se detenga si alguno de los comandos devuelve un error.

### 4.11. Configuración de HTTPS con Let's Encrypt y Certbot

Una vez que WordPress funciona correctamente mediante HTTP, se puede configurar HTTPS.

Primero se instala Certbot mediante Snap:

```bash
sudo snap install core
sudo snap refresh core
sudo apt remove certbot -y
sudo snap install --classic certbot
sudo ln -fs /snap/bin/certbot /usr/bin/certbot
```

Después se solicita el certificado:

```bash
sudo certbot --apache
```

Certbot solicita el dominio y el correo electrónico. A continuación:

1. Comprueba que el dominio apunta a nuestro servidor.
2. Verifica que controlamos el dominio mediante el reto `http-01`.
3. Solicita el certificado a Let's Encrypt.
4. Configura Apache para utilizar el certificado.
5. Permite redirigir las visitas HTTP a HTTPS.

Para comprobar los certificados instalados:

```bash
sudo certbot certificates
```

### 4.12. Renovación automática del certificado

Los certificados de Let's Encrypt tienen una duración limitada, por lo que deben renovarse periódicamente.

Certbot permite realizar esta renovación automáticamente.

Para comprobar el temporizador de renovación:

```bash
systemctl list-timers | grep -i certbot
```

Para simular una renovación sin emitir un certificado nuevo:

```bash
sudo certbot renew --dry-run
```

## 5. Comprobaciones finales

Una vez terminado el despliegue, se realizan las siguientes comprobaciones:

**Comprobar Apache y MySQL:**

```bash
sudo systemctl status apache2
sudo systemctl status mysql
```

**Comprobar la configuración de los VirtualHost:**

```bash
sudo apache2ctl -S
```

**Comprobar el acceso mediante HTTP:**

```bash
curl -I http://deploy-wordpress.ddns.net
```

Si está configurada la redirección, debería devolver una respuesta `301` o `308` que indique la nueva dirección HTTPS.

**Comprobar el acceso mediante HTTPS:**

```bash
curl -I https://deploy-wordpress.ddns.net
```

**Comprobar el certificado:**

```bash
sudo certbot certificates
```

**Comprobar la renovación:**

```bash
sudo certbot renew --dry-run
```

Por último, se accede al dominio desde un navegador y se comprueba que WordPress funciona correctamente y que la conexión es segura.

## 6. Problemas encontrados y posibles soluciones

| Problema | Causa | Solución |
|---|---|---|
| `Permission denied (publickey)` al conectarse por SSH | Se estaba utilizando un usuario incorrecto. | Utilizar el usuario `ubuntu` junto con la clave PEM descargada de AWS. |
| `Identity file not accessible` | Se indicaba un nombre de archivo incorrecto para la clave privada. | Utilizar la ruta correcta, por ejemplo `~/.ssh/labsuser.pem`. |
| `remote origin already exists` | El repositorio local ya tenía un remoto llamado `origin`. | Utilizar `git remote set-url origin URL`. |
| Apache no utiliza el VirtualHost esperado | La configuración no estaba habilitada. | Comprobar y habilitar el sitio con `a2ensite`. |
| WordPress no puede conectarse a MySQL | Los datos de conexión o el usuario de la base de datos son incorrectos. | Revisar las variables de `.env` y los permisos del usuario MySQL. |
| Los enlaces permanentes no funcionan | Apache no está aplicando las reglas de `.htaccess`. | Comprobar que `mod_rewrite` está habilitado y que `AllowOverride All` está configurado. |
| Certbot no puede validar el dominio | El dominio no apunta a la instancia o el puerto 80 no está accesible. | Revisar los registros DNS y las reglas del grupo de seguridad. |

## 7. Seguridad y buenas prácticas

Durante la práctica se deben tener en cuenta algunas medidas de seguridad:

- No compartir ni subir archivos `.pem` a GitHub.
- No subir el archivo `.env` porque contiene contraseñas.
- Utilizar contraseñas seguras para MySQL y WordPress.
- Mantener Ubuntu y sus paquetes actualizados.
- Mantener abiertos únicamente los puertos necesarios.
- Utilizar HTTPS para proteger las comunicaciones.
- Comprobar que los certificados se renuevan correctamente.

## 8. Capturas del proceso

A continuación se añadirán las capturas que muestran las diferentes fases de la práctica.

### Captura 1. Creación de la instancia EC2

![Captura 1](/instancia%20conectada.png)

### Captura 2. Conexión SSH a la instancia

![Captura 2](/prueba%201%20de%20conexión%20la%20instancia.png)

### Captura 3. Instalación de la pila LAMP

![Captura 3](/install%20lamp.png)

### Captura 4. Instalación de WordPress

![Captura 4](/script_wordpress.png)

### Captura 5. Instalación de WordPress - terminal

![Captura 4](/wp%20instalado.png)

### Captura 5. Script HTTPS

![Captura 5](/letsencrypt.png)

### Captura 6. Página web funcionando

![Captura 6](/web%20funcionando.png)

## 9. Referencias

- [Certbot](https://certbot.eff.org/)
- [Práctica de referencia](https://josejuansanchez.org/iaw/practica-01-06/index.html)
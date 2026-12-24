# Fennec 94 (Artix Linux OpenRC ISO Profile)

```text
+==========================+
|##########################|
|####+=====================+
|####|
|####+================+
|#####################|
|####+================+
|####|
|####|
|####|
+====+
```

**Fennec 94** es un perfil completo de ISO basado en **Artix Linux (`base`)** con **OpenRC (NoSystemD)**, diseñado para ofrecer un escritorio clásico estilo años 90, ultraligero (`< 350 MB` de RAM en reposo), libre de telemetría, libre de scrapers de IA y con **cero Electron**.

---

## Características principales

### Estética clásica (Chicago95 + Redmond97 + Office 95)
- **Tema GTK2/GTK3 y gestor de ventanas (XFWM4):** `Chicago95`.
- **Iconos y logotipos:** `Redmond97` (incluyendo el icono clásico de inicio `start-here`).
- **Barra de tareas Windows 95:** único panel horizontal inferior en XFCE4 (`xfce4-panel.xml`) con menú de aplicaciones, botones de ventanas 3D sin agrupación, área de notificación con marco hundido y reloj digital.
- **LibreOffice estilo Office 95:** set de iconos `Chicago95` (`images_chicago95.zip`) preinstalado y activado por defecto en `/etc/skel` con iconos clásicos pequeños.
- **Terminal clásica:** `xfce4-terminal` con fondo negro puro (`#000000`), paleta VGA clásica y fuente bitmap `Terminus` (también en consola TTY con `ter-v16n`).
- **Multimedia:** `Audacious` preconfigurado en modo **Winamp Classic** (`skins`) y `mpv`.
- **Fastfetch y MOTD:** logotipo ASCII `"F"` azul transparente de `28×11` en `/usr/share/fennec94/ascii-logo.txt` y `/etc/motd`.

### OpenRC / NoSystemD y Rendimiento (`< 350 MB RAM`)
- **Init puro OpenRC:** sin `systemd` ni `plymouth`. Servicios habilitados: `acpid`, `alsasound`, `dbus`, `elogind`, `lightdm`, `local`, `metalog` y `NetworkManager`.
- **Arranque clásico verbose:** GRUB en modo consola sin `quiet` ni `splash` (`loglevel=4`) y OpenRC con `rc_verbose=yes`.
- **ZRAM con LZ4:** inicializado al arranque mediante `/etc/local.d/zram.start` (50% de la RAM con compresión `lz4` y ajuste sysctl optimizado).
- **Sin composición:** `use_compositing=false` en XFWM4 para minimizar el consumo de RAM y CPU.

### Navegador Pale Moon SSE2 y Cero Electron
- **Pale Moon Linux GTK3 SSE2:** instalado en `/opt/palemoon` con enlace en `/usr/bin/palemoon`, configurado como navegador predeterminado en XFCE y XDG MIME, con **telemetría y auto-actualizaciones desactivadas** mediante `user.js`.
- **Cero Firefox / Cero Electron / Cero Chrome / Cero Edge:**
  - `IgnorePkg` en `/etc/pacman.conf` bloqueando `google-chrome*`, `microsoft-edge*` y `electron*`.
  - Scripts bloqueadores ejecutables (`chmod 755`) en `/usr/local/bin/` para `google-chrome`, `google-chrome-stable`, `microsoft-edge` y `microsoft-edge-stable`.

### Privacidad, NoScrapers y NoTelemetry
- **NoScrapers (`0.0.0.0`):** `/etc/hosts` bloquea crawlers/scrapers de IA, trackers publicitarios y dominios de descarga/telemetría de Google Chrome y Microsoft Edge.
- **NoTelemetry DNS (Quad9):** `/etc/resolv.conf` fijo con `9.9.9.9` y `149.112.112.112`, con `dns=none` en NetworkManager para impedir sobrescrituras.

### Idiomas (Política BDS sin hebreo)
- `locale.gen` con locales UTF-8 habilitados de la A a la Z (incluyendo español e inglés), excluyendo estrictamente `he_IL`.
- `NoExtract = usr/share/locale/he/* usr/share/locale/he_IL/*` en `/etc/pacman.conf`.
- `/etc/profile.d/lang-fallback.sh` redirige automáticamente cualquier `LANG` o `LC_ALL` con prefijo `he*` hacia `en_US.UTF-8`.

---

## Cómo compilar la ISO

Los binarios extraídos de Pale Moon (`fennec94/airootfs/opt/palemoon/*`) y los archivos `*.iso` están excluidos en `.gitignore` para respetar los límites de tamaño de GitHub. El script `build-fennec94.sh` automatiza todo el proceso.

### Requisitos previos
- Linux x86_64 con `docker`, `curl` y `tar`.
- Permisos para ejecutar contenedores Docker privilegiados (`--privileged`).

### Ejecución

```bash
chmod +x build-fennec94.sh
./build-fennec94.sh
```

El script realiza automáticamente los siguientes pasos:
1. Comprueba `fennec94/airootfs/opt/palemoon/` y, si está vacía, descarga y extrae el tarball oficial de **Pale Moon Linux GTK3 SSE2**, restaurando el enlace `/usr/bin/palemoon`, los iconos y `user.js`.
2. Lanza un contenedor privilegiado de `artixlinux/artixlinux:latest`, instala `artools-iso`, copia el perfil `fennec94` y ejecuta:
   ```bash
   buildiso -p fennec94 -i openrc
   ```
3. Copia la imagen `.iso` generada (y su `.sha256` si existe) al directorio actual.

---

## Estructura del perfil `fennec94/`

- `fennec94/profile.conf` y `fennec94/profile.yaml`: identidad, servicios OpenRC y definición de perfil.
- `fennec94/packages.x86_64`: lista de paquetes (`linux-lts`, OpenRC, `ex-vi-compat`, XFCE4 ligero, LibreOffice Still, Inkscape, GIMP, Viewnior, CherryTree, Audacious, mpv, HexChat, Geany, Xarchiver, Galculator, GNOME Mines, Fastfetch y fuentes).
- `fennec94/airootfs/` (enlazado también como `fennec94/root-overlay`): overlay completo del sistema y `/etc/skel`.
- `build-fennec94.sh`: script automatizado de descarga de Pale Moon y compilación vía Docker.

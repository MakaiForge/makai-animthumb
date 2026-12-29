# Makai AnimThumb — GIFs/WebP animados al pasar el cursor del Dolphin (miniatura)

<p align="center">
  <img src="assets/demo.webp" alt="Dolphin mostrando cinco miniaturas GIF/WebP animadas cambiando de color juntas" width="880">
</p>

<p align="center">
  <b>Miniaturas GIF/WebP animadas en Dolphin</b> · C++ · Qt6/KF6 · Linux
</p>

<p align="center">
  <a href="README.md">🇺🇸 English</a> ·
  <a href="README.pt.md">🇧🇷 Português</a> ·
  <a href="README.es.md">🇪🇸 Español</a>
</p>

<p align="center">
  <a href="#instalar-en-un-comando"><img alt="Instalar: clonar y ejecutar" src="https://img.shields.io/badge/instalar-clonar%20y%20ejecutar-2ea44f?style=for-the-badge&logo=gnubash&logoColor=white"></a>
  <img alt="KDE Plasma | Qt6/KF6" src="https://img.shields.io/badge/KDE%20Plasma%20%7C%20Qt6%2FKF6-1793d1?style=for-the-badge&logo=linux&logoColor=white">
  <img alt="Dolphin 26.08.3" src="https://img.shields.io/badge/Dolphin-26.08.3-1f6feb?style=for-the-badge&logo=kde&logoColor=white">
  <img alt="Uso libre" src="https://img.shields.io/badge/uso%20libre-8a2be2?style=for-the-badge">
</p>

Thumbcreator de KF6 (`KIO::ThumbnailCreator`) que entrega frames por
`sequenceIndex` (con estado incremental en el worker). Al pasar el cursor
sobre un GIF/WebP animado en la vista de miniaturas del Dolphin, la
miniatura se mueve —
sin abrir el archivo, sin F11.

## Instalar (usuario final) - sin compilar, directo desde la Release

Descarga la release lista con los **dos plugins juntos** (plugin
`animthumb` + Dolphin con MAKAI-ALL) y instala en `~/.local` - sin build
en tu PC. El servicio `systemd --user` arranca con la sesion e importa el
`QT_PLUGIN_PATH` para que el `kioworker` encuentre el plugin. Requiere
Dolphin **26.08.3** x86_64 casado con el KF6/Qt6 de la build; si tu version
no coincide, el instalador rechaza MAKAI-ALL y cae a **solo plugin (hover)**.

```bash
TAG=v0.2.0; ARCH=$(uname -m); ASSET=makai-animthumb-$TAG-dolphin26.08.3-$ARCH.tar.gz
curl -fL -O https://github.com/MakaiForge/makai-animthumb/releases/download/$TAG/$ASSET
curl -fL -O https://github.com/MakaiForge/makai-animthumb/releases/download/$TAG/$ASSET.sha256
sha256sum -c $ASSET.sha256
git clone --depth 1 https://github.com/MakaiForge/makai-animthumb.git /tmp/makai-animthumb
bash /tmp/makai-animthumb/instalar-release.sh --tarball ./$ASSET
# despues: logout + login (systemd --user carga el env en la sesion)
~/.local/bin/dolphin-makai   # todo anima (MAKAI-ALL) | dolphin normal = solo hover
```

> Debajo de esta seccion esta el repositorio **en desarrollo**: quien quiera
> compilar desde cero, probar o contribuir es bienvenido (ver el final).


## Desarrollo - compilar desde cero (`./install.sh`)

Clona el repositorio y ejecuta el instalador:

```bash
git clone https://github.com/MakaiForge/makai-animthumb.git
cd makai-animthumb
./install.sh
```

Detecta tu distro, compila el plugin + Dolphin customizado y configura el
env persistente de Plasma + systemd user. Después haz logout y login y ejecuta
`/usr/local/bin/dolphin-makai`. Detalles, paso a paso manual y límites abajo.

## Qué es / no es

- **Es:** plugin `kf6/thumbcreator` para Dolphin (GIF/WebP animados en la miniatura al pasar el cursor).
- **También es:** Dolphin customizado (v26.08.3 + patch `makai-hover-animado.patch`) compilado e instalado en `/usr/local` vía `install.sh`, con wrapper `/usr/local/bin/dolphin-makai` que carga el `QT_PLUGIN_PATH`.
- **No es:** video con reproducción (MP4 sigue slideshow de `ffmpegthumbs`, fuera de este alcance); APNG no está declarado en los MimeTypes.
- **Sin el patch de Dolphin:** el plugin anima, pero en el reloj estándar de Dolphin (700ms). Con el patch: el timer sigue el delay real del archivo (piso/techo configurables).

## Lo que va a la PC del usuario

| Ruta | Qué es |
|---|---|
| `/usr/local/lib64/plugins/kf6/thumbcreator/animthumb.so` | plugin (instalado vía `cmake --install`) |
| `~/.local/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so` | copia del plugin al camino que Qt/Plasma descubre (`install.sh` hace esa copia; necesaria sin el env) |
| `/usr/local/bin/dolphin.real` | Dolphin v26.08.3 customizado (binario renombrado de `/usr/local/bin/dolphin`) |
| `/usr/local/bin/dolphin-makai` | wrapper: exporta `QT_PLUGIN_PATH` y `LD_LIBRARY_PATH` y ejecuta `dolphin.real` |
| `~/.config/plasma-workspace/env/makai-animthumb.env` | env persistente de Plasma (cargado en logout/login) |
| `~/.config/environment.d/90-makai-animthumb.conf` | env de systemd --user (cargado en el login; vale para el Dolphin del menú y el kioworker) |
| `~/.config/systemd/user/makai-animthumb-env.service` | service --user habilitado: reaplica QT_PLUGIN_PATH/LD_LIBRARY_PATH en el login (archivo versionado en systemd/ en el repo) |
| `binarios/animthumb.so` | copia del plugin compilado |
| `binarios/libdolphinprivate.so.26.08.3` | lib del Dolphin customizado (dependencia) |
| `binarios/dolphin.real` | binario del Dolphin customizado |

El Dolphin del sistema (`/usr/bin/dolphin`, paquete de dnf/apt) **no se altera**;
para reemplazarlo, elimine el paquete manualmente.

## Alcance PROBADO (no extrapolar)

- **Probado:** Fedora 44 / KF6 6.32 / Qt 6.11 / Dolphin 26.08.3, decode
  secuencial vía `PreviewJob` y worker `thumbnail://`.
- **No probado:** otras distros/versiones (Arch/Ubuntu/Gentoo), KF6 antiguo,
  prioridad vs `imagethumbnail` en co-instalación en el mismo directorio,
  Flatpak (el Dolphin Flatpak no ve plugins del host).
- **Instalación probada:** prefijo con `QT_PLUGIN_PATH` apuntando al
  directorio `kf6/thumbcreator` (descubrimiento limpio). Install en `/usr` sin
  ese env **no fue probado** en esta máquina — verifique con el smoke abajo.

## Límites reales (v1)

- Sólo `image/gif` y `image/webp`.
- Archivo > 64 MiB: sin miniatura del plugin (fail honesto, fallback del sistema).
- > 600 frames: wraparound truncado en 600 en el plugin; el patch descarta los
  delays arriba de 600 (el timer cae en el techo de 700ms — el bucle largo
  puede cortarse).
- Delay 0 en GIF: tratado como piso en el patch de Dolphin; en el plugin puro
  vale el reloj del Dolphin stock.

## Desarrollo - compilar desde cero (`./install.sh`)

```bash
git clone https://github.com/MakaiForge/makai-animthumb.git
cd makai-animthumb
./install.sh                # detecta la distro, instala deps, compila plugin + Dolphin customizado, crea env persistente
# Idioma del instalador: MAKAI_LANG=en ./install.sh  (o pt)
```

El script detecta el gestor de paquetes (`dnf`/`apt`/`pacman`/`zypper`),
instala las dependencias de build, compila el plugin `animthumb` (KF6 thumbcreator),
descarga la fuente de Dolphin v26.08.3, aplica el patch de hover animado,
compila e instala el Dolphin customizado en `/usr/local`, crea el wrapper
`/usr/local/bin/dolphin-makai` y escribe el env persistente de Plasma + systemd user
(`~/.config/plasma-workspace/env/makai-animthumb.env`,
`~/.config/environment.d/90-makai-animthumb.conf` y el service
`makai-animthumb-env.service`) con `QT_PLUGIN_PATH`/`LD_LIBRARY_PATH`.

Después **haga logout y login (o reinicie)** para que Plasma cargue el env, y
entonces ejecute: `/usr/local/bin/dolphin-makai`

El Dolphin del sistema (`/usr/bin/dolphin`, paquete de dnf/apt) **NO se altera**.
Para reemplazarlo por el customizado: `sudo dnf remove -y dolphin` (rompe el
seguimiento de dnf — hazlo por cuenta propia).

## Paso a paso manual (sin install.sh)

Dependencias (ejemplo en dnf): `qt6-qtbase-devel kf6-kio-devel extra-cmake-modules cmake gcc-c++ ninja-build git tar xz curl`.

```bash
# 1) Plugin (cmake del repo)
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build -j"$(nproc)"
sudo cmake --install build

# copia del plugin al camino que Qt/Plasma descubre
mkdir -p ~/.local/lib64/qt6/plugins/kf6/thumbcreator
cp -f /usr/local/lib64/plugins/kf6/thumbcreator/animthumb.so \
     ~/.local/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so

# 2) Fuente de Dolphin v26.08.3
curl -L -o dolphin-26.08.3.tar.xz \
  https://download.kde.org/stable/release-service/26.08.3/src/dolphin-26.08.3.tar.xz
tar -xf dolphin-26.08.3.tar.xz
cd dolphin-26.08.3

# patch del hover animado (opcional; sin él el timer es el estándar de Dolphin, ~700ms)
patch -p1 < ../makai-hover-animado.patch

# build + instala del Dolphin customizado
cmake -S . -B build-dolphin -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build-dolphin -j"$(nproc)"
sudo cmake --install build-dolphin

# renombrar el binario y crear el wrapper
# ATENCIÓN: si dolphin-makai es un symlink a dolphin.real, 'cat >' sobrescribe el ELF
# y el wrapper entra en loop sobre sí mismo. Elimine el enlace ANTES de escribir.
sudo mv /usr/local/bin/dolphin /usr/local/bin/dolphin.real
sudo rm -f /usr/local/bin/dolphin-makai
sudo tee /usr/local/bin/dolphin-makai >/dev/null <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins:/usr/local/lib64/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
exec /usr/local/bin/dolphin.real "$@"
EOF
sudo chmod +x /usr/local/bin/dolphin-makai

# env persistente: Plasma + systemd user (environment.d) — el plugin sube en el login
mkdir -p ~/.config/plasma-workspace/env ~/.config/environment.d
cat > ~/.config/plasma-workspace/env/makai-animthumb.env <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins:/usr/local/lib64/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
EOF
cat > ~/.config/environment.d/90-makai-animthumb.conf <<EOF
QT_PLUGIN_PATH=$HOME/.local/lib64/qt6/plugins:/usr/local/lib64/plugins
LD_LIBRARY_PATH=/usr/local/lib64:$HOME/.local/lib64
EOF
systemctl --user import-environment QT_PLUGIN_PATH LD_LIBRARY_PATH
dbus-update-activation-environment QT_PLUGIN_PATH LD_LIBRARY_PATH 2>/dev/null || true

# service systemd --user (versionado en este repo en systemd/)
mkdir -p ~/.config/systemd/user
cp -f systemd/makai-animthumb-env.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now makai-animthumb-env.service

# 3) log out e login (Plasma carga el env), luego:
#    /usr/local/bin/dolphin-makai
```

## Build manual

Dependencias: Qt6 (Core/Gui), KF6 KIO + CoreAddons (devel), ECM, CMake, ninja/gcc.

```bash
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build -j"$(nproc)"
sudo cmake --install build
# O por usuario (prefijo que Qt enumera, ej.: ~/.local):
# cmake -S . -B build -DCMAKE_INSTALL_PREFIX=$HOME/.local
```

Verifique el descubrimiento **antes** de culpar al plugin:

```bash
qmake6 -query QT_INSTALL_PLUGINS
# el .so debe estar en <QT_INSTALL_PLUGINS>/kf6/thumbcreator/
# (o en camino de usuario que el kioworker enumere)
QT_QPA_PLATFORM=offscreen <tu dolphin> --version   # smoke mínimo
```

Sin camino visible al `kioworker`, el `imagethumbnail` estático gana
en silencio (comportamiento actual de Qt, no de este plugin).

## Patch del Dolphin (experimental, opcional)

- **Versión-objetivo exacta:** Dolphin **v26.08.3** (tag `e746d304…`, commit `2fdee20…`).
  `git apply --check` fue verificado en ese árbol. Otras versiones: drift
  probable — revisa los hunks antes de aplicar.
- Aplica en: `src/kitemviews/kfileitemlistwidget.{cpp,h}`,
  `kfileitemmodelrolesupdater.cpp`, `kitemlistwidget.{cpp,h}`,
  `kfileitemlistview.{cpp,h}`.
- Hace: destraba el gate de secuencia en cache-hit; parse de delays
  por headers GIF/WebP (sin decodificar en la GUI; tope 64MiB); timer por
  delay real con piso/techo; buffer +20; hold sin perder índice.
- **Animar todos los visibles:** con la carpeta enfocada/clicada (o justo
  después de navegar a ella con la ventana activa), todos los GIF/WebP
  visibles tocan juntos — precarga secuencial (el updater soporta 1 job a
  la vez) y reproducción simultánea desde los pixmaps ya cargados. Solo en
  la vista Iconos, máx. 12 ítems, presupuesto de 360 frames sumados; para
  al hacer scroll, perder el foco o cambiar de carpeta/modelo. Probado en
  vivo: `MAKAI-ALL playing=5 de 5` en una carpeta con 4 GIF + 1 WebP
  (build 26.08.3, logs con `org.kde.dolphin=true`).

## Configuración (solo vale con el patch)

`~/.config/kdeglobals` `[PreviewSettings]`:
- `HoverSequenceInterval` (techo, default Dolphin 700)
- `HoverSequenceMinInterval` (piso, default Makai 33 → hasta ~30fps)
- `HoverSequenceAllOnFocus` (default `true`; `false` desactiva "animar
  todos los visibles" al enfocar/clicar, manteniendo el hover individual)

## Pruebas en este repositorio

- `tests/fixtures/delay0.gif` y `frames601.gif` (límites).
- Sin harness compilable en este repo v1: las pruebas de runtime fueron
  con harnesses externos (worker/`PreviewJob`, logs `MAKAI-FPS`/`MAKAI-TEST`)
  y están **fuera** de este paquete. No prometemos prueba vía CMake aquí.

## Desarrollar / contribuir

Repositorio de desarrollo: compila desde cero con `./install.sh` (build manual abajo), ejecuta los fixtures en `tests/` y abre PRs o nuevas releases con confianza - fixes por version de Dolphin/KF6 y nuevos tarballs por matriz son bienvenidos. Guia: `PUBLICAR.md`.

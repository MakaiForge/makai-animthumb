<p align="center">
  <a href="README.md">🇧🇷 Português</a> ·
  <a href="README.es.md">🇪🇸 Español</a> ·
  <a href="README.en.md">🇺🇸 English</a>
</p>

# Makai AnimThumb — GIFs/WebP animados al pasar el cursor del Dolphin (miniatura)

Thumbcreator de KF6 (`KIO::ThumbnailCreator`) que entrega frames por
`sequenceIndex` (con estado incremental en el worker). Al pasar el cursor
sobre un GIF/WebP animado en la vista de miniaturas del Dolphin, la
miniatura se mueve —
sin abrir el archivo, sin F11.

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

## Instalación rápida (recomendado)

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
`/usr/local/bin/dolphin-makai` y escribe el env persistente de Plasma
(`~/.config/plasma-workspace/env/makai-animthumb.env`) con el `QT_PLUGIN_PATH`.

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
sudo bash -c 'mv /usr/local/bin/dolphin /usr/local/bin/dolphin.real 2>/dev/null || true'
cat > /usr/local/bin/dolphin-makai <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
exec /usr/local/bin/dolphin.real "$@"
EOF
chmod +x /usr/local/bin/dolphin-makai

# env persistente de Plasma
mkdir -p ~/.config/plasma-workspace/env
cat > ~/.config/plasma-workspace/env/makai-animthumb.env <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
EOF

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
  `src/kitemviews/kitemlistwidget.{cpp,h}`,
  `src/kitemviews/kitemmodelrolesupdater.cpp`.
- Hace: destraba el gate de secuencia en cache-hit; parse de delays
  por headers GIF/WebP (sin decodificar en la GUI; tope 64MiB); timer por
  delay real con piso/techo; buffer +20; hold sin perder índice.

## Configuración (solo vale con el patch)

`~/.config/kdeglobals` `[PreviewSettings]`:
- `HoverSequenceInterval` (techo, default Dolphin 700)
- `HoverSequenceMinInterval` (piso, default Makai 33 → hasta ~30fps)

## Pruebas en este repositorio

- `tests/fixtures/delay0.gif` y `frames601.gif` (límites).
- Sin harness compilable en este repo v1: las pruebas de runtime fueron
  con harnesses externos (worker/`PreviewJob`, logs `MAKAI-FPS`/`MAKAI-TEST`)
  y están **fuera** de este paquete. No prometemos prueba vía CMake aquí.

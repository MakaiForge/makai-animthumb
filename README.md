# Makai AnimThumb — Animated GIF/WebP on Dolphin hover (thumbnail)

<p align="center">
  <img src="assets/demo.webp" alt="Dolphin showing five animated GIF/WebP thumbnails changing colors together" width="880">
</p>

<p align="center">
  <b>Animated GIF/WebP thumbnails in Dolphin</b> · C++ · Qt6/KF6 · Linux
</p>

<p align="center">
  <a href="README.md">🇺🇸 English</a> ·
  <a href="README.pt.md">🇧🇷 Português</a> ·
  <a href="README.es.md">🇪🇸 Español</a>
</p>

<p align="center">
  <a href="#install-in-one-command"><img alt="Install: clone and run" src="https://img.shields.io/badge/install-clone%20and%20run-2ea44f?style=for-the-badge&logo=gnubash&logoColor=white"></a>
  <img alt="KDE Plasma | Qt6/KF6" src="https://img.shields.io/badge/KDE%20Plasma%20%7C%20Qt6%2FKF6-1793d1?style=for-the-badge&logo=linux&logoColor=white">
  <img alt="Dolphin 26.08.3" src="https://img.shields.io/badge/Dolphin-26.08.3-1f6feb?style=for-the-badge&logo=kde&logoColor=white">
  <img alt="Free to use" src="https://img.shields.io/badge/free%20to%20use-8a2be2?style=for-the-badge">
</p>

KF6 thumbcreator (`KIO::ThumbnailCreator`) that delivers frames by
`sequenceIndex` (with incremental state in the worker). Hovering over an
animated GIF/WebP in the Dolphin grid makes the thumbnail move —
no opening the file, no F11.

## Install (end user) - no building, straight from the Release

Downloads the ready release with **both plugins together** (`animthumb`
plugin + Dolphin with MAKAI-ALL) and installs to `~/.local` - no build on
your PC. The `systemd --user` service starts with your session and imports
`QT_PLUGIN_PATH` so the `kioworker` finds the plugin. Requires Dolphin
**26.08.3** x86_64 matching the build KF6/Qt6; on mismatch the installer
refuses MAKAI-ALL and falls back to **plugin-only (hover)**.

```bash
TAG=v0.2.0; ARCH=$(uname -m); ASSET=makai-animthumb-$TAG-dolphin26.08.3-$ARCH.tar.gz
curl -fL -O https://github.com/MakaiForge/makai-animthumb/releases/download/$TAG/$ASSET
curl -fL -O https://github.com/MakaiForge/makai-animthumb/releases/download/$TAG/$ASSET.sha256
sha256sum -c $ASSET.sha256
git clone --depth 1 https://github.com/MakaiForge/makai-animthumb.git /tmp/makai-animthumb
bash /tmp/makai-animthumb/instalar-release.sh --tarball ./$ASSET
# then: log out + back in (systemd --user loads the env into the session)
~/.local/bin/dolphin-makai   # everything animates (MAKAI-ALL) | stock dolphin = hover only
```

> Below this section is the **development** repository: building from
> scratch, testing and contributions are welcome (see the end).


## Development - build from scratch (`./install.sh`)

Clone the repository and run the installer:

```bash
git clone https://github.com/MakaiForge/makai-animthumb.git
cd makai-animthumb
./install.sh
```

It detects your distro, builds the plugin + customized Dolphin, and sets up the
persistent Plasma + systemd user env. Log out and log in afterwards, then run
`/usr/local/bin/dolphin-makai`. Details, manual steps and honest limits below.

## What it is / is not

- **It is:** a `kf6/thumbcreator` plugin for Dolphin (animated GIF/WebP in the thumbnail on mouse hover).
- **It also is:** a customized Dolphin (v26.08.3 + patch `makai-hover-animado.patch`) built and installed to `/usr/local` via `install.sh`, with a wrapper `/usr/local/bin/dolphin-makai` that loads `QT_PLUGIN_PATH`.
- **It is not:** video with playback (MP4 remains a slideshow via `ffmpegthumbs`, out of scope); APNG is not declared in the MimeTypes.
- **Without the Dolphin patch:** the plugin animates, but on Dolphin's stock clock (700ms). With the patch: the timer follows the real delay (configurable floor/ceiling).

## What goes to the user's PC

| Path | What it is |
|---|---|
| `/usr/local/lib64/plugins/kf6/thumbcreator/animthumb.so` | plugin (installed via `cmake --install`) |
| `~/.local/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so` | copy of the plugin to the path Qt/Plasma discovers (`install.sh` makes this copy; required without the env) |
| `/usr/local/bin/dolphin.real` | customized Dolphin v26.08.3 (renamed binary from `/usr/local/bin/dolphin`) |
| `/usr/local/bin/dolphin-makai` | wrapper: exports `QT_PLUGIN_PATH` and `LD_LIBRARY_PATH` and runs `dolphin.real` |
| `~/.config/plasma-workspace/env/makai-animthumb.env` | persistent Plasma env (loaded at logout/login) |
| `~/.config/environment.d/90-makai-animthumb.conf` | systemd --user env (loaded at login; applies to menu Dolphin and kioworker) |
| `~/.config/systemd/user/makai-animthumb-env.service` | enabled --user service: reapplies QT_PLUGIN_PATH/LD_LIBRARY_PATH at login (file versioned in systemd/ in repo) |
| `binarios/animthumb.so` | copy of the built plugin |
| `binarios/libdolphinprivate.so.26.08.3` | customized Dolphin lib (dependency) |
| `binarios/dolphin.real` | customized Dolphin binary |

The system Dolphin (`/usr/bin/dolphin`, dnf/apt package) is **not altered**;
to replace it, remove the package manually.

## PROVEN scope (do not extrapolate)

- **Proven:** Fedora 44 / KF6 6.32 / Qt 6.11 / Dolphin 26.08.3, sequential decode
  via `PreviewJob` and the `thumbnail://` worker.
- **Not proven:** other distros/versions (Arch/Ubuntu/Gentoo), older KF6,
  priority vs `imagethumbnail` when co-installed in the same directory,
  Flatpak (Flatpak Dolphin cannot see host plugins).
- **Proven installation:** prefix with `QT_PLUGIN_PATH` pointing to the
  `kf6/thumbcreator` directory (clean discovery). Install to `/usr` without
  that env was **not proven** on this machine — check with the smoke below.

## Honest limits (v1)

- Only `image/gif` and `image/webp`.
- File > 64 MiB: no plugin thumbnail (honest fail, system fallback).
- > 600 frames: wraparound truncated at 600 in the plugin; the patch discards
  delays above 600 (timer falls to the 700ms ceiling — the long loop may be
  cut).
- Delay 0 in GIF: treated as floor in the Dolphin patch; in the pure plugin
  the stock Dolphin clock applies.

## Development - build from scratch (`./install.sh`)

```bash
git clone https://github.com/MakaiForge/makai-animthumb.git
cd makai-animthumb
./install.sh                # detects the distro, installs deps, builds plugin + customized Dolphin, creates persistent env
# Installer language: MAKAI_LANG=pt ./install.sh  (or en)
```

The script detects the package manager (`dnf`/`apt`/`pacman`/`zypper`),
installs the build dependencies, builds the `animthumb` plugin (KF6 thumbcreator),
downloads the Dolphin v26.08.3 source, applies the animated-hover patch, builds and
installs the customized Dolphin to `/usr/local`, creates the
`/usr/local/bin/dolphin-makai` wrapper and writes the persistent Plasma + systemd user env
(`~/.config/plasma-workspace/env/makai-animthumb.env`,
`~/.config/environment.d/90-makai-animthumb.conf` and the
`makai-animthumb-env.service` service) with `QT_PLUGIN_PATH`/`LD_LIBRARY_PATH`.

Then **log out and log in (or restart)** so Plasma loads the env, and
then run: `/usr/local/bin/dolphin-makai`

The system Dolphin (`/usr/bin/dolphin`, dnf/apt package) is **NOT altered**.
To replace it with the customized one: `sudo dnf remove -y dolphin` (breaks
dnf tracking — do it at your own risk).

## Manual step by step (no install.sh)

Dependencies (dnf example): `qt6-qtbase-devel kf6-kio-devel extra-cmake-modules cmake gcc-c++ ninja-build git tar xz curl`.

```bash
# 1) Plugin (repo cmake)
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build -j"$(nproc)"
sudo cmake --install build

# copy of the plugin to the path Qt discovers
mkdir -p ~/.local/lib64/qt6/plugins/kf6/thumbcreator
cp -f /usr/local/lib64/plugins/kf6/thumbcreator/animthumb.so \
     ~/.local/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so

# 2) Dolphin v26.08.3 source
curl -L -o dolphin-26.08.3.tar.xz \
  https://download.kde.org/stable/release-service/26.08.3/src/dolphin-26.08.3.tar.xz
tar -xf dolphin-26.08.3.tar.xz
cd dolphin-26.08.3

# animated hover patch (optional; without it the timer is stock Dolphin, ~700ms)
patch -p1 < ../makai-hover-animado.patch

# build + install the customized Dolphin
cmake -S . -B build-dolphin -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build-dolphin -j"$(nproc)"
sudo cmake --install build-dolphin

# rename the binary and create the wrapper
# WARNING: if dolphin-makai is a symlink to dolphin.real, 'cat >' overwrites the ELF
# and the wrapper loops on itself. Remove the link BEFORE writing.
sudo mv /usr/local/bin/dolphin /usr/local/bin/dolphin.real
sudo rm -f /usr/local/bin/dolphin-makai
sudo tee /usr/local/bin/dolphin-makai >/dev/null <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins:/usr/local/lib64/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
exec /usr/local/bin/dolphin.real "$@"
EOF
sudo chmod +x /usr/local/bin/dolphin-makai

# persistent env: Plasma + systemd user (environment.d) — plugin loads at login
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

# systemd --user service (versioned in this repo under systemd/)
mkdir -p ~/.config/systemd/user
cp -f systemd/makai-animthumb-env.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now makai-animthumb-env.service

# 3) log out and log in (Plasma loads the env), then:
#    /usr/local/bin/dolphin-makai
```

## Manual build

Dependencies: Qt6 (Core/Gui), KF6 KIO + CoreAddons (devel), ECM, CMake, ninja/gcc.

```bash
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build -j"$(nproc)"
sudo cmake --install build
# OR per-user (prefix Qt enumerates, e.g. ~/.local):
# cmake -S . -B build -DCMAKE_INSTALL_PREFIX=$HOME/.local
```

Check discovery **before** blaming the plugin:

```bash
qmake6 -query QT_INSTALL_PLUGINS
# the .so must be in <QT_INSTALL_PLUGINS>/kf6/thumbcreator/
# (or in a user path the kioworker enumerates)
QT_QPA_PLATFORM=offscreen <your dolphin> --version   # minimal smoke
```

Without a path visible to `kioworker`, the static `imagethumbnail` silently wins
(current KF6 behavior, not this plugin's).

## Dolphin patch (experimental, optional)

- **Exact target version:** Dolphin **v26.08.3** (tag `e746d304…`, commit `2fdee20…`).
  `git apply --check` was verified on that tree. Other versions: likely drift
  — recheck the hunks before applying.
- Applies to: `src/kitemviews/kfileitemlistwidget.{cpp,h}`,
  `kfileitemmodelrolesupdater.cpp`, `kitemlistwidget.{cpp,h}`,
  `kfileitemlistview.{cpp,h}`.
- What it does: unlocks the sequence gate on cache-hit; parses delays from
  GIF/WebP headers (no GUI decoding; 64MiB cap); real-delay timer with
  floor/ceiling; +20 buffer; hold without losing the index.
- **Animate all visible:** with the folder focused/clicked (or right after
  navigating to it with the window active), every visible GIF/WebP plays
  together — sequential preload (the updater supports 1 job at a time) and
  simultaneous playback from the already-loaded pixmaps. Icons view only,
  max 12 items, 360-frame total budget; stops on scroll, focus loss or
  folder/model change. Proven live: `MAKAI-ALL playing=5 de 5` on a folder
  with 4 GIFs + 1 WebP (build 26.08.3, logs under `org.kde.dolphin=true`).

## Configuration (only applies with the patch)

`~/.config/kdeglobals` `[PreviewSettings]`:
- `HoverSequenceInterval` (ceiling, Dolphin default 700)
- `HoverSequenceMinInterval` (floor, Makai default 33 → up to ~30fps)
- `HoverSequenceAllOnFocus` (default `true`; `false` disables "animate all
  visible" on focus/click, keeping individual hover)

## Tests in this repository

- `tests/fixtures/delay0.gif` and `frames601.gif` (limits).
- No buildable harness in this v1 repo: runtime proofs were done with
  external harnesses (worker/`PreviewJob`, `MAKAI-FPS`/`MAKAI-TEST` logs)
  and are **outside** this package. We don't promise CMake tests here.

## Develop / contribute

Development repository: build from scratch with `./install.sh` (manual build below), run the fixtures in `tests/`, and feel free to open PRs or new releases - per-version Dolphin/KF6 build fixes and new per-matrix release tarballs are welcome. Publishing guide: `PUBLICAR.md`.

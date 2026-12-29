<p align="center">
  <a href="README.md">🇧🇷 Português</a> ·
  <a href="README.es.md">🇪🇸 Español</a> ·
  <a href="README.en.md">🇺🇸 English</a>
</p>

# Makai AnimThumb — Animated GIF/WebP on Dolphin hover (thumbnail)

KF6 thumbcreator (`KIO::ThumbnailCreator`) that delivers frames by
`sequenceIndex` (with incremental state in the worker). Hovering over an
animated GIF/WebP in the Dolphin grid makes the thumbnail move —
no opening the file, no F11.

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
`/usr/local/bin/dolphin-makai` wrapper and writes the persistent Plasma env
(`~/.config/plasma-workspace/env/makai-animthumb.env`) with the `QT_PLUGIN_PATH`.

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
sudo bash -c 'mv /usr/local/bin/dolphin /usr/local/bin/dolphin.real 2>/dev/null || true'
cat > /usr/local/bin/dolphin-makai <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
exec /usr/local/bin/dolphin.real "$@"
EOF
chmod +x /usr/local/bin/dolphin-makai

# persistent Plasma env
mkdir -p ~/.config/plasma-workspace/env
cat > ~/.config/plasma-workspace/env/makai-animthumb.env <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
EOF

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
  `kfileitemmodelrolesupdater.cpp`, `kitemlistwidget.{cpp,h}`.
- What it does: unlocks the sequence gate on cache-hit; parses delays from
  GIF/WebP headers (no GUI decoding; 64MiB cap); real-delay timer with
  floor/ceiling; +20 buffer; hold without losing the index.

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

#!/usr/bin/env bash
# Makai AnimThumb — instalador (detecta a distro, instala dependências, compila e instala o plugin)
# Makai AnimThumb — installer (detects your distro, installs deps, builds and installs the plugin)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${BUILD_DIR:-$SCRIPT_DIR/build}"
PREFIX="${PREFIX:-}"
BUILD_TYPE="${CMAKE_BUILD_TYPE:-Release}"
SUDO=""
[ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1 && SUDO=sudo

# i18n: MAKAI_LANG=pt|en (auto: detecta via LANG/LC_ALL)
LANG_SEL="${MAKAI_LANG:-}"
if [ -z "$LANG_SEL" ]; then
  case "${LC_ALL:-${LANG:-}}" in pt_*|pt-*|*PT*) LANG_SEL=pt ;; *) LANG_SEL=en ;; esac
fi

t() {
  if [ "$LANG_SEL" = "pt" ]; then printf '%s' "$1"; else printf '%s' "$2"; fi
}

# Arrays de pacotes por gerenciador (não usar variáveis com nome de distro no corpo —
# o próprio /etc/os-release contém essas strings; não é problema, só clareza)
PM_DNF="qt6-qtbase-devel kf6-kio-devel extra-cmake-modules cmake gcc-c++ ninja-build"
PM_APT="qt6-base-dev libkf6kio-dev extra-cmake-modules cmake g++ ninja-build"
PM_PACMAN="qt6-base kio extra-cmake-modules cmake gcc ninja"
PM_ZYPPER="qt6-base-devel kio-devel extra-cmake-modules cmake gcc-c++ ninja"

detect_pm() {
  if command -v dnf >/dev/null 2>&1; then echo dnf
  elif command -v apt-get >/dev/null 2>&1; then echo apt
  elif command -v pacman >/dev/null 2>&1; then echo pacman
  elif command -v zypper >/dev/null 2>&1; then echo zypper
  else echo ""
  fi
}

install_deps() {
  local pm="$1"
  case "$pm" in
    dnf)    $SUDO dnf install -y $PM_DNF ;;
    apt)    $SUDO apt-get update && $SUDO apt-get install -y $PM_APT ;;
    pacman) $SUDO pacman -S --needed --noconfirm $PM_PACMAN ;;
    zypper) $SUDO zypper install -y $PM_ZYPPER ;;
    *) echo "$(t 'Gerenciador de pacotes não reconhecido. Instale manualmente: Qt6 (Core/Gui), KF6 KIO+CoreAddons (devel), ECM, CMake, ninja, g++.' 'Unrecognized package manager. Install manually: Qt6 (Core/Gui), KF6 KIO+CoreAddons (devel), ECM, CMake, ninja, g++.')"; exit 1 ;;
  esac
}

plugin_dir_system() {
  if command -v qmake6 >/dev/null 2>&1; then
    local d; d="$(qmake6 -query QT_INSTALL_PLUGINS 2>/dev/null || true)"
    [ -n "$d" ] && { echo "$d/kf6/thumbcreator"; return; }
  fi
  if [ -d /usr/lib64/qt6/plugins/kf6/thumbcreator ]; then echo /usr/lib64/qt6/plugins/kf6/thumbcreator; return; fi
  if [ -d /usr/lib/qt6/plugins/kf6/thumbcreator ]; then echo /usr/lib/qt6/plugins/kf6/thumbcreator; return; fi
  if [ -d /usr/lib64/plugins/kf6/thumbcreator ]; then echo /usr/lib64/plugins/kf6/thumbcreator; return; fi
  echo ""
}

echo "=================================================="
echo "  Makai AnimThumb"
if [ "$LANG_SEL" = "pt" ]; then
  echo "  Plugin KF6 para GIF/WebP animados no hover do Dolphin"
else
  echo "  KF6 plugin for animated GIF/WebP on Dolphin hover"
fi
echo "  Idioma/Language: $LANG_SEL  (MAKAI_LANG=pt|en para trocar)"
echo "=================================================="

# 1) Detectar distro + dependências
PM="$(detect_pm)"
echo "[1/5] $(t "Distro detectada" "Detected distro"): ${PM:-$(t 'desconhecida' 'unknown')}"
echo "[1/5] $(t 'Instalando dependências de build…' 'Installing build dependencies…')"
install_deps "$PM"

# 2) Prefixo: /usr/local se não forçado
if [ -z "$PREFIX" ]; then PREFIX=/usr/local; fi
echo "[2/5] $(t "Prefixo de instalação" "Install prefix"): $PREFIX"

# 3) Build
echo "[3/5] $(t 'Compilando…' 'Building…')"
cmake -S "$SCRIPT_DIR" -B "$BUILD_DIR" -G Ninja \
      -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
      -DCMAKE_INSTALL_PREFIX="$PREFIX"
cmake --build "$BUILD_DIR" -j"$(nproc 2>/dev/null || echo 2)"

# 4) Instalar (precisa de sudo se o prefixo não for do usuário)
echo "[4/5] $(t 'Instalando o plugin…' 'Installing the plugin…')"
if [ -w "$PREFIX" ] || [ "$(id -u)" -eq 0 ]; then
  cmake --install "$BUILD_DIR"
else
  $SUDO cmake --install "$BUILD_DIR"
fi

# 5) Verificar descoberta pelo Qt
echo "[5/5] $(t 'Verificando descoberta…' 'Verifying discovery…')"
SYS_DIR="$(plugin_dir_system)"
LOCAL_DIR="$HOME/.local/lib/qt6/plugins/kf6/thumbcreator"
FOUND=""
[ -n "$SYS_DIR" ] && [ -f "$SYS_DIR/animthumb.so" ] && FOUND="$SYS_DIR/animthumb.so"
[ -z "$FOUND" ] && [ -f "$LOCAL_DIR/animthumb.so" ] && FOUND="$LOCAL_DIR/animthumb.so"
[ -z "$FOUND" ] && [ -f "$PREFIX/lib/qt6/plugins/kf6/thumbcreator/animthumb.so" ] && FOUND="$PREFIX/lib/qt6/plugins/kf6/thumbcreator/animthumb.so"
[ -z "$FOUND" ] && [ -f "$PREFIX/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so" ] && FOUND="$PREFIX/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so"

if [ -n "$FOUND" ]; then
  echo "  ✅ $(t 'Plugin encontrado em' 'Plugin found at'): $FOUND"
else
  echo "  ⚠️  $(t 'Plugin compilado, mas não localizado nos diretórios padrão do Qt. Ele está em' 'Plugin built, but not found in the standard Qt plugin dirs. It is at'): $BUILD_DIR"
  echo "     $(t 'Se o Dolphin não animar, defina QT_PLUGIN_PATH apontando para a pasta kf6/thumbcreator (veja o README).' 'If Dolphin does not animate, set QT_PLUGIN_PATH to the kf6/thumbcreator folder (see README).')"
fi

echo ""
echo "=================================================="
if [ "$LANG_SEL" = "pt" ]; then
  echo "  Pronto! Reinicie o Dolphin e passe o mouse sobre um GIF/WebP."
  echo "  Dica: apague ~/.cache/thumbnails para forçar miniaturas novas."
else
  echo "  Done! Restart Dolphin and hover over a GIF/WebP."
  echo "  Tip: clear ~/.cache/thumbnails to force fresh thumbnails."
fi
echo "=================================================="

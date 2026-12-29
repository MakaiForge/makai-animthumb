#!/usr/bin/env bash
#===============================================================================
# Makai AnimThumb — instalador completo (plugin + Dolphin customizado + env)
# Makai AnimThumb — full installer (plugin + custom Dolphin + persistent env)
#
# O que faz:
#   1. Detecta a distro e instala dependências de build
#   2. Compila e instala o plugin animthumb (KF6 thumbcreator, GIF/WebP)
#   3. Baixa o fonte do Dolphin v26.08.3, aplica o patch do hover animado
#   4. Compila e instala o Dolphin customizado em /usr/local
#   5. Gera env persistente Plasma + systemd user (environment.d + service) p/ descoberta
#   6. Cria o wrapper /usr/local/bin/dolphin-makai
#
# Resultado: GIFs e WebP animam na miniatura do Dolphin ao passar o mouse.
#===============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${BUILD_DIR:-$SCRIPT_DIR/build}"
DOLPHIN_BUILD_DIR="${DOLPHIN_BUILD_DIR:-$SCRIPT_DIR/build-dolphin}"
PREFIX="${PREFIX:-/usr/local}"
BUILD_TYPE="${CMAKE_BUILD_TYPE:-Release}"
SUDO=""
[ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1 && SUDO=sudo

# ---------------------------- i18n (pt/en) ----------------------------
LANG_SEL="${MAKAI_LANG:-}"
if [ -z "$LANG_SEL" ]; then
  case "${LC_ALL:-${LANG:-}}" in pt_*|pt-*|*PT*) LANG_SEL=pt ;; *) LANG_SEL=en ;; esac
fi

t() {
  if [ "$LANG_SEL" = "pt" ]; then printf '%s' "$1"; else printf '%s' "$2"; fi
}

# ---------------------------- pacotes por gerenciador ----------------------------
PM_DNF="qt6-qtbase-devel kf6-kio-devel extra-cmake-modules cmake gcc-c++ ninja-build git tar xz curl"
PM_APT="qt6-base-dev libkf6kio-dev extra-cmake-modules cmake g++ ninja-build git tar xz-utils curl"
PM_PACMAN="qt6-base kio extra-cmake-modules cmake gcc ninja git tar xz curl"
PM_ZYPPER="qt6-base-devel kio-devel extra-cmake-modules cmake gcc-c++ ninja git tar xz curl"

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
    *) echo "$(t 'Gerenciador de pacotes não reconhecido. Instale manualmente: Qt6 Core/Gui, KF6 KIO+CoreAddons (devel), ECM, CMake, ninja, g++, git, tar, xz.' 'Unrecognized package manager. Install manually: Qt6 Core/Gui, KF6 KIO+CoreAddons (devel), ECM, CMake, ninja, g++, git, tar, xz.')"; exit 1 ;;
  esac
}

# ---------------------------- caminhos ----------------------------
PLUGIN_SRC_DIR="$SCRIPT_DIR/src"
PLUGIN_JSON="$PLUGIN_SRC_DIR/animthumb.json"
DOLPHIN_PATCH="$SCRIPT_DIR/makai-hover-animado.patch"
DOLPHIN_TARBALL="dolphin-26.08.3.tar.xz"
DOLPHIN_URL="https://download.kde.org/stable/release-service/26.08.3/src/dolphin-26.08.3.tar.xz"
DOLPHIN_SRC_DIR="$SCRIPT_DIR/dolphin-src"
DOLPHIN_INSTALL_PREFIX="$PREFIX"

# ---------------------------- helpers ----------------------------
log()  { echo "[makai] $*"; }
err()  { echo "[makai ERRO] $*" >&2; }

have_qt_plugin_path() {
  tr '\0' '\n' < /proc/self/environ 2>/dev/null | grep -q '^QT_PLUGIN_PATH=' || true
}

# ==============================================================================
# PASSO 0 — banner
# ==============================================================================
echo "============================================================"
echo "  Makai AnimThumb — instalação completa"
echo "  KF6 plugin para GIF/WebP animados no hover do Dolphin"
echo "  + Dolphin customizado com patch de hover animado"
echo "============================================================"
log "Idioma/Language: $LANG_SEL  (MAKAI_LANG=pt|en para trocar)"
log "Prefixo: $PREFIX"

# ==============================================================================
# PASSO 1 — dependências
# ==============================================================================
PM="$(detect_pm)"
echo "[1/6] $(t 'Detectando gerenciador de pacotes' 'Detecting package manager'): ${PM:-$(t 'desconhecido' 'unknown')}"
echo "[1/6] $(t 'Instalando dependências de build…' 'Installing build dependencies…')"
install_deps "$PM"

# ==============================================================================
# PASSO 2 — compilar e instalar o plugin animthumb
# ==============================================================================
echo "[2/6] $(t 'Compilando o plugin animthumb…' 'Building animthumb plugin…')"
cmake -S "$SCRIPT_DIR" -B "$BUILD_DIR" -G Ninja \
      -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
      -DCMAKE_INSTALL_PREFIX="$PREFIX"
cmake --build "$BUILD_DIR" -j"$(nproc 2>/dev/null || echo 2)"

echo "[2/6] $(t 'Instalando o plugin…' 'Installing plugin…')"
if [ -w "$PREFIX" ] || [ "$(id -u)" -eq 0 ]; then
  cmake --install "$BUILD_DIR"
else
  $SUDO cmake --install "$BUILD_DIR"
fi

# Garantir que o .so esteja também em ~/.local (caminho descoberto pelo Qt no usuário)
USER_PLUGIN_DIR="$HOME/.local/lib64/qt6/plugins/kf6/thumbcreator"
mkdir -p "$USER_PLUGIN_DIR"
if [ -f "$PREFIX/lib64/plugins/kf6/thumbcreator/animthumb.so" ]; then
  cp -f "$PREFIX/lib64/plugins/kf6/thumbcreator/animthumb.so" "$USER_PLUGIN_DIR/animthumb.so"
elif [ -f "$PREFIX/lib/plugins/kf6/thumbcreator/animthumb.so" ]; then
  cp -f "$PREFIX/lib/plugins/kf6/thumbcreator/animthumb.so" "$USER_PLUGIN_DIR/animthumb.so"
elif [ -f "$BUILD_DIR/bin/kf6/thumbcreator/animthumb.so" ]; then
  cp -f "$BUILD_DIR/bin/kf6/thumbcreator/animthumb.so" "$USER_PLUGIN_DIR/animthumb.so"
fi
chmod +x "$USER_PLUGIN_DIR/animthumb.so" 2>/dev/null || true
log "Plugin instalado em: $USER_PLUGIN_DIR/animthumb.so"

# ==============================================================================
# PASSO 3 — baixar fonte do Dolphin, aplicar patch, compilar, instalar
# ==============================================================================
echo "[3/6] $(t 'Baixando fonte do Dolphin v26.08.3…' 'Downloading Dolphin v26.08.3 source…')"
if [ ! -f "$SCRIPT_DIR/$DOLPHIN_TARBALL" ]; then
  curl -L -o "$SCRIPT_DIR/$DOLPHIN_TARBALL.part" "$DOLPHIN_URL"
  mv "$SCRIPT_DIR/$DOLPHIN_TARBALL.part" "$SCRIPT_DIR/$DOLPHIN_TARBALL"
fi

if [ ! -d "$DOLPHIN_SRC_DIR" ]; then
  tar -xf "$SCRIPT_DIR/$DOLPHIN_TARBALL" -C "$SCRIPT_DIR"
  mv "$SCRIPT_DIR/dolphin-26.08.3" "$DOLPHIN_SRC_DIR"
fi

echo "[3/6] $(t 'Aplicando patch do hover animado…' 'Applying hover animation patch…')"
if [ -f "$DOLPHIN_PATCH" ]; then
  if (cd "$DOLPHIN_SRC_DIR" && patch -p1 < "$DOLPHIN_PATCH"); then
    log "Patch do hover aplicado."
  else
    err "Patch do hover NÃO aplicado — Dolphin será instalado SEM o patch (timer padrão do Dolphin, ~700ms)."
  fi
else
  err "Patch não encontrado em $DOLPHIN_PATCH — o Dolphin será instalado SEM o patch de hover."
fi

echo "[3/6] $(t 'Compilando o Dolphin customizado…' 'Building custom Dolphin…')"
cmake -S "$DOLPHIN_SRC_DIR" -B "$DOLPHIN_BUILD_DIR" -G Ninja \
      -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
      -DCMAKE_INSTALL_PREFIX="$DOLPHIN_INSTALL_PREFIX"
cmake --build "$DOLPHIN_BUILD_DIR" -j"$(nproc 2>/dev/null || echo 2)"

echo "[3/6] $(t 'Instalando o Dolphin customizado…' 'Installing custom Dolphin…')"
if [ -w "$PREFIX" ] || [ "$(id -u)" -eq 0 ]; then
  cmake --install "$DOLPHIN_BUILD_DIR"
else
  $SUDO cmake --install "$DOLPHIN_BUILD_DIR"
fi

# Renomear o binário original para .real e criar wrapper com env
# CUIDADO: dolphin-makai NUNCA pode ser symlink p/ dolphin.real.
# 'cat > symlink' segue o link e sobrescreve o ELF -> wrapper exec nele mesmo (loop).
# Por isso: rm -f do wrapper ANTES de escrever, e escrita via tee (sudo se preciso).
DOLPHIN_BIN="$PREFIX/bin/dolphin"
DOLPHIN_REAL="$PREFIX/bin/dolphin.real"
WRAPPER="$PREFIX/bin/dolphin-makai"
run_prefix() { if [ -w "$PREFIX" ] || [ "$(id -u)" -eq 0 ]; then "$@"; else $SUDO "$@"; fi; }
if [ -f "$DOLPHIN_BIN" ] && [ ! -L "$DOLPHIN_BIN" ]; then
  run_prefix mv -f "$DOLPHIN_BIN" "$DOLPHIN_REAL"
fi
if [ ! -f "$DOLPHIN_REAL" ] || head -c 2 "$DOLPHIN_REAL" 2>/dev/null | grep -q '^#!'; then
  err "dolphin.real ausente/corrompido (virou script?) — restaure binarios/dolphin.real ou reinstale."
fi
run_prefix rm -f "$WRAPPER"
run_prefix tee "$WRAPPER" >/dev/null <<ENVEOF
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins:$PREFIX/lib64/plugins"
export LD_LIBRARY_PATH="$PREFIX/lib64:$HOME/.local/lib64"
exec "$PREFIX/bin/dolphin.real" "\$@"
ENVEOF
run_prefix chmod +x "$WRAPPER"
log "Wrapper criado em: $WRAPPER"

# ==============================================================================
# PASSO 4 — env persistente do Plasma (QT_PLUGIN_PATH)
# ==============================================================================
echo "[4/6] $(t 'Configurando env persistente (Plasma + systemd user)…' 'Setting up persistent env (Plasma + systemd user)…')"
QT_PLUGIN_PATH_VALUE="$HOME/.local/lib64/qt6/plugins:$PREFIX/lib64/plugins"
LD_LIBRARY_PATH_VALUE="$PREFIX/lib64:$HOME/.local/lib64"
# 4a) Plasma (login grafico KDE)
PLASMA_ENV_DIR="$HOME/.config/plasma-workspace/env"
mkdir -p "$PLASMA_ENV_DIR"
cat > "$PLASMA_ENV_DIR/makai-animthumb.env" <<ENVEOF
#!/bin/bash
export QT_PLUGIN_PATH="$QT_PLUGIN_PATH_VALUE"
export LD_LIBRARY_PATH="$LD_LIBRARY_PATH_VALUE"
ENVEOF
chmod +x "$PLASMA_ENV_DIR/makai-animthumb.env"
log "Env Plasma: $PLASMA_ENV_DIR/makai-animthumb.env"
# 4b) systemd --user (environment.d) — carregado no login, vale p/ Dolphin aberto
#     pelo menu/atalho e p/ os kioworker thumbnail spawned pelo KIO. E o
#     mecanismo que faz o plugin "subir junto com o sistema" sem depender do wrapper.
mkdir -p "$HOME/.config/environment.d"
cat > "$HOME/.config/environment.d/90-makai-animthumb.conf" <<ENVEOF
QT_PLUGIN_PATH=$QT_PLUGIN_PATH_VALUE
LD_LIBRARY_PATH=$LD_LIBRARY_PATH_VALUE
ENVEOF
log "Env systemd user: ~/.config/environment.d/90-makai-animthumb.conf"
# 4c) Aplica ja na sessao atual (processos novos ja nascem com o env; sem relogin)
if command -v systemctl >/dev/null 2>&1; then
  QT_PLUGIN_PATH="$QT_PLUGIN_PATH_VALUE" LD_LIBRARY_PATH="$LD_LIBRARY_PATH_VALUE" \
    systemctl --user import-environment QT_PLUGIN_PATH LD_LIBRARY_PATH 2>/dev/null || true
  command -v dbus-update-activation-environment >/dev/null 2>&1 && \
    dbus-update-activation-environment QT_PLUGIN_PATH LD_LIBRARY_PATH 2>/dev/null || true
  export QT_PLUGIN_PATH="$QT_PLUGIN_PATH_VALUE" LD_LIBRARY_PATH="$LD_LIBRARY_PATH_VALUE"
fi
# 4d) Unit systemd --user versionada no repo (systemd/), habilitada p/ subir no login
if [ -f "$SCRIPT_DIR/systemd/makai-animthumb-env.service" ]; then
  mkdir -p "$HOME/.config/systemd/user"
  cp -f "$SCRIPT_DIR/systemd/makai-animthumb-env.service" "$HOME/.config/systemd/user/makai-animthumb-env.service"
  systemctl --user daemon-reload 2>/dev/null || true
  systemctl --user enable --now makai-animthumb-env.service 2>/dev/null || true
  log "Service habilitado: makai-animthumb-env.service (systemctl --user status makai-animthumb-env)"
fi
log "Env gravado em: $PLASMA_ENV_DIR/makai-animthumb.env"

# ==============================================================================
# PASSO 5 — verificação
# ==============================================================================
echo "[5/6] $(t 'Verificando instalação…' 'Verifying installation…')"
echo "  Plugin: $USER_PLUGIN_DIR/animthumb.so"
[ -f "$USER_PLUGIN_DIR/animthumb.so" ] && echo "  ✅ $(t 'plugin presente' 'plugin present')" || echo "  ❌ $(t 'plugin AUSENTE' 'plugin MISSING')"
[ -f "$PREFIX/bin/dolphin.real" ] && echo "  ✅ Dolphin customizado instalado" || echo "  ⚠️  Dolphin customizado não encontrado em $PREFIX/bin"
[ -f "$PREFIX/bin/dolphin-makai" ] && echo "  ✅ Wrapper dolphin-makai criado" || echo "  ⚠️  Wrapper não encontrado"
[ -L "$PREFIX/bin/dolphin-makai" ] && echo "  ❌ dolphin-makai e SYMLINK (risco loop) — recrie sem link" || true
if [ -f "$PREFIX/bin/dolphin.real" ] && head -c 2 "$PREFIX/bin/dolphin.real" 2>/dev/null | grep -q '^#!'; then
  echo "  ❌ dolphin.real virou script (wrapper sobrescreveu o ELF) — restaure binarios/dolphin.real"
else
  echo "  ✅ dolphin.real ok (ELF)"
fi
[ -f "$HOME/.config/environment.d/90-makai-animthumb.conf" ] && echo "  ✅ systemd user env (environment.d)" || echo "  ❌ environment.d ausente"
[ -f "$HOME/.config/systemd/user/makai-animthumb-env.service" ] && echo "  ✅ systemd user service instalado" || echo "  ⚠️  systemd user service nao instalado"

# ==============================================================================
# PASSO 6 — instruções finais
# ==============================================================================
echo ""
echo "============================================================"
if [ "$LANG_SEL" = "pt" ]; then
  echo "  Pronto! Para usar o Dolphin com GIFs animados:"
  echo "    1. Feche o Dolphin aberto e reabra com dolphin-makai (sem relogin) — ou relogue p/ o systemd user carregar o env."
  echo "    2. Rode: /usr/local/bin/dolphin-makai"
  echo "    3. Abra uma pasta com GIF/WebP e passe o mouse sobre a miniatura."
  echo ""
  echo "  O Dolphin do sistema (/usr/bin/dolphin) NÃO foi alterado."
  echo "  Para substituí-lo: sudo dnf remove -y dolphin  (quebra o rastreio do dnf)."
else
  echo "  Done! To use Dolphin with animated GIFs:"
  echo "    1. Log out and log in (or reboot) — Plasma loads QT_PLUGIN_PATH."
  echo "    2. Run: /usr/local/bin/dolphin-makai"
  echo "    3. Open a folder with GIF/WebP and hover over the thumbnail."
  echo ""
  echo "  The system Dolphin (/usr/bin/dolphin) was NOT modified."
  echo "  To replace it: sudo dnf remove -y dolphin  (breaks dnf tracking)."
fi
echo "============================================================"

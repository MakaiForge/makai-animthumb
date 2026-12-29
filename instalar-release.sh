#!/usr/bin/env bash
# Makai AnimThumb - instalador via Release (sem compilar na maquina do usuario)
# Uso:
#   bash instalar-release.sh --tag v0.2.0 [--plugin-only] [--dry-run]
#   bash instalar-release.sh --tarball dist/xx.tar.gz [--dry-run]
#   bash instalar-release.sh --from-dir <dir-extraido> [--plugin-only]
# O que faz: baixa (se preciso), confere sha256 quando houver, detecta a
# versao do Dolphin, recusa MAKAI-ALL se bater errado (cai p/ plugin-only),
# instala em ~/.local, cria wrapper dolphin-makai e o servico systemd --user
# que importa QT_PLUGIN_PATH na sessao (p/ o kioworker via D-Bus achar o plugin).
# Nao compila nada. Compilar continua no install.sh (dev/build).
set -euo pipefail
REPO="${MAKAI_REPO:-MakaiForge/makai-animthumb}"
TAG=""; TARBALL=""; FROMDIR=""; PLUGIN_ONLY=0; DRY=0
while [ $# -gt 0 ]; do case "$1" in
  --tag) TAG="$2"; shift 2;; --tarball) TARBALL="$2"; shift 2;;
  --from-dir) FROMDIR="$2"; shift 2;; --plugin-only) PLUGIN_ONLY=1; shift;;
  --dry-run) DRY=1; shift;; -h|--help) sed -n '2,14p' "$0"; exit 0;;
  *) echo "ERRO: opcao desconhecida: $1" >&2; exit 2;; esac; done
run(){ if [ "$DRY" = 1 ]; then echo "[dry-run] $*"; else echo "[makai] $*"; "$@"; fi; }
TMP=""; cleanup(){ [ -n "$TMP" ] && rm -rf "$TMP"; }; trap cleanup EXIT
if [ -z "$FROMDIR" ]; then
  TMP="$(mktemp -d)"
  if [ -z "$TARBALL" ]; then
    [ -n "$TAG" ] || { echo "ERRO: use --tag, --tarball ou --from-dir" >&2; exit 2; }
    ASSET="makai-animthumb-${TAG}-dolphin26.08.3-$(uname -m).tar.gz"
    TARBALL="$TMP/$ASSET"
    run curl -fL -o "$TARBALL" "https://github.com/$REPO/releases/download/$TAG/$ASSET"
    if [ "$DRY" = 0 ] && curl -fsL -o "$TARBALL.sha256" "https://github.com/$REPO/releases/download/$TAG/$ASSET.sha256" 2>/dev/null; then
      (cd "$TMP" && sha256sum -c "$ASSET.sha256")
    else echo "[makai] sem .sha256 disponivel - seguindo sem conferir"; fi
  fi
  tar -xzf "$TARBALL" -C "$TMP"  # extrai em TMP mesmo em --dry-run
  FROMDIR="$(find "$TMP" -name manifest.txt -exec dirname {} \; | head -1)"
fi
[ -n "$FROMDIR" ] && [ -f "$FROMDIR/manifest.txt" ] || { echo "ERRO: manifest.txt nao encontrado em: ${FROMDIR:-?}" >&2; exit 1; }
getv(){ grep "^$1=" "$FROMDIR/manifest.txt" | cut -d= -f2-; }
WANT_DOLPHIN="$(getv dolphin)"; WANT_ARCH="$(getv arch)"
[ "$(uname -m)" = "$WANT_ARCH" ] || { echo "ERRO: arch $(uname -m) != release $WANT_ARCH" >&2; exit 1; }
HAVE_DOLPHIN=""; command -v dolphin >/dev/null && HAVE_DOLPHIN="$(dolphin --version 2>/dev/null | awk 'NR==1{print $NF}')"
echo "[makai] Dolphin instalado: ${HAVE_DOLPHIN:-nenhum} | release p/: $WANT_DOLPHIN"
FULL=1
if [ "$PLUGIN_ONLY" = 1 ] || [ "$HAVE_DOLPHIN" != "$WANT_DOLPHIN" ]; then FULL=0;
  echo "[makai] AVISO: MAKAI-ALL exige Dolphin $WANT_DOLPHIN exato - instalando so o plugin (hover)."; fi
PLUGDIR="$HOME/.local/lib64/qt6/plugins/kf6/thumbcreator"
run mkdir -p "$PLUGDIR"
run cp -f "$FROMDIR/plugins/kf6/thumbcreator/animthumb.so" "$PLUGDIR/animthumb.so"
SD="$HOME/.config/systemd/user"; run mkdir -p "$SD"
run cp -f "$FROMDIR/systemd/makai-animthumb-env.service" "$SD/makai-animthumb-env.service"
if [ "$FULL" = 1 ]; then
  DEST="$HOME/.local/makai-animthumb"
  run mkdir -p "$DEST/lib64" "$HOME/.local/bin"
  run cp -a "$FROMDIR/bin/dolphin" "$DEST/dolphin"
  run cp -a "$FROMDIR/lib64/libdolphinprivate.so.$WANT_DOLPHIN" "$DEST/lib64/"
  if [ "$DRY" = 0 ]; then mkdir -p "$HOME/.local/bin"; printf '#!/bin/bash\nexport LD_LIBRARY_PATH="%s/lib64:${LD_LIBRARY_PATH:-}"\nexec "%s/dolphin" "$@"\n' "$DEST" "$DEST" > "$HOME/.local/bin/dolphin-makai"; chmod +x "$HOME/.local/bin/dolphin-makai"; else echo "[dry-run] wrapper ~/.local/bin/dolphin-makai"; fi
  echo "[makai] MAKAI-ALL: ~/.local/bin/dolphin-makai"
else echo "[makai] Plugin-only: hover nativo do Dolphin da distro."; fi
run systemctl --user daemon-reload
run systemctl --user enable --now makai-animthumb-env.service
echo "[makai] DBUS/kio: reinicie a sessao (logout/login) p/ o kioworker herdar QT_PLUGIN_PATH."
echo "[makai] OK. Desinstalar: ./uninstall.sh (se presente) ou remova os arquivos acima."

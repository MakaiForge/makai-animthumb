#!/usr/bin/env bash
# Empacota release (binarios ja compilados) p/ GitHub Releases.
# Uso: scripts/package-release.sh <tag ex: v0.2.0> [dolphin-ver ex: 26.08.3]
# Saida: dist/makai-animthumb-<tag>-dolphin<ver>-<arch>.tar.gz + .sha256 + manifest.txt
set -euo pipefail
TAG="${1:?uso: package-release.sh <tag> [dolphin-ver]}"
DVER="${2:-26.08.3}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="$(uname -m)"
NAME="makai-animthumb-${TAG}-dolphin${DVER}-${ARCH}"
DIST="$ROOT/dist"; STAGE="$DIST/stage-$NAME"
PKG="$DIST/$NAME.tar.gz"
for f in binarios/animthumb.so "binarios/libdolphinprivate.so.$DVER" binarios/dolphin.real; do
  [ -f "$ROOT/$f" ] || { echo "ERRO: falta $ROOT/$f (compile antes: ./install.sh ou cmake)" >&2; exit 1; }
done
rm -rf "$STAGE"; mkdir -p "$STAGE/bin" "$STAGE/lib64" "$STAGE/plugins/kf6/thumbcreator" "$STAGE/systemd"
cp -a "$ROOT/binarios/dolphin.real" "$STAGE/bin/dolphin"
cp -a "$ROOT/binarios/libdolphinprivate.so.$DVER" "$STAGE/lib64/"
cp -a "$ROOT/binarios/animthumb.so" "$STAGE/plugins/kf6/thumbcreator/"
cp -a "$ROOT/systemd/makai-animthumb-env.service" "$STAGE/systemd/"
cat > "$STAGE/manifest.txt" <<EOF
name=makai-animthumb
tag=$TAG
dolphin=$DVER
arch=$ARCH
plugin_path=plugins/kf6/thumbcreator/animthumb.so
dolphin_bin=bin/dolphin
libdolphinprivate=lib64/libdolphinprivate.so.$DVER
requires=KF6/Qt6 sonames da maquina de build; dolphin exato $DVER p/ MAKAI-ALL
fallback=plugin-only (hover) se versao do Dolphin nao bater
EOF
chmod +x "$STAGE/bin/dolphin"
mkdir -p "$DIST"
tar -czf "$PKG" -C "$DIST" "stage-$NAME"
rm -rf "$STAGE"
(cd "$DIST" && sha256sum "$(basename "$PKG")" > "$(basename "$PKG").sha256")
echo "OK: $PKG"; cat "$PKG.sha256"; ls -lh "$PKG"

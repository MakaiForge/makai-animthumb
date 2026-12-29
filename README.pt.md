# Makai AnimThumb — GIF/WebP animados no hover do Dolphin (miniatura)

<p align="center">
  <img src="assets/demo.webp" alt="Dolphin mostrando cinco miniaturas GIF/WebP animadas trocando de cor juntas" width="880">
</p>

<p align="center">
  <b>Miniaturas GIF/WebP animadas no Dolphin</b> · C++ · Qt6/KF6 · Linux
</p>

<p align="center">
  <a href="README.md">🇺🇸 English</a> ·
  <a href="README.pt.md">🇧🇷 Português</a> ·
  <a href="README.es.md">🇪🇸 Español</a>
</p>

<p align="center">
  <a href="#instalar-em-um-comando"><img alt="Instalar: clone e execute" src="https://img.shields.io/badge/instalar-clone%20e%20executar-2ea44f?style=for-the-badge&logo=gnubash&logoColor=white"></a>
  <img alt="KDE Plasma | Qt6/KF6" src="https://img.shields.io/badge/KDE%20Plasma%20%7C%20Qt6%2FKF6-1793d1?style=for-the-badge&logo=linux&logoColor=white">
  <img alt="Dolphin 26.08.3" src="https://img.shields.io/badge/Dolphin-26.08.3-1f6feb?style=for-the-badge&logo=kde&logoColor=white">
  <img alt="Uso livre" src="https://img.shields.io/badge/uso%20livre-8a2be2?style=for-the-badge">
</p>

Thumbcreator do KF6 (`KIO::ThumbnailCreator`) que entrega frames por
`sequenceIndex` (com estado incremental no worker). Ao passar o mouse
sobre GIF/WebP animado na grade do Dolphin, a miniatura se move —
sem abrir o arquivo, sem F11.

## Instalar (usuario final) - sem compilar, direto da Release

Baixa a release pronta com os **dois plugins juntos** (plugin `animthumb` +
Dolphin com MAKAI-ALL) e instala em `~/.local` - nada de build no seu PC.
O servico `systemd --user` sobe junto com a sessao e importa o
`QT_PLUGIN_PATH` para o `kioworker` achar o plugin. Requer Dolphin
**26.08.3** x86_64 casado com o KF6/Qt6 da build; se a sua versao nao
bater, o instalador recusa o MAKAI-ALL e cai para **plugin-only (hover)**.

```bash
TAG=v0.2.0; ARCH=$(uname -m); ASSET=makai-animthumb-$TAG-dolphin26.08.3-$ARCH.tar.gz
curl -fL -O https://github.com/MakaiForge/makai-animthumb/releases/download/$TAG/$ASSET
curl -fL -O https://github.com/MakaiForge/makai-animthumb/releases/download/$TAG/$ASSET.sha256
sha256sum -c $ASSET.sha256
git clone --depth 1 https://github.com/MakaiForge/makai-animthumb.git /tmp/makai-animthumb
bash /tmp/makai-animthumb/instalar-release.sh --tarball ./$ASSET
# depois: logout + login (o systemd --user carrega o env na sessao)
~/.local/bin/dolphin-makai   # tudo anima (MAKAI-ALL) | dolphin normal = so hover
```

> Abaixo desta secao fica o repositorio **em desenvolvimento**: quem quiser
> compilar do zero, testar ou contribuir e bem-vindo (ver no final).


## Desenvolvimento - compilar do zero (`./install.sh`)

Clone o repositório e rode o instalador:

```bash
git clone https://github.com/MakaiForge/makai-animthumb.git
cd makai-animthumb
./install.sh
```

Ele detecta a sua distro, compila o plugin + Dolphin customizado e configura o
env persistente do Plasma + systemd user. Depois faça logout e login e rode
`/usr/local/bin/dolphin-makai`. Detalhes, passo a passo manual e limites abaixo.

## O que é / não é

- **É:** plugin `kf6/thumbcreator` para Dolphin (GIF/WebP animados na miniatura ao passar o mouse).
- **É também:** Dolphin customizado (v26.08.3 + patch `makai-hover-animado.patch`) compilado e instalado em `/usr/local` via `install.sh`, com wrapper `/usr/local/bin/dolphin-makai` que carrega o `QT_PLUGIN_PATH`.
- **Não é:** vídeo com playback (MP4 continua slideshow do `ffmpegthumbs`, fora deste escopo); APNG não é declarado nos MimeTypes.
- **Sem o patch do Dolphin:** o plugin anima, mas no relógio padrão do Dolphin (700ms). Com o patch: timer segue o delay real do arquivo (piso/teto configuráveis).

## O que vai para o PC do usuário

| Caminho | O que é |
|---|---|
| `/usr/local/lib64/plugins/kf6/thumbcreator/animthumb.so` | plugin (instalado via `cmake --install`) |
| `~/.local/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so` | cópia do plugin para o caminho que o Qt/Plasma descobre (`install.sh` faz essa cópia; necessária sem o env) |
| `/usr/local/bin/dolphin.real` | Dolphin v26.08.3 customizado (binário renomeado de `/usr/local/bin/dolphin`) |
| `/usr/local/bin/dolphin-makai` | wrapper: exporta `QT_PLUGIN_PATH` e `LD_LIBRARY_PATH` e executa `dolphin.real` |
| `~/.config/plasma-workspace/env/makai-animthumb.env` | env persistente do Plasma (carregado em logout/login) |
| `~/.config/environment.d/90-makai-animthumb.conf` | env do systemd --user (carregado no login; vale p/ Dolphin do menu e kioworker) |
| `~/.config/systemd/user/makai-animthumb-env.service` | service --user habilitado: reaplica QT_PLUGIN_PATH/LD_LIBRARY_PATH no login (arquivo versionado em systemd/ no repo) |
| `binarios/animthumb.so` | cópia do plugin compilado |
| `binarios/libdolphinprivate.so.26.08.3` | lib do Dolphin customizado (dependência) |
| `binarios/dolphin.real` | binário do Dolphin customizado |

O Dolphin do sistema (`/usr/bin/dolphin`, pacote do dnf/apt) **não é alterado**;
para substituí-lo, remova o pacote manualmente.

## Escopo PROVADO (não extrapole)

- **Provado:** Fedora 44 / KF6 6.32 / Qt 6.11 / Dolphin 26.08.3, decode
  sequencial via `PreviewJob` e worker `thumbnail://`.
- **Não provado:** outras distros/versões (Arch/Ubuntu/Gentoo), KF6 antigo,
  prioridade vs `imagethumbnail` em co-instalação no mesmo diretório,
  Flatpak (o Dolphin Flatpak não enxerga plugin do host).
- **Instalação provada:** prefixo com `QT_PLUGIN_PATH` apontando para o
  diretório `kf6/thumbcreator` (descoberta limpa). Install em `/usr` sem
  esse env **não foi provado** nesta máquina — confira com o smoke abaixo.

## Limites honestos (v1)

- Só `image/gif` e `image/webp`.
- Arquivo > 64 MiB: sem miniatura do plugin (fail honesto, fallback do sistema).
- > 600 frames: wraparound truncado em 600 no plugin; o patch descarta os
  delays acima de 600 (timer cai no teto de 700ms — o loop longo pode ser
  cortado).
- Delay 0 em GIF: tratado como piso no patch do Dolphin; no plugin puro
  vale o relógio do Dolphin stock.

## Instalação rápida (recomendado)

```bash
git clone https://github.com/MakaiForge/makai-animthumb.git
cd makai-animthumb
./install.sh                # detecta a distro, instala deps, compila plugin + Dolphin customizado, cria env persistente
# Idioma do instalador: MAKAI_LANG=pt ./install.sh  (ou en)
```

O script detecta o gerenciador de pacotes (`dnf`/`apt`/`pacman`/`zypper`),
instala as dependências de build, compila o plugin `animthumb` (KF6 thumbcreator),
baixa o fonte do Dolphin v26.08.3, aplica o patch do hover animado, compila e
instala o Dolphin customizado em `/usr/local`, cria o wrapper
`/usr/local/bin/dolphin-makai` e grava o env persistente do Plasma + systemd user
(`~/.config/plasma-workspace/env/makai-animthumb.env`,
`~/.config/environment.d/90-makai-animthumb.conf` e o service
`makai-animthumb-env.service`) com `QT_PLUGIN_PATH`/`LD_LIBRARY_PATH`.

Depois **faça logout e login (ou reinicie)** para o Plasma carregar o env, e
então rode: `/usr/local/bin/dolphin-makai`

O Dolphin do sistema (`/usr/bin/dolphin`, pacote do dnf/apt) **NÃO é alterado**.
Para substituí-lo pelo customizado: `sudo dnf remove -y dolphin` (quebra o
rastreio do dnf — faça por conta própria).

## Passo a passo manual (sem install.sh)

Dependências (exemplo no dnf): `qt6-qtbase-devel kf6-kio-devel extra-cmake-modules cmake gcc-c++ ninja-build git tar xz curl`.

```bash
# 1) Plugin (cmake do repo)
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build -j"$(nproc)"
sudo cmake --install build

# cópia do plugin para o caminho que o Qt/Plasma descobre
mkdir -p ~/.local/lib64/qt6/plugins/kf6/thumbcreator
cp -f /usr/local/lib64/plugins/kf6/thumbcreator/animthumb.so \
     ~/.local/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so

# 2) Fonte do Dolphin v26.08.3
curl -L -o dolphin-26.08.3.tar.xz \
  https://download.kde.org/stable/release-service/26.08.3/src/dolphin-26.08.3.tar.xz
tar -xf dolphin-26.08.3.tar.xz
cd dolphin-26.08.3

# patch do hover animado (opcional; sem ele o timer é o padrão do Dolphin, ~700ms)
patch -p1 < ../makai-hover-animado.patch

# build + instala do Dolphin customizado
cmake -S . -B build-dolphin -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build-dolphin -j"$(nproc)"
sudo cmake --install build-dolphin

# renomear o binario e criar o wrapper
# ATENCAO: se dolphin-makai for symlink p/ dolphin.real, 'cat >' sobrescreve o ELF
# e o wrapper entra em loop nele mesmo. Remova o link ANTES de escrever.
sudo mv /usr/local/bin/dolphin /usr/local/bin/dolphin.real
sudo rm -f /usr/local/bin/dolphin-makai
sudo tee /usr/local/bin/dolphin-makai >/dev/null <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins:/usr/local/lib64/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
exec /usr/local/bin/dolphin.real "$@"
EOF
sudo chmod +x /usr/local/bin/dolphin-makai

# env persistente: Plasma + systemd user (environment.d) — plugin sobe no login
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

# service systemd --user (versionado neste repo em systemd/)
mkdir -p ~/.config/systemd/user
cp -f systemd/makai-animthumb-env.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now makai-animthumb-env.service

# 3) log out e login (Plasma carrega o env), depois:
#    /usr/local/bin/dolphin-makai
```

## Build manual

Dependências: Qt6 (Core/Gui), KF6 KIO + CoreAddons (devel), ECM, CMake, ninja/gcc.

```bash
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build -j"$(nproc)"
sudo cmake --install build
# OU por usuário (prefixo que o Qt enumere, ex.: ~/.local):
# cmake -S . -B build -DCMAKE_INSTALL_PREFIX=$HOME/.local
```

Verifique a descoberta **antes** de culpar o plugin:

```bash
qmake6 -query QT_INSTALL_PLUGINS
# o .so precisa estar em <QT_INSTALL_PLUGINS>/kf6/thumbcreator/
# (ou em caminho do usuário que o kioworker enumere)
QT_QPA_PLATFORM=offscreen <seu dolphin> --version   # smoke mínimo
```

Sem caminho visível ao `kioworker`, o `imagethumbnail` estático vence
em silêncio (comportamento atual do KF6, não deste plugin).

## Patch do Dolphin (experimental, opcional)

- **Versão-alvo exata:** Dolphin **v26.08.3** (tag `e746d304…`, commit `2fdee20…`).
  `git apply --check` foi verificado nessa árvore. Outras versões: drift
  provável — reconfira os hunks antes de aplicar.
- Aplica em: `src/kitemviews/kfileitemlistwidget.{cpp,h}`,
  `kfileitemmodelrolesupdater.cpp`, `kitemlistwidget.{cpp,h}`,
  `kfileitemlistview.{cpp,h}`.
- O que faz: destrava o gate de sequência no cache-hit; parse de delays
  por headers GIF/WebP (sem decodificar na GUI; teto 64MiB); timer por
  delay real com piso/teto; buffer +20; hold sem perder índice.
- **Animar todos os visíveis:** com a pasta focada/clicada (ou logo após
  navegar para ela com a janela ativa), todos os GIF/WebP visíveis tocam
  juntos — preload sequencial (o updater suporta 1 job por vez) e play
  simultâneo dos pixmaps já carregados. Só na vista Ícones, máx. 12 itens,
  orçamento de 360 frames somados; para ao rolar, perder o foco ou trocar
  de pasta/modelo. Provado ao vivo: `MAKAI-ALL playing=5 de 5` em pasta
  com 4 GIF + 1 WebP (build 26.08.3, logs sob `org.kde.dolphin=true`).

## Configuração (só vale com o patch)

`~/.config/kdeglobals` `[PreviewSettings]`:
- `HoverSequenceInterval` (teto, default Dolphin 700)
- `HoverSequenceMinInterval` (piso, default Makai 33 → até ~30fps)
- `HoverSequenceAllOnFocus` (default `true`; `false` desliga o "animar
  todos os visíveis" ao focar/clicar, mantendo o hover individual)

## Testes neste repositório

- `tests/fixtures/delay0.gif` e `frames601.gif` (limites).
- Sem harness compilável neste repo v1: as provas de runtime foram feitas
  com harnesses externos (worker/`PreviewJob`, logs `MAKAI-FPS`/`MAKAI-TEST`)
  e estão **fora** deste pacote. Não prometemos teste via CMake aqui.

## Desenvolver / contribuir

Repositorio de desenvolvimento: compile do zero com `./install.sh` (build manual abaixo), rode os fixtures em `tests/` e abra PRs ou novas releases a vontade - fixes de build por versao do Dolphin/KF6 e novos tarballs por matriz (versao x arch) sao bem-vindos. Guia de publicacao: `PUBLICAR.md`.

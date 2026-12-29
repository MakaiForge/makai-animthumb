# PUBLICAR — guia para outra IA subir tudo no GitHub

Este arquivo é o passo a passo completo para outra IA publicar o repositório
`MakaiForge/makai-animthumb` e deixar o sistema pronto para qualquer usuário
instalar com um comando.

## O que está neste repositório (já commitado localmente)

Pasta: `/mnt/4c52f57f-448b-480d-b4c8-cce849ffec20/img projeto/plugin/`

Último commit local: `834e005 feat: instalador completo (plugin + Dolphin customizado + env persistente)`

| Arquivo / pasta | O que é |
|---|---|
| `src/animthumb.cpp` | Código do plugin KF6 thumbcreator (GIF/WebP) |
| `src/animthumb.h` | Header do plugin |
| `src/animthumb.json` | Manifesto do plugin (MimeTypes, HandleSequences) |
| `CMakeLists.txt` | Build do plugin (CMake + Ninja) |
| `install.sh` | Instalador completo: plugin + Dolphin v26.08.3 customizado + patch + env persistente do Plasma + wrapper `/usr/local/bin/dolphin-makai` |
| `makai-hover-animado.patch` | Patch do Dolphin v26.08.3 (timer por delay real, piso/teto, gate de cache-hit) |
| `README.md` | Documentação PT/EN |
| `LICENSE` | Licença MIT |
| `.gitignore` | Ignora `build/`, `build-dolphin/`, tarballs (exceto `binarios/`) |
| `tests/fixtures/delay0.gif` | Fixture de teste (delay 0) |
| `tests/fixtures/frames601.gif` | Fixture de teste (601 frames) |
| `binarios/animthumb.so` | Cópia do plugin compilado |
| `binarios/libdolphinprivate.so.26.08.3` | Lib do Dolphin customizado (dependência) |
| `binarios/dolphin.real` | Binário do Dolphin customizado |
| `PUBLICAR.md` | Este guia |

## O que NÃO entra no repositório (não commitar)

- Binários gerados em `build/` e `build-dolphin/` — ficam de fora (a cópia versionada está em `binarios/`)
- Tarball do Dolphin (`dolphin-26.08.3.tar.xz`) — baixado pelo `install.sh`
- Diretórios `build/` e `build-dolphin/`
- Chave privada SSH (`~/.ssh/id_ed25519`) — nunca sai da máquina
- Token GitHub — **não usar**. Tokens não são colocados em arquivos, commits, remotes ou variáveis de ambiente.

## Pré-requisito: autenticação no GitHub

O `gh` **não está instalado** nesta máquina. O push será por **SSH**.

A chave pública já está gerada nesta máquina:

```
~/.ssh/id_ed25519.pub
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAJsqP1kPsrx9+cYFd9Q0jowZmv/KoLDg6uDi1GeJT5w makai-animthumb
```

**A outra IA (ou usuário) deve:**
1. Abrir https://github.com/settings/ssh/new
2. Colar exatamente a linha acima (título: `makai-animthumb`)
3. Clicar em **Add SSH key**

Sem isso, o push retorna `Permission denied (publickey)`.

## Passo a passo para a outra IA executar

Todos os comandos abaixo rodam nesta máquina. A pasta do repo fica num disco montado, então todo comando git precisa da variável na frente.

```bash
export GIT_DISCOVERY_ACROSS_FILESYSTEM=1
cd "/mnt/4c52f57f-448b-480d-b4c8-cce849ffec20/img projeto/plugin"
```

### 1. Conferir estado do repo local

```bash
git log --oneline -3
git status --porcelain
git remote -v
```

Esperado:
- Último commit: `834e005`
- `git status` limpo (sem alterações não commitadas)
- Remote: `origin	git@github.com:MakaiForge/makai-animthumb.git (fetch)` e `(push)`

Se o remote não estiver configurado:

```bash
git remote add origin git@github.com:MakaiForge/makai-animthumb.git
```

### 2. Criar o repositório vazio no GitHub (se ainda não existe)

Acessar https://github.com/new
- Nome do repositório: `makai-animthumb`
- Visibilidade: **Public**
- **Não** marcar "Add a README"
- **Não** marcar ".gitignore"
- **Não** marcar "Add a license" (o repo local já tem LICENSE)
- Clicar em **Create repository**

### 3. Enviar para o GitHub

```bash
export GIT_DISCOVERY_ACROSS_FILESYSTEM=1
cd "/mnt/4c52f57f-448b-480d-b4c8-cce849ffec20/img projeto/plugin"
git push -u origin main
```

### 4. Conferir no GitHub

Abrir https://github.com/MakaiForge/makai-animthumb
Deve aparecer:
- `README.md`, `install.sh`, `CMakeLists.txt`, `src/`, `tests/`, `makai-hover-animado.patch`, `LICENSE`, `PUBLICAR.md`
- Último commit: `834e005`

### 5. (Opcional) Criar release v1

No GitHub: Releases → Draft a new release
- Tag: `v0.1.0`
- Título: `Makai AnimThumb v0.1.0 — plugin + Dolphin customizado`
- Descrição: resumo do que faz (GIF/WebP animados no hover do Dolphin)
- **Não** anexar `.so` compilado (gerado pelo `install.sh` na máquina de cada usuário)

## Depois do push — como qualquer usuário instala

```bash
git clone https://github.com/MakaiForge/makai-animthumb.git
cd makai-animthumb
./install.sh           # detecta a distro, instala deps, compila plugin + Dolphin customizado, cria env
# Idioma: MAKAI_LANG=pt ./install.sh  (ou en)
```

Após o `install.sh`, o usuário deve **fazer logout e login** (ou reiniciar) para o Plasma carregar o `QT_PLUGIN_PATH`, e depois rodar:

```bash
/usr/local/bin/dolphin-makai
```

O Dolphin do sistema (`/usr/bin/dolphin`, pacote do dnf/apt) **não é alterado**.

## Passo a passo manual (sem install.sh)

Dependências (exemplo no dnf): `qt6-qtbase-devel kf6-kio-devel extra-cmake-modules cmake gcc-c++ ninja-build git tar xz curl`.

```bash
# 1) Plugin (cmake do repo)
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build -j"$(nproc)"
sudo cmake --install build
mkdir -p ~/.local/lib64/qt6/plugins/kf6/thumbcreator
cp -f /usr/local/lib64/plugins/kf6/thumbcreator/animthumb.so \
     ~/.local/lib64/qt6/plugins/kf6/thumbcreator/animthumb.so

# 2) Fonte do Dolphin v26.08.3
curl -L -o dolphin-26.08.3.tar.xz \
  https://download.kde.org/stable/release-service/26.08.3/src/dolphin-26.08.3.tar.xz
tar -xf dolphin-26.08.3.tar.xz
cd dolphin-26.08.3
patch -p1 < ../makai-hover-animado.patch   # opcional; sem ele o timer é ~700ms

cmake -S . -B build-dolphin -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr/local
cmake --build build-dolphin -j"$(nproc)"
sudo cmake --install build-dolphin

sudo bash -c 'mv /usr/local/bin/dolphin /usr/local/bin/dolphin.real 2>/dev/null || true'
cat > /usr/local/bin/dolphin-makai <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
exec /usr/local/bin/dolphin.real "$@"
EOF
chmod +x /usr/local/bin/dolphin-makai

mkdir -p ~/.config/plasma-workspace/env
cat > ~/.config/plasma-workspace/env/makai-animthumb.env <<'EOF'
#!/bin/bash
export QT_PLUGIN_PATH="$HOME/.local/lib64/qt6/plugins"
export LD_LIBRARY_PATH="/usr/local/lib64:$HOME/.local/lib64"
EOF

# 3) log out e login (Plasma carrega o env), depois:
#    /usr/local/bin/dolphin-makai
```

## Problemas comuns

| Sintoma | Causa | Correção |
|---|---|---|
| `fatal: não é um repositório git` | faltou a variável do disco montado | rodar com `GIT_DISCOVERY_ACROSS_FILESYSTEM=1` na frente |
| `Permission denied (publickey)` | chave SSH não adicionada no GitHub | seguir a seção "Pré-requisito: autenticação no GitHub" |
| `remote origin already exists` | remote já configurado | `git remote set-url origin git@github.com:MakaiForge/makai-animthumb.git` |
| Push pediu senha do GitHub | URL caiu para HTTPS | conferir: tem que ser `git@github.com:MakaiForge/makai-animthumb.git` |

## Limites honestos (v1)

- Plugin suporta `image/gif` e `image/webp` somente.
- Arquivo > 64 MiB: sem miniatura do plugin (fallback do sistema).
- > 600 frames: wraparound truncado em 600.
- Flatpak: o Dolphin Flatpak não enxerga plugin do host.
- Prioridade do `animthumb` vs `imagethumbnail` em co-instalação no mesmo diretório não é garantida; o caminho confiável é `~/.local/lib64/qt6/plugins` com `QT_PLUGIN_PATH` persistente.

## Release instalavel (sem compilar no PC do usuario)

```bash
./scripts/package-release.sh v0.2.0 26.08.3   # dist/*.tar.gz + .sha256 (binarios/ casados c/ a versao)
git tag v0.2.0 && git push origin main v0.2.0
gh release create v0.2.0 dist/makai-animthumb-v0.2.0-dolphin26.08.3-x86_64.tar.gz dist/makai-animthumb-v0.2.0-dolphin26.08.3-x86_64.tar.gz.sha256 -t v0.2.0 -n 'Makai AnimThumb v0.2.0: plugin animthumb + Dolphin MAKAI-ALL (26.08.3). Instalar: bash instalar-release.sh --tag v0.2.0'
```

No PC do usuario: `bash instalar-release.sh --tag v0.2.0` (confere sha256, recusa MAKAI-ALL se a versao nao bater e cai p/ plugin-only, habilita o systemd --user).

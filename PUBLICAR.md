# PUBLICAR — handoff para subir o Makai AnimThumb no GitHub

> Para quem vai fazer o push. O repositório já está pronto localmente.
> Não precisa saber compilar nada para publicar.

## Onde está

```
/mnt/4c52f57f-448b-480d-b4c8-cce849ffec20/img projeto/plugin/
```

Commit já feito: `90f3d4d feat: animthumb thumbcreator GIF/WebP por sequenceIndex`

> Observação: a pasta fica num disco montado separado. Todo
> comando git nela precisa da variável na frente:
> `GIT_DISCOVERY_ACROSS_FILESYSTEM=1 git ...`

## O que vai para o GitHub (já commitado)

| Arquivo | O que é |
|---|---|
| `CMakeLists.txt` | build do plugin (CMake) |
| `src/animthumb.cpp` | código do plugin (133 linhas) |
| `src/animthumb.h` | header |
| `src/animthumb.json` | manifesto do plugin (GIF/WebP, HandleSequences) |
| `tests/fixtures/delay0.gif` | fixture de teste (delay 0) |
| `tests/fixtures/frames601.gif` | fixture de teste (601 frames) |
| `README.md` | documentação do projeto |
| `LICENSE` | licença |
| `.gitignore` | ignora build/ e binários |

## O que NÃO vai (fica só na máquina — não commitar)

- `artefatos/animthumb.so` e `libdolphinprivate.so.26.08.3`
  (binários compilados; estão em `img projeto/artefatos/`, fora do repo)
- `dolphin-patch/makai-hover-animado.patch` (patch experimental do Dolphin,
  fora do v1 — fica em `img projeto/dolphin-patch/`)
- Senhas, tokens, chaves privadas (`~/.ssh/id_ed25519` nunca sai da máquina)

## Passo a passo (faça nesta ordem)

### 1. Criar o repositório vazio no GitHub

1. Entre em https://github.com/new
2. Nome sugerido: `makai-animthumb`
3. Visibilidade: **Public**
4. **Não** marque "Add a README" nem ".gitignore" (o repo local já tem)
5. Clique em **Create repository**
6. Copie a URL SSH mostrada (formato `git@github.com:SEU-USUARIO/makai-animthumb.git`)

### 2. Adicionar a chave SSH (só uma vez)

A chave pública já foi gerada nesta máquina. Cole exatamente esta linha em
https://github.com/settings/ssh/new (título: `makai-animthumb`):

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAJsqP1kPsrx9+cYFd9Q0jowZmv/KoLDg6uDi1GeJT5w makai-animthumb
```

A chave privada fica em `~/.ssh/id_ed25519` — **nunca** compartilhe esse arquivo.

### 3. Ligar o repo local ao GitHub e enviar

No terminal, dentro de `img projeto/plugin/`:

```bash
export GIT_DISCOVERY_ACROSS_FILESYSTEM=1
git remote add origin git@github.com:SEU-USUARIO/makai-animthumb.git
git push -u origin main
```

Troque `SEU-USUARIO` pelo usuário da conta que criou o repositório no passo 1.

### 4. Conferir

Abra `https://github.com/SEU-USUARIO/makai-animthumb` no navegador.
Deve aparecer o `README.md`, a pasta `src/` e o commit `90f3d4d`.

## Problemas comuns

| Sintoma | Causa | Correção |
|---|---|---|
| `fatal: não é um repositório git` | faltou a variável do disco montado | repetir com `GIT_DISCOVERY_ACROSS_FILESYSTEM=1` na frente |
| `Permission denied (publickey)` | chave não colada ou colada errada | repetir o passo 2 conferindo a linha |
| `remote origin already exists` | remote já foi adicionado | `git remote set-url origin git@github.com:SEU-USUARIO/makai-animthumb.git` |
| Push pediu senha do GitHub | conexão caiu para HTTPS | conferir a URL: tem que começar com `git@github.com:` |

## Depois do push (opcional)

- **Release v1:** em github.com → Releases → Draft a new release → tag `v0.1.0`.
  Anexe o fonte zipado gerado pelo próprio GitHub. Não anexe `.so` compilado
  sem rebuild limpo (gate: `readelf -d` sem RUNPATH de build-tree).
- **GIF de demonstração:** grave o Dolphin em grade com o mouse entrando e
  saindo do ícone animado, e legende a pilha (ex.: "Fedora 44 · KF6 6.32 ·
  Qt 6.11 · relógio stock 700ms, sem patch").

# Hellanoxz_Tech — opencode modded by:Hellanoxz

Instalador basico do mod sobre opencode v2.

## Instalar

```sh
bash install.sh            # grava config, plugin TUI, comandos e scripts
bash install.sh --with-gh  # no Termux: pkg install -y gh git
```

Destino: `~/.config/opencode/`.

## Comandos

- `/connectgit` — verifica a conexão GitHub e cria/pusha repositório via `gh`.
  Login: `bash ~/.config/opencode/scripts/git-connect.sh login`
- `/unlimitedtokens` — ativa compactação automática (30k recentes, buffer 10%) e retoma a tarefa.

## O que `/unlimitedtokens` faz e não faz

Faz: mantém a sessão viva por compactação de contexto, resumo estruturado e preservação dos 30k tokens
mais recentes; a retomada continua do último ponto.

Não faz: não cria cota, não gera tokens gratuitos e não contorna limite de provedor. Rotação de IP
(Cloudflare WARP) não aumenta cota de API por chave e não é incluída neste fluxo.

---
description: Conectar o GitHub (gh) e criar/pushar um repositório com o código
---

Estado atual da conexão GitHub:

!`bash ~/.config/opencode/scripts/git-connect.sh status`

Com base na saída acima:

- Se não estiver autenticado, não invente credenciais:
  1) rode você mesmo `bash ~/.config/opencode/scripts/git-connect.sh login`;
  2) mostre ao usuário o código de uso único e o link `https://github.com/login/device`;
  3) peça para autorizar e aguarde a confirmação; depois rode `bash ~/.config/opencode/scripts/git-connect.sh status`.
  Alternativas: `GITHUB_TOKEN`/`GH_TOKEN` ou um PAT em `~/.config/opencode/github_token` com `chmod 600`.
  Nunca peça para o usuário colar o token no chat.
- Se estiver autenticado e o usuário pedir um repositório, pergunte o nome e a visibilidade e então rode
  `bash ~/.config/opencode/scripts/git-connect.sh repo <nome> [--private]`.
- Antes do push, confira `.gitignore` e confirme que `.env`, `auth.json`, `service.json` e chaves não serão versionados.
- Ao terminar, informe a URL do repositório criado.

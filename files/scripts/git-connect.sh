#!/bin/sh
# opencode modded by:Hellanoxz - GitHub helper
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -uo pipefail

mode="${1:-status}"

have() { command -v "$1" >/dev/null 2>&1; }
has_token() { [ -n "${GH_TOKEN:-}" ] || [ -n "${GITHUB_TOKEN:-}" ]; }
token_value() { if [ -n "${GH_TOKEN:-}" ]; then printf '%s' "$GH_TOKEN"; else printf '%s' "${GITHUB_TOKEN:-}"; fi; }

TOKEN_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/opencode/github_token"
load_token_file() {
  if has_token || [ ! -f "$TOKEN_FILE" ]; then
    return 0
  fi
  perms="$(stat -c %a "$TOKEN_FILE" 2>/dev/null || true)"
  if [ -n "$perms" ] && [ "$perms" != "600" ]; then
    echo "aviso: $TOKEN_FILE com permissao $perms; rode: chmod 600 \"$TOKEN_FILE\"" >&2
  fi
  GITHUB_TOKEN="$(tr -d '\r\n' < "$TOKEN_FILE")"
  export GITHUB_TOKEN
}
load_token_file

install_hint() {
  echo "gh/git ausentes."
  echo "Termux: pkg install -y gh git"
  echo "Outros: https://cli.github.com/"
}

status() {
  if [ -d .git ]; then
    echo "Repositorio git local: $(git rev-parse --show-toplevel 2>/dev/null || echo '?')"
    echo "Branch: $(git branch --show-current 2>/dev/null || echo '?')"
    echo "Remote origin: $(git remote get-url origin 2>/dev/null || echo 'nenhum')"
  else
    echo "Diretorio atual nao e um repositorio git (git init sera necessario)."
  fi

  cache="${XDG_CACHE_HOME:-$HOME/.cache}/opencode"
  flow_log="$cache/gh-login.log"
  if [ -f "$flow_log" ]; then
    if grep -q '^OK$' "$flow_log" 2>/dev/null; then
      echo "Device flow: concluido (token salvo)."
    else
      flow_code="$(sed -n 's/^CODE=//p' "$flow_log" 2>/dev/null | tail -1)"
      if [ -n "$flow_code" ]; then
        if [ -f "$cache/gh-login.pid" ] && kill -0 "$(cat "$cache/gh-login.pid" 2>/dev/null)" 2>/dev/null; then
          echo "Device flow em andamento: codigo $flow_code (https://github.com/login/device)"
        else
          echo "Device flow parado; codigo anterior: $flow_code"
        fi
      fi
    fi
  fi

  if has_token; then
    echo "Token (variavel de ambiente ou $TOKEN_FILE); validando contra api.github.com..."
    code="$(curl -s -o /dev/null -w '%{http_code}' \
      -H "Authorization: Bearer $(token_value)" \
      -H "Accept: application/vnd.github+json" \
      https://api.github.com/user || true)"
    if [ "$code" = "200" ]; then
      echo "Token valido (HTTP 200)."
    else
      echo "Token invalido ou sem acesso (HTTP ${code:-erro})."
    fi
  elif have gh; then
    gh auth status 2>&1 || true
  else
    install_hint
  fi
}

login() {
  if ! have gh; then
    install_hint
    exit 1
  fi
  if has_token; then
    token_value | gh auth login --hostname github.com --git-protocol https --with-token
    gh auth setup-git || true
    gh auth status 2>&1 || true
    return
  fi

  cache="${XDG_CACHE_HOME:-$HOME/.cache}/opencode"
  log="$cache/gh-login.log"
  pidfile="$cache/gh-login.pid"
  helper="$(cd "$(dirname "$0")" && pwd)/gh_device_login.py"
  mkdir -p "$cache"

  if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile" 2>/dev/null)" 2>/dev/null; then
    echo "fluxo de login ja em andamento (pid $(cat "$pidfile"))"
  else
    : > "$log"
    if command -v setsid >/dev/null 2>&1; then
      setsid python3 "$helper" >> "$log" 2>&1 &
    else
      nohup python3 "$helper" >> "$log" 2>&1 &
    fi
    echo $! > "$pidfile"
  fi

  i=0
  code=""
  while [ "$i" -lt 40 ]; do
    code="$(sed -n 's/^CODE=//p' "$log" 2>/dev/null | tail -1)"
    [ -n "$code" ] && break
    sleep 0.25
    i=$((i + 1))
  done

  echo
  if [ -n "$code" ]; then
    echo "Codigo de uso unico: $code"
  else
    echo "Nao capturei o codigo; veja $log"
  fi
  echo "Abra: https://github.com/login/device"
  echo "O processo continua em segundo plano por ate 15 min."
  echo "Quando autorizar, o token e salvo sozinho; confirme com: bash \"$0\" status"
}

repo() {
  name="${1:-}"
  if [ -z "$name" ]; then
    echo "uso: git-connect.sh repo <nome> [--private] [--allow-secrets]"
    exit 2
  fi
  shift || true

  allow_secrets=0
  args=()
  for a in "$@"; do
    if [ "$a" = "--allow-secrets" ]; then
      allow_secrets=1
    else
      args+=("$a")
    fi
  done

  if ! have gh || ! have git; then
    install_hint
    exit 1
  fi
  if ! has_token && ! gh auth status >/dev/null 2>&1; then
    echo "GitHub nao conectado. Rode: bash \"$0\" login"
    exit 1
  fi

  if [ ! -d .git ]; then
    git init -q
  fi

  if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
    if [ -z "$(git config user.name || true)" ] || [ -z "$(git config user.email || true)" ]; then
      echo "Configure o git antes:"
      echo '  git config --global user.name "Seu Nome"'
      echo '  git config --global user.email "voce@exemplo.com"'
      exit 1
    fi
    git add -A
    if [ "$allow_secrets" = "0" ] && git diff --cached --name-only | grep -Eq '(^|[ /])\.env($|\.)|(^|[ /])(service|auth)\.json$|\.pem$'; then
      git reset -q
      echo "Arquivos sensiveis na area de stage; abortei o commit."
      echo "Remova-os ou repita com --allow-secrets se for intencional."
      exit 1
    fi
    if ! git diff --cached --quiet; then
      git commit -qm "Initial commit (opencode modded by:Hellanoxz)"
    fi
    if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
      echo "Nada para commitar neste diretorio; abortei."
      exit 1
    fi
  fi

  if [ "$allow_secrets" = "0" ] && git ls-files | grep -Eq '(^|[ /])\.env($|\.)|(^|[ /])(service|auth)\.json$|\.pem$'; then
    echo "Arquivos sensiveis versionados neste repositorio; abortei o push."
    echo "Remova-os do git (git rm --cached <arquivo>) ou repita com --allow-secrets."
    exit 1
  fi

  gh repo create "$name" --source . --remote origin --push "${args[@]}"
}

token() {
  if ! have gh; then
    install_hint
    exit 1
  fi
  IFS= read -r value || true
  if [ -z "${value:-}" ]; then
    echo "nenhum token recebido no stdin"
    exit 2
  fi
  printf '%s' "$value" | gh auth login --hostname github.com --git-protocol https --with-token
  gh auth setup-git || true
  gh auth status 2>&1 || true
}

case "$mode" in
  status) status ;;
  login) login ;;
  repo) repo "${@:2}" ;;
  token) token ;;
  *)
    echo "uso: git-connect.sh {status|login|repo <nome> [--private] [--allow-secrets]|token}"
    exit 2
    ;;
esac

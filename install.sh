#!/bin/sh
# opencode modded by:Hellanoxz - instalador basico (Hellanoxz_Tech)
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 e necessario para mesclar a configuracao" >&2
  exit 1
fi

WITH_GH=0
for arg in "$@"; do
  case "$arg" in
    --with-gh) WITH_GH=1 ;;
    -h|--help)
      echo "uso: bash install.sh [--with-gh]"
      echo "  --with-gh  instala gh e git (Termux) para o /connectgit"
      exit 0
      ;;
    *)
      echo "argumento desconhecido: $arg" >&2
      exit 2
      ;;
  esac
done

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/files"
DEST="${HOME}/.config/opencode"

if ! command -v opencode >/dev/null 2>&1; then
  echo "aviso: opencode nao esta no PATH; os arquivos serao gravados mesmo assim" >&2
fi

mkdir -p "$DEST/plugins" "$DEST/commands" "$DEST/scripts"
cp -R "$SRC/plugins/." "$DEST/plugins/"
cp -R "$SRC/commands/." "$DEST/commands/"
cp -R "$SRC/scripts/." "$DEST/scripts/"
chmod +x "$DEST/scripts/"*.sh

python3 - "$DEST/cli.json" "$DEST/plugins/hellanoxz" <<'PY'
import json
import os
import sys

path, entry = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(path):
    with open(path) as fh:
        data = json.load(fh)

plugins = data.setdefault("plugins", [])
if entry not in plugins:
    plugins.append(entry)

with open(path, "w") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
PY

python3 - "$DEST/opencode.json" "$SRC/opencode.provider.json" <<'PY'
import json
import os
import sys

cfg, prov_path = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(cfg):
    try:
        with open(cfg) as fh:
            data = json.load(fh)
    except Exception as exc:
        print("config invalido:", cfg, "-", exc)
        raise SystemExit(1)

data.setdefault("$schema", "https://opencode.ai/config.json")
data.setdefault("providers", {})["nvidia"] = json.load(open(prov_path))

compaction = data.setdefault("compaction", {})
compaction.setdefault("auto", True)
compaction.setdefault("background", True)
compaction.setdefault("keep", {"tokens": 30000})
compaction.setdefault("buffer", "10%")

with open(cfg, "w") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
print("config:", cfg)
PY

if [ "$WITH_GH" = "1" ]; then
  if command -v pkg >/dev/null 2>&1; then
    pkg install -y gh git
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get install -y gh git
  else
    echo "instale gh e git manualmente: https://cli.github.com/" >&2
  fi
fi

echo
echo "opencode modded by:Hellanoxz instalado em $DEST"
echo "1) NVIDIA: exporte NVIDIA_API_KEY ou rode 'opencode auth login'"
echo "2) GitHub: rode 'bash $DEST/scripts/git-connect.sh login'"
echo "3) TUI: /connectgit  e  /unlimitedtokens"

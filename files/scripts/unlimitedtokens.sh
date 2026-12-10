#!/bin/sh
# opencode modded by:Hellanoxz - continuidade de contexto (nao cria cota)
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail

CFG="${OPENCODE_CONFIG:-$HOME/.config/opencode/opencode.json}"
mode="${1:-status}"

show() {
  python3 - "$CFG" <<'PY'
import json, sys, os
p = sys.argv[1]
if not os.path.exists(p):
    print("config ausente:", p)
    sys.exit(0)
try:
    d = json.load(open(p))
except Exception as e:
    print("config invalido:", p, "-", e)
    sys.exit(1)
c = d.get("compaction", {})
keep = (c.get("keep") or {}).get("tokens", 15000)
print("compactacao.auto      :", c.get("auto", True))
print("compactacao.background:", c.get("background", True))
print("compactacao.keep      :", keep, "tokens")
print("compactacao.buffer    :", c.get("buffer", "15%"))
models = []
for pid, prov in (d.get("providers") or {}).items():
    for mid, m in (prov.get("models") or {}).items():
        lim = m.get("limit") or {}
        if lim.get("context"):
            models.append(f"{pid}/{mid} contexto={lim['context']}")
for line in models:
    print("modelo                :", line)
PY
}

enable() {
  python3 - "$CFG" <<'PY'
import json, sys, os
p = sys.argv[1]
os.makedirs(os.path.dirname(p), exist_ok=True)
if os.path.exists(p):
    try:
        d = json.load(open(p))
    except Exception as e:
        print("config invalido:", p, "-", e)
        sys.exit(1)
else:
    d = {"$schema": "https://opencode.ai/config.json"}
d["compaction"] = {
    "auto": True,
    "background": True,
    "keep": {"tokens": 30000},
    "buffer": "10%",
}
json.dump(d, open(p, "w"), indent=2)
open(p, "a").write("\n")
print("modo continuo ativo:", p)
PY
  show
}

case "$mode" in
  enable) enable ;;
  status) show ;;
  *)
    echo "uso: unlimitedtokens.sh {enable|status}"
    exit 2
    ;;
esac

#!/bin/bash
# Roda o ciclo completo (instalar, quebrar, reparar, desfazer) numa HOME temporária.
# Nunca toca nas configurações reais: tudo parte de arquivos falsos criados aqui.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FAKE="$(mktemp -d)"
trap 'rm -rf "$FAKE"' EXIT
export HOME="$FAKE" PATH="/opt/homebrew/bin:/usr/bin:/bin"
unset MEMORIA_HOME XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME CLAUDE_CONFIG_DIR CODEX_HOME HERMES_HOME

mkdir -p "$HOME"/{.claude,.codex,.cursor,.config/opencode,.gemini/config,.zcode,.config/mimocode,.pi/agent,.omp/agent,.hermes}
echo '{"model":"opus","hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo meu"}]}]}}' > "$HOME/.claude/settings.json"
echo '{"mcpServers":{"outro":{"command":"true"}}}' > "$HOME/.cursor/mcp.json"
echo 'model = "gpt"' > "$HOME/.codex/config.toml"
echo '{"mcp":{"outro":{"type":"local","command":["true"]}}}' > "$HOME/.config/opencode/opencode.json"

pass() { echo "ok   $1"; }
die() { echo "FALHOU $1"; exit 1; }
json() { /usr/bin/python3 -c "import json,sys; d=json.load(open(sys.argv[1])); print($2)" "$1"; }
same() { [ "$(json "$1" 'json.dumps(d,sort_keys=True)')" = "$2" ]; }

claude_before="$(json "$HOME/.claude/settings.json" 'json.dumps(d,sort_keys=True)')"
cursor_before="$(json "$HOME/.cursor/mcp.json" 'json.dumps(d,sort_keys=True)')"
opencode_before="$(json "$HOME/.config/opencode/opencode.json" 'json.dumps(d,sort_keys=True)')"

M="$ROOT/bin/memoria"
export MEMORIA_ZCODE_RUNTIME="$FAKE/zcode.cjs"
echo 'le(".zcode","cli","config.json")' > "$MEMORIA_ZCODE_RUNTIME" # como o ZCode 3.16.3
"$M" verificar >/dev/null && die "verificar deveria acusar problema antes de instalar"
pass "verificar acusa o que falta"

"$M" instalar >"$FAKE/instalar.txt" || { cat "$FAKE/instalar.txt"; die "instalar"; }
[ "$("$M" verificar --json | /usr/bin/python3 -c 'import json,sys; print(json.load(sys.stdin)["estado"])')" != reparar ] || die "instalar deixou pendência"
pass "instalar liga todos"

[ "$(json "$HOME/.zcode/cli/config.json" '"deja" in d["mcp"]["servers"]')" = True ] || die "ZCode ligado no arquivo que ele não lê"
rm "$HOME/.zcode/cli/config.json"
"$M" verificar >/dev/null && die "verificar deu verde falso no ZCode"
"$M" reparar >/dev/null || die "reparar ZCode"
pass "ZCode usa o arquivo que ele lê de verdade"

[ "$(json "$HOME/.claude/settings.json" 'd["cleanupPeriodDays"]')" = 3650 ] || die "retenção"
[ "$(json "$HOME/.claude/settings.json" 'd["hooks"]["Stop"][0]["hooks"][0]["command"]')" = "echo meu" ] || die "hook do usuário sumiu"
[ "$(json "$HOME/.cursor/mcp.json" '"outro" in d["mcpServers"]')" = True ] || die "MCP do usuário sumiu"
pass "o que já existia continua lá"

conversa() { # pasta, palavra: grava como o Claude Code, que troca / _ . por - no nome da pasta
  mkdir -p "$HOME/$1"
  local store="$HOME/.claude/projects/$(echo "$HOME/$1" | sed 's/[/_.]/-/g')"
  mkdir -p "$store"
  printf '{"type":"user","sessionId":"%s","cwd":"%s","timestamp":"2026-12-01T10:00:00Z","message":{"role":"user","content":"%s"}}\n' \
    "$2" "$HOME/$1" "$2" > "$store/$2.jsonl"
}
conversa Developer/app abacaxi
conversa Documents/Minhas_Senhas melancia
deja index >/dev/null 2>&1
[ "$("$M" buscar --json abacaxi)" != "[]" ] || die "conversa comum deveria aparecer"
[ "$("$M" buscar --json melancia)" != "[]" ] || die "antes de esconder, a conversa deveria aparecer"
"$M" esconder '~/Documents/Minhas_Senhas/' >/dev/null || die "esconder"
[ "$("$M" buscar --json melancia)" = "[]" ] || die "conversa da pasta escondida apareceu"
[ "$("$M" buscar --json abacaxi)" != "[]" ] || die "esconder tirou conversas de outra pasta"
pass "esconder deixa a pasta fora do índice"

ls "$HOME"/.memoria/backups/memoria-*.tgz >/dev/null || die "backup"
[ "$(stat -f %Lp "$HOME"/.memoria/backups/memoria-*.tgz | sort -u)" = 600 ] || die "permissão do backup"
pass "backup privado"

echo "$cursor_before" > "$HOME/.cursor/mcp.json"
"$M" verificar >/dev/null && die "verificar não viu o Cursor quebrado"
"$M" reparar >/dev/null || die "reparar"
[ "$(json "$HOME/.cursor/mcp.json" '"deja" in d["mcpServers"]')" = True ] || die "reparar não religou o Cursor"
pass "reparar religa o que quebrou"

"$M" desfazer >/dev/null || die "desfazer"
same "$HOME/.claude/settings.json" "$claude_before" || die "Claude não voltou ao original: $(cat "$HOME/.claude/settings.json")"
same "$HOME/.cursor/mcp.json" "$cursor_before" || die "Cursor não voltou ao original"
same "$HOME/.config/opencode/opencode.json" "$opencode_before" || die "OpenCode não voltou ao original"
/usr/bin/grep -rqs deja "$HOME/.zcode/cli" && die "sobrou deja no ZCode"
pass "desfazer devolve o original"
/usr/bin/python3 - "$M" <<'PY' || die "falta texto ou comando em algum idioma"
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("memoria", sys.argv[1])
module = importlib.util.module_from_spec(importlib.util.spec_from_loader("memoria", loader))
loader.exec_module(module)
keys = [set(texts) for texts in module.TEXT.values()]
assert all(k == keys[0] for k in keys)
for texts in module.TEXT.values():
    for line in texts["help"].splitlines():
        if line.startswith("  memoria "):
            assert any(line.split()[1] in words for words in module.COMMANDS.values()), line
PY
pass "três idiomas completos"
echo "Todos os testes passaram."

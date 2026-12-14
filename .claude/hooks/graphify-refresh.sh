#!/bin/sh
# graphify-refresh — MMC SessionStart hook.
# Hält den GDScript-Knowledge-Graph aktuell und teilt dem Agenten mit,
# dass/wie er ihn nutzen kann. AST-only, kein LLM, kostenlos (~4s).
# Eingerichtet von Forge. Entfernen: hooks-Block aus .claude/settings.local.json löschen.

GF=/home/itiger013/Dokumente/Github/graphify-godot/.venv/bin/graphify
PROJ=/home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
OUT="$PROJ/graphify-out/graph.json"

# Rebuild nur wenn Graph fehlt ODER eine Quelldatei neuer als der Graph ist.
NEEDS_BUILD=0
if [ ! -f "$OUT" ]; then
    NEEDS_BUILD=1
else
    NEWER=$(find "$PROJ" \( -name '*.gd' -o -name '*.tscn' -o -name '*.tres' \) -newer "$OUT" -print -quit 2>/dev/null)
    [ -n "$NEWER" ] && NEEDS_BUILD=1
fi

if [ "$NEEDS_BUILD" = "1" ] && [ -x "$GF" ]; then
    ( cd "$PROJ" && "$GF" update . >/dev/null 2>&1 )
fi

# Kontext für den Agenten (SessionStart-stdout wird in den Session-Kontext injiziert).
cat <<'EOF'
[graphify] MMC-Knowledge-Graph verfügbar: meat-machine-cycle/graphify-out/graph.json
(GDScript-Call-Graph, Vererbung, Signals — emits/connects). Vor Architektur-/Refactor-Arbeit nutzen:
  graphify query "<Frage>"          # relevante Code-Stellen über den Graph finden
  graphify explain "<Node-Label>"   # ein Symbol + seine Verbindungen (calls/inherits/emits)
  graphify path "A" "B"             # kürzester Abhängigkeitspfad zwischen zwei Symbolen
Report-Highlights: meat-machine-cycle/graphify-out/GRAPH_REPORT.md
EOF

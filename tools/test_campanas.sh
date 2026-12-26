#!/usr/bin/env bash
# Lanzador de la prueba de la Fase C (puerta de calidad del Barrio de las Campanas).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
GAMEDIR="$ROOT/game"
GODOT="$ROOT/tools/Godot_v4.8-stable_win64_console.exe"
if [ ! -f "$GODOT" ]; then
  GODOT="$ROOT/tools/Godot_v4.8-stable_win64.exe"
fi
cleanup() {
  rm -f "$GAMEDIR"/_city_*.gd "$GAMEDIR"/_city_*.gd.uid "$GAMEDIR"/_test_campanas.gd "$GAMEDIR"/_test_campanas.gd.uid
}
trap cleanup EXIT
for f in "$ROOT"/tools/city_*.gd; do
  cp "$f" "$GAMEDIR/_$(basename "$f")" || exit 1
done
cp "$ROOT/tools/test_campanas.gd" "$GAMEDIR/_test_campanas.gd" || exit 1
MSYS2_ARG_CONV_EXCL='--headless' "$GODOT" --headless --path game --script res://_test_campanas.gd
RC=$?
exit $RC

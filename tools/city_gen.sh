#!/usr/bin/env bash
# Lanzador de Valdoria rehecha (Fase B): copia los modulos a game/_city_*.gd,
# ejecuta el generador en modo headless y borra las copias.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
GAMEDIR="$ROOT/game"
GODOT="$ROOT/tools/Godot_v4.8-stable_win64_console.exe"
if [ ! -f "$GODOT" ]; then
  GODOT="$ROOT/tools/Godot_v4.8-stable_win64.exe"
fi
cleanup() {
  rm -f "$GAMEDIR"/_city_*.gd "$GAMEDIR"/_city_*.gd.uid
}
trap cleanup EXIT
for f in "$ROOT"/tools/city_*.gd; do
  cp "$f" "$GAMEDIR/_$(basename "$f")" || exit 1
done
MSYS2_ARG_CONV_EXCL='--path' "$GODOT" --path game --script res://_city_gen.gd
RC=$?
exit $RC

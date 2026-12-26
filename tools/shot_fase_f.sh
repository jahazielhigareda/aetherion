#!/usr/bin/env bash
# Lanzador de las capturas de referencia de Fase F (ventana real).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
GAMEDIR="$ROOT/game"
GODOT="$ROOT/tools/Godot_v4.8-stable_win64_console.exe"
if [ ! -f "$GODOT" ]; then
  GODOT="$ROOT/tools/Godot_v4.8-stable_win64.exe"
fi
cleanup() {
  rm -f "$GAMEDIR"/_shot_fase_f.gd "$GAMEDIR"/_shot_fase_f.gd.uid
}
trap cleanup EXIT
cp "$ROOT/tools/shot_fase_f.gd" "$GAMEDIR/_shot_fase_f.gd" || exit 1
MSYS2_ARG_CONV_EXCL='--path' "$GODOT" --path game --script res://_shot_fase_f.gd
RC=$?
exit $RC

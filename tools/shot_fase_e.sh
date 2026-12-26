#!/usr/bin/env bash
# Lanzador de la sonda de capturas de Fase E (ventana real).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
GAMEDIR="$ROOT/game"
GODOT="$ROOT/tools/Godot_v4.8-stable_win64_console.exe"
if [ ! -f "$GODOT" ]; then
  GODOT="$ROOT/tools/Godot_v4.8-stable_win64.exe"
fi
cleanup() {
  rm -f "$GAMEDIR"/_shot_fase_e.gd "$GAMEDIR"/_shot_fase_e.gd.uid
}
trap cleanup EXIT
cp "$ROOT/tools/shot_fase_e.gd" "$GAMEDIR/_shot_fase_e.gd" || exit 1
MSYS2_ARG_CONV_EXCL='--path' "$GODOT" --path game --script res://_shot_fase_e.gd
RC=$?
exit $RC

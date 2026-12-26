#!/usr/bin/env bash
# Lanzador de la sonda de rendimiento de Fase D (ventana real).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
GAMEDIR="$ROOT/game"
GODOT="$ROOT/tools/Godot_v4.8-stable_win64_console.exe"
if [ ! -f "$GODOT" ]; then
  GODOT="$ROOT/tools/Godot_v4.8-stable_win64.exe"
fi
cleanup() {
  rm -f "$GAMEDIR"/_measure_fase_d.gd "$GAMEDIR"/_measure_fase_d.gd.uid
}
trap cleanup EXIT
cp "$ROOT/tools/measure_fase_d.gd" "$GAMEDIR/_measure_fase_d.gd" || exit 1
MSYS2_ARG_CONV_EXCL='--path' "$GODOT" --path game --script res://_measure_fase_d.gd
RC=$?
exit $RC

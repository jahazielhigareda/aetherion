#!/usr/bin/env bash
# Lanzador de la sonda de rendimiento de Fase F (ventana real).
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
GAMEDIR="$ROOT/game"
GODOT="$ROOT/tools/Godot_v4.8-stable_win64_console.exe"
if [ ! -f "$GODOT" ]; then
  GODOT="$ROOT/tools/Godot_v4.8-stable_win64.exe"
fi
cleanup() {
  rm -f "$GAMEDIR"/_measure_fase_f.gd "$GAMEDIR"/_measure_fase_f.gd.uid
}
trap cleanup EXIT
cp "$ROOT/tools/measure_fase_f.gd" "$GAMEDIR/_measure_fase_f.gd" || exit 1
EXTRA=()
if [ -n "${CITY_F_GPU_INDEX:-}" ]; then
  EXTRA+=(--gpu-index "$CITY_F_GPU_INDEX")
fi
if [ -n "${CITY_F_VERBOSE:-}" ]; then
  EXTRA+=(--verbose)
fi
MSYS2_ARG_CONV_EXCL='--path' "$GODOT" "${EXTRA[@]}" --path game --script res://_measure_fase_f.gd
RC=$?
exit $RC

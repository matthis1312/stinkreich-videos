#!/usr/bin/env bash
# Draws the map and puts everything into Tintania.rbxl.
# Needs rojo and lune on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
lune run world/build.luau
rojo build default.project.json -o "${1:-Tintania.rbxl}"

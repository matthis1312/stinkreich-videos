#!/usr/bin/env bash
# Static analysis against the real Roblox API.
# Needs rojo, luau-lsp and stylua on PATH, plus ROBLOX_DEFS pointing at
# luau-lsp's scripts/globalTypes.None.d.luau.
set -euo pipefail
cd "$(dirname "$0")/.."
DEFS="${ROBLOX_DEFS:?set ROBLOX_DEFS to globalTypes.None.d.luau}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
rojo sourcemap default.project.json -o "$TMP/sourcemap.json" >/dev/null
luau-lsp analyze --platform=roblox --sourcemap="$TMP/sourcemap.json" --definitions=@roblox="$DEFS" \
	--base-luaurc=.luaurc --flag:LuauSolverV2="${SOLVER_V2:-false}" "$@" src

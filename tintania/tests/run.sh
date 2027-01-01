#!/usr/bin/env bash
# Builds the place and runs every spec, a few at a time.
#   tests/run.sh             everything
#   tests/run.sh server_     only specs whose name starts with "server_"
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/logs
[ -f build/Map.rbxm ] || lune run world/build.luau || exit 1
rojo build default.project.json -o build/test.rbxl >/dev/null || exit 1
jobs="${JOBS:-3}"
run() {
	name="$(basename "$1" .luau)"
	if lune run "$1" >"build/logs/$name.txt" 2>&1; then
		echo "ok    $name  $(tail -1 "build/logs/$name.txt")"
	else
		echo "FAIL  $name"
		grep -v "note" "build/logs/$name.txt" | head -40 | sed 's/^/      /'
		exit 1
	fi
}
export -f run
ls tests/specs/"${1:-}"*.luau | xargs -P "$jobs" -I{} bash -c 'run {}'
status=$?
[ $status -eq 0 ] && echo "all specs passed" || echo "some specs failed"
exit $status

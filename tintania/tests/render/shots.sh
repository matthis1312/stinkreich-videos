#!/usr/bin/env bash
# Pictures of the running game:  tests/render/shots.sh <out folder> <device> [name,name,...]
# Needs FONTS and THREE_DIR (node_modules with the @fontsource packages and three).
set -uo pipefail
cd "$(dirname "$0")/../.."
out="$1"; device="$2"; names="${3:-}"
mkdir -p "$out"
timeout 280 lune run tests/render/screens.luau "$out" "$device" "$names" 2>&1 | cut -c1-500 | head -"${LINES_SHOWN:-30}"
python3 - "$out" "$device" <<'PY'
import json, sys
out, device = sys.argv[1:3]
size = {'pc': [1600, 900], 'pad': [1600, 900], 'tablet': [1180, 820], 'phone': [844, 390]}[device]
jobs, draws = [], []
for line in open(f'{out}/{device}.list').read().split('\n'):
    if not line: continue
    name, plain = line.split(' ')[0], line.endswith(' plain')
    if not plain:
        file = f'{out}/{name}.scene.json'
        camera = json.load(open(file))['camera']
        jobs.append(dict(page='view', file=file, out=f'{out}/{name}.world.png', size=size, eye=camera['eye'], target=camera['target'], fov=camera['fov'], extent=150, shadowBias=5))
    draws.append(f'{out}/{name}.ui.json {out}/{name}.png' + ('' if plain else f' --bg {out}/{name}.world.png'))
json.dump(jobs, open(f'{out}/{device}.jobs.json', 'w'))
open(f'{out}/{device}.draws', 'w').write('\n'.join(draws) + '\n')
PY
[ "$(cat "$out/$device.jobs.json")" = "[]" ] || timeout 280 node tests/render/render.mjs "$out/$device.jobs.json"
xargs -P 3 -L 1 node ../eclipse/tests/render/ui.mjs < "$out/$device.draws" 2>&1 | grep -v wrote
exit 0

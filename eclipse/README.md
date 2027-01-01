# ECLIPSE: The Last Awakening

A Roblox anime open-world action RPG. Auf Deutsch: [ANLEITUNG.md](ANLEITUNG.md).

Open `Eclipse.rbxl` in Roblox Studio and press Play, or sync the sources with
[Rojo](https://rojo.space): `rojo serve`.

![The Fallen Kingdom](docs/images/vista.jpg)

*Pictures are renders from the preview tool in `tests/render`, not screenshots of Roblox.*

| | |
|---|---|
| World | 5 connected regions, 13 waystones, 55 enemy camps, 55 chests, 30 Echo Fragments |
| Fighting | 5 weapon types, combos, air attacks, perfect dodge, parry, stagger, 16 abilities in 4 schools, 4 transformations |
| Enemies | 20 kinds, 5 bosses with several phases |
| Character | level 60, 5 attributes, 27 weapons, 8 armours, 9 relics, tempering, titles, achievements |
| Quests | 12 main quests, side, survey, hidden and daily ones |
| Devices | keyboard, gamepad, phone, tablet; graphics Low to Ultra |

No images, meshes or sounds from third parties: shapes, icons, animations and the sound pack are all made in this folder.

## Documents

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) how the code is organised
- [docs/COLOR.md](docs/COLOR.md) what colours mean, and why
- [docs/AUDIO.md](docs/AUDIO.md) the sound pack, what is missing, how to upload it
- [docs/STUDIO_TEST.md](docs/STUDIO_TEST.md) what was tested, and what only Studio can show
- [docs/ROADMAP.md](docs/ROADMAP.md) what is done and what could follow

## Working on it

    rojo build default.project.json -o Eclipse.rbxl    build the place
    tools/check.sh                                     types, against the real Roblox API
    python3 tools/check_refs.py                        names of clips, sounds, icons, services
    tests/run.sh [prefix]                              play the game without Roblox
    python3 tools/make_audio.py                        synthesize the sounds again
    python3 tools/check_audio.py                       measure them

Needs `rojo`, `lune` and, for the type check, `luau-lsp`.

# Tintania

**Bring back the colours.** A cooperative painting adventure for Roblox.

![The village before and after](docs/images/before_after.jpg)

*All pictures in this folder are preview renders made by a tool of this repository, not screenshots from Roblox.*

German guide for players and for the owner of the game: [ANLEITUNG.md](ANLEITUNG.md)

## The game

| | |
|---|---|
| **Name** | Tintania (the same in every language, does not change) |
| **In one sentence** | A storybook land cut out of paper has lost its colours; you fill your brush at paint springs, mix red, yellow and blue, and everything you paint wakes up and does something. |
| **Genre** | Cooperative adventure with exploration, jumping and collecting. Nobody can lose. |
| **Audience** | About 8 to 14 and families; English and German |
| **Main mechanic** | Every grey thing shows the colours it wants. Two signs mean: mix them. A painted thing gets its power back: yellow drums throw you up, blue streams carry you, warm red air lifts your parasol, orange strips make you fast, violet moon lamps take away your weight, green leaves become steps. |
| **Look** | Paper cut-outs with a thick pen line. Grey pencil drawing first, full colour later. Colour always means "this is alive or useful". |
| **Mood** | Warm, funny, calm. The "enemies" are little drops of ink that are cheered up and become friends. |
| **Where it is going** | One new place at a time, each with a power of its own, and events in which the whole server paints together. See [docs/ROADMAP.md](docs/ROADMAP.md). |

A round in short: paint a place, at 90 % it bursts into full bloom for four minutes, then the page is turned and it
wishes for new colours. Three blooms wake the Great Blot, a shy giant who has to be made to laugh. Five places and the
giant bring back the six stripes of the rainbow.

![The four places around the village](docs/images/places.jpg)

## Play it

Open `Tintania.rbxl` in Roblox Studio and press **Play**. Saving needs the game to be published and
*Game Settings → Security → Enable Studio Access to API Services*.

## How the project is built

```
default.project.json     what goes where in Roblox (Rojo)
src/                     all code, in the folders of the Roblox explorer
  ReplicatedFirst/         loading screen
  ReplicatedStorage/       Configurations (all numbers and texts), Modules (shared code, UI kit)
  ServerScriptService/     MainServer, DataManager, PlayerManager, GameSystems
  StarterGui/              HUD, MainMenu, Notifications, Settings, Windows
  StarterPlayer/           one LocalScript and the controllers
world/                   draws the map: kits (models), districts (where they stand), lib (pen and paper)
tests/                   specs, play-through bots, measurements, preview renderer
tools/build.sh           draws the map and writes Tintania.rbxl
tools/check.sh           static analysis against the Roblox API
```

More about the inside: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). What changed: [CHANGELOG.md](CHANGELOG.md).

### Commands

Needs [Rojo](https://rojo.space) 7, [Lune](https://lune-org.github.io) 0.10 and, for the analysis, luau-lsp.

```
tools/build.sh                       draw the map, write Tintania.rbxl
tools/check.sh                       static analysis (ROBLOX_DEFS: luau-lsp's globalTypes.None.d.luau)
tests/run.sh [server_|play_|tour_]   all specs, or only some of them
```

The specs run the whole game, server and clients, in the emulator of this repository
([../eclipse/tests/emulator](../eclipse/tests/emulator)). It is not Roblox: what only Studio can show
is listed in [docs/STUDIO_TEST.md](docs/STUDIO_TEST.md).

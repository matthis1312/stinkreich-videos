# Architecture

## Who decides what

The server owns every number: health, damage, cooldowns, energy, loot, quests, saves. The client
sends wishes ("light attack, looking there") through `Shared/Net`, which checks type, size and
rate of every argument against `Shared/NetDefinitions`. `CombatService` checks timing, range and
resources again. The client shows a blow at once and corrects itself if the server disagrees.

Characters move on their own client, as usual in Roblox. `WorldService/Guard` watches for
impossible speeds and falls.

## Folders

    ReplicatedStorage/Configurations   all numbers and texts; start here to change the game
    ReplicatedStorage/Shared           code both sides use: damage, terrain shape, network, rigs, clips
    ReplicatedStorage/Modules          tools: UI library, part kit, particles, signals, log
    ServerScriptService/*Service       one responsibility each; Bootstrap starts them
    ServerScriptService/PlayerData     profile template, validation, session-locked DataStore
    StarterPlayerScripts/Controllers   the client; init.luau starts them in order
    StarterGui/*                       one module per view, opened by Controllers/Interface

Services reach each other through `Services.X`, controllers through `Client.X`, never by
requiring one another. Each has `Init` (own state), then `Start` (others are ready).

## World

`WorldBuilder` raises the world when the server starts. `Shared/TerrainField` is one pure function
for the height and material of the land; the map draws from the same function. Regions are in
`WorldService/Regions`, reusable buildings in `WorldService/Kits`, positions of camps, chests and
people in `Configurations/WorldContent` and `NpcConfig`.

To bake the world into the place file instead, run this in Studio's command bar and save:

    require(game.ServerScriptService.WorldService.WorldBuilder).build()

## Light

Every region has two light profiles in `RegionConfig`; `Controllers/Sky` blends them. The sky always
shows a night hour. `WorldService/Radiance` strengthens the lamps and tags what glows when the world
is built; `Controllers/Glow` moves a fixed number of halos, lights and moonbeams to whatever matters
most near the camera. The numbers per graphics preset are in `SettingsConfig`.

## Animation

No animation assets. `Shared/Rig/Clips` holds key poses, `Animator` blends them and moves the
joints of players, people, enemies and bosses on each client.

## Enemies

Enemies are numbers on the server. `EnemyService/Brain` decides, `Motion` moves, one batched
message a tick tells the clients, which build and animate the bodies. Distant camps sleep.

## Adding things

- Enemy, weapon, ability, quest: a new entry in its config. `tools/check_refs.py` finds misspelled names.
- Sound: a cue in `AudioConfig.Cues`; a new sample needs a function in `tools/make_audio.py`.
- Place on the map: an entry in `WorldContent`; then run `tests/run.sh world_`.

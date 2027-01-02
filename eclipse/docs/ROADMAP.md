# Roadmap

## Done

1. Character, camera, movement, world, light
2. Combat, animation, abilities, enemies
3. All five regions, people, quests, exploration
4. Inventory, weapons, progression, saving
5. Bosses, cinematics, effects
6. Parties, interface on all devices, optimisation, tests

## In progress: the living world

State before this round: 41 test files with 2,111 checks passed, no findings in the static
analysis, no broken references. What was missing is listed here in the order it is being built.
Every step keeps the map, the places of things and their colliders; nothing is rebuilt that works.

| Step | What changes | Where | How it is checked |
|---|---|---|---|
| 1. Models | 45 flagged models get better proportions, real detail and one style; before and after pictures, a critic compares each with its reference | `WorldService/Kits`, `Shared/Rig` | `tests/render/review.json`, [MODEL_REVIEW.md](MODEL_REVIEW.md), part counts |
| 2. Things that answer | Lanterns, signs and banners swing, crystals sing, mushrooms bounce, bells ring when struck, grass bows to every blow, statues turn their heads | `Controllers/Touch`, `Foliage`, `Audio` | `client_touch` |
| 3. Lives | Deer, fish, frogs, moths that land on somebody who stands still, eyes in the Void that close when looked at | `Foliage/Critters` | `client_wildlife` |
| 4. People | Townsfolk greet, comment on the hour and on deeds, blink, flinch | `Controllers/Npcs`, `NpcConfig` | `client_people` |
| 5. The Pulse | Every few minutes the black sun draws breath and a wave of light runs over the land, the same for everybody | `Controllers/Pulse`, `Sky` | `client_pulse` |
| 6. Polish | Hard cuts, stiff gestures, empty corners, unfinished details found by the audit | everywhere | existing tests and pictures |

Rules for all of it: client side only, pooled, switched off with distance, fewer with the lower
presets, calmer while somebody fights, no reward that a client could claim by itself.

## Next, in this order

1. Go through [STUDIO_TEST.md](STUDIO_TEST.md) and fix what it shows; light and feel need a human eye
2. Upload the sound pack and balance the volumes
3. Play with friends and adjust experience and gold: after all quests a tester is at the level cap with gold to spare

## Ideas, not built

- Dungeons for parties, harder versions of the bosses
- Trading between players, guilds
- Meshes and textures by an artist in place of built shapes
- More languages (all texts are English)

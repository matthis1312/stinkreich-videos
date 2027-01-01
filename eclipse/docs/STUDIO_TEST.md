# What was tested, and what is left for Studio

## Tested without Roblox

Roblox Studio does not run on the machine this was built on. Instead the complete game, server and
client, runs in an emulator written for it (`tests/emulator`), which behaves like Roblox as far as
the documentation describes it. Tests press real keys, buttons and fingers:

- every main, side, hidden and survey quest from start to end
- every ability at level 1 and 5, all 4 transformations, all enemies, all 5 bosses with all phases
- every waystone, chest, fragment, flame and person used with the key a player would press
- every page on five devices: nothing off screen, overlapping or too small for a finger
- a walkable way to every camp, chest, person and boss gate (all regions but the sky islands)
- saving, two sessions at once, 20 kinds of forged messages
- length of fights on every level
- halos, borrowed lights and moonbeams stay within the limits of each graphics preset

## Only Studio can show this

An emulator is not Roblox. Please go through this once and note what is wrong:

- [ ] The game starts, the loading screen goes away, no red lines in *View → Output*
- [ ] How long the world takes to build, and whether there are holes in the ground
- [ ] Light: too dark or too bright? First the *Brightness* slider in the game's settings. For good:
      `Exposure`, `Ambient` and `Outdoor` per region in `Configurations/RegionConfig`
- [ ] Glow: too strong? `Intensity` and `Threshold` of the bloom in `Controllers/Sky`; halos in `Controllers/Glow`
- [ ] The golden light over the quest goal: visible from afar, but not in the way?
- [ ] Warm light on your character and the crimson outline on a locked enemy: subtle enough?
- [ ] Moonbeams, stardust and the ring around the moon look soft, with no hard edges
- [ ] The Eclipse stands in the sky above the castle and looks right
- [ ] The body of your avatar in armour: nothing sticks out, weapons lie in the hand
- [ ] Running, jumping, gliding, climbing the vines: does it feel good?
- [ ] Swings, camera shake and hit-stop: strong enough, too strong? (Settings has sliders)
- [ ] Sound and music after uploading the pack: volume of effects against music
- [ ] The updrafts carry you up to the Sky Kingdom and between its islands
- [ ] Frame rate on a phone with *Low* and on a PC with *Ultra* (Shift+F5 shows it)
- [ ] *Test → Clients and Servers* with 2 players: party, fighting a boss together
- [ ] Publish, play, leave, come back: everything is still there

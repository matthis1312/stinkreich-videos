# Sound

Roblox only plays sounds that were uploaded to an account, so the ids cannot be part of this
project. `Configurations/AudioAssets.luau` is therefore **empty on purpose**: no id is invented.

## Until the pack is uploaded

Every sample has a chain of stand-ins in `AudioConfig.Samples`: sounds that come with the Roblox
client. At start the game tests which of them load and uses the first that does. Two samples have
no stand-in and stay silent: **`inst_pad`** and **`inst_choir`**, the soft layers of the music.
With stand-ins the music is thin and effects are rough; upload the pack before judging them.

## The pack

`audio/` holds 71 original sounds: blades, steps, magic, creatures, interface, ambience loops and
eight instruments. `tools/make_audio.py` calculates them from noise and sines, so there is no
foreign recording and no licence to ask for. The music itself is composed while playing, from
these instruments (`Controllers/Audio/Music`), with its own key and mood per region and extra
layers in fights.

## Uploading

By hand: *create.roblox.com → Creations → Development Items → Audio → Upload*, then write each id
into `AudioAssets.luau` as `parry = 1234567890,`.

With the tool:

1. On *create.roblox.com → Open Cloud → API Keys* create a key with **Assets: Read and Write**.
2. `export ROBLOX_API_KEY=...`
3. `python3 tools/upload_audio.py --user YOUR_USER_ID` (or `--group`, `--dry` to only look)
4. Build the place again with Rojo, or paste `AudioAssets.luau` into Studio.

Roblox limits how many sounds an account may upload a month. The tool remembers what is done and
continues when it is started again. It follows the Open Cloud documentation but **has not been run
against Roblox yet**. Never put the key into a file of this project.

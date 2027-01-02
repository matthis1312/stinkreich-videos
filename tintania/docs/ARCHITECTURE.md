# How Tintania works inside

## Two sides

The **server** owns everything that counts: how much colour a thing still wants, what is in a player's pots, drops, levels,
unlocked ways, the Blots and the Great Blot. It never repaints or animates anything. It writes a handful of attributes
on models and on folders in `ReplicatedStorage.State`.

The **client** draws. It reads those attributes and turns them into colour that runs over paper, mill wheels that start to
turn, ink that hops, music that gets fuller. If the client is slow, the game rules are not.

```
player aims and presses
  Controllers/Brush     draws the splash at once and sends  Splash(number, id, colour, where)
  RemoteEvents          Net checks type, size and rate of every argument
  GameSystems/Painting  enough paint? enough time passed? does this brush reach that far? does the thing want it?
  GameSystems/Canvas    takes one off the attributes Red / Yellow / Blue of the model
  GameSystems/Deeds     statistics, stamps, story and daily wishes hear about it
  Controllers/Canvas    sees the attribute change and lets the colour run over the parts
  Controllers/Brush     gets Painted(number, result, colour, left) and corrects the pot if it guessed wrong
```

## Server

`MainServer` is the only Script. It loads `GameSystems`, runs `Init` on all of them and then `Start`.

| Module | Job |
|---|---|
| `DataManager` | loads and saves profiles, sends changes to the client once a frame |
| `DataManager/ProfileStore` | one profile, one server: a lock with a time limit in the data store |
| `DataManager/Template` | shape of a profile; repairs and upgrades whatever is stored |
| `PlayerManager` | district a player is in, falling into the sea, travelling, what others see |
| `Painting` | pots, springs, splashes |
| `Canvas` | the 239 things and what they want; which ways are open |
| `Districts` | progress, full bloom, turning the page, the rainbow |
| `Blots`, `GreatBlot` | where ink hops and when; the giant's rounds, rain and rings |
| `Rewards`, `Deeds` | the only places that give something and that remember something |
| `Atelier`, `Tintlings`, `Secrets`, `Villagers` | shop, companions, torn pages, conversations |

### What a changed client cannot do

- Everything a client may send is listed in `Configurations/Remotes` with its types and how often it may come. NaN, infinite,
  too long, too many: dropped before any game code sees it.
- Prices, rewards, levels, pots, ranges and cooldowns are read on the server, never taken from a message.
- There is no check against a character that teleports. Players own the movement of their character in Roblox, and the
  streams, drums and warm air of this game move it in ways a check could hardly tell from cheating. Whoever teleports
  gains nothing over others: the game is cooperative, has no ranking and no trading.

### Saving

Store `Tintania_Profiles_v1`, key `player_<UserId>`, a record `{ Data, Session, Meta }`. Saved every 120 seconds, when somebody
leaves and when the server closes. Only the server named in `Session` may write; a lock is given back when a player leaves and
expires after 300 seconds if a server has crashed. If a profile cannot be opened, the player is sent away with a
friendly text in both languages instead of starting with an empty one. In Studio without access to the data store the
game runs and says on the title screen that nothing is kept.

To change the shape of a profile: raise `VERSION` in `Template`, add an entry to `UPGRADES`.

## Client

`Client.client.luau` is the only LocalScript besides the loading screen. `Controllers` runs in a fixed order, once per frame
after the camera and, for poses, right before physics. A controller that fails is reported and does not stop the others.

- **Canvas, Land, Alive** colour and move the world. Everything that moves in a frame is collected and moved with a single
  `BulkMoveTo`. Things far away are moved less often or not at all; grey things do not move, so an unpainted world costs
  next to nothing.
- **Fx** has a fixed number of parts that are used again and again.
- **Interface** owns the layers and builds a view when it is needed. Views live in `StarterGui` and are put together from
  `Modules/UI`. Icons are drawn with `Path2D`; there is not one image asset in the game.
- **Device** turns mouse, keys, fingers and gamepad into the same few wishes, and changes over in the middle of the game.
- **Sounds, Music** play the sounds every Roblox client comes with, slower, faster or as a tune. `Configurations/Audio` tells
  how to put own recordings in front of them.

Three effect levels (few, normal, many) and an automatic one decide how many snippets, signs and moving things there are.

## The map is drawn by code

`world/build.luau` draws every model with a pen (`world/lib/Paper`) and writes `build/*.rbxm`, which Rojo puts into the place. No map is
built while the game starts. The name of a part is its role (`Main`, `Light`, `Ink`, `Fix` ...); `Configurations/Hues` knows how
each role looks in every colour and as a pencil drawing, so one model works in six colours.

Models that can be painted carry the tag `Paintable` and the attributes `Kind`, `Fn` (the power), `Choices` (hues it may wish for) and `Need`.

**A new thing to paint:** draw it in a kit, place it in a district with `stage:put`, run `tools/build.sh`. The server finds it by its
tag, counts it into its district and the client colours and animates it. The test `world_reach` says whether it can be reached.

**A new wish of the day, stamp, hat or brush:** one line in the matching file in `Configurations`.

Two places of the usual Roblox layout stay empty on purpose: `ServerStorage`, because every model is either part of the map or
needed by the clients, and `StarterPack`, because the brush is drawn by the game and is not a Roblox tool.

## Tests

`tests/run.sh` builds the place and runs the real server and real clients in an emulator. Bots press keys, click, tap and
steer like a player. Measurements: `tests/measure`. Preview pictures: `tests/render`.

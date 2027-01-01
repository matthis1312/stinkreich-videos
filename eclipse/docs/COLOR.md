# Colour that leads the eye

How Pixar's films use colour, what follows from it here, and where it is in the code.

## What Pixar does

| | Source |
|---|---|
| A **color script** maps the hues of the whole film before it is made, so that colour follows the story | [TED](https://ideas.ted.com/how-color-helps-a-movie-tell-its-story/) |
| A colour is **withheld** so that it hits when it appears: no green in *WALL-E* before the plant | [TED](https://ideas.ted.com/how-color-helps-a-movie-tell-its-story/) |
| **Saturation is life**: *Up* turns almost black and white with grief and regains colour with new company | [AWN](https://www.awn.com/animationworld/going-simplexity) |
| Light exists to tell the time, set the mood and **guide the audience's eye** (Danielle Feinberg) | [HuffPost](https://www.huffpost.com/entry/danielle-feinberg-ted-talk_n_572797e9e4b0f309baf17872) |
| Guiding the eye is the first task of lighting; colour and light build tension (Sharon Calahan) | [YourStory](https://yourstory.com/2017/05/gafx-2017-sharon-calahan-using-light-tell-stories) |
| A main actor can **be** a light: Joy in *Inside Out* shines on others and is shaped with colour, not brightness | [IndieWire](https://www.indiewire.com/features/general/immersed-in-movies-lighting-joy-from-inside-out-186974/) |
| Colour must do all this **without calling attention to itself** | [TED](https://ideas.ted.com/how-color-helps-a-movie-tell-its-story/) |

These pages could not be opened from the machine this was written on; the table rests on the
summaries a web search gave of them. The rules below are our own conclusions for a game.

## What follows for this game

| Rule | In the game | Code |
|---|---|---|
| Withhold colours and give each one meaning | crimson = danger, green = safe, gold = the way on and things to find | `Configurations/ColorConfig` |
| A white-hot rim, not another hue, for blows that break a guard | the old pink was lost among the pink lights of the Void Lands | `Controllers/Hazards` |
| Gold calls, blue rests | waystones and Echo Fragments wait in gold; an attuned waystone turns blue | `Controllers/Scenery` |
| Light shows the way | a column of gold over the quest's goal, sparks that fly ahead; can be switched off | `Controllers/Beacon` |
| One main actor | warm light on the player, crimson outline on the locked enemy, paler spells of other players | `Controllers/Glow`, `Vfx` |
| The background knows when to be quiet | halos, dust and moonbeams dim in a fight | `Glow.Focus` |
| Saturation is life | colour drains near death; a region whose boss has fallen regains warmth | `Vfx`, `Controllers/Sky` |
| No colour, no call | abilities that cannot be learned yet are grey, those that can are bright | `Inventory/Skills` |

## Measured, not guessed

`tests/specs/color_signals` measures the distance (CIE Lab) between each signal and the lights of
every region. Below about 20 two colours are easily confused.

| Signal | Worst place | Before | Now |
|---|---|---|---|
| Blow that breaks a guard | Void Lands | 14 | 56 |
| Safe place | Forgotten Depths | 9 | 43 |
| Quest and finds | Sky Kingdom | 6 | 33 |
| Waystone not yet attuned | Fallen Kingdom | 0, the blue of the castle windows | 26 |

Danger and safety also differ strongly in brightness, for players who cannot tell red from green.

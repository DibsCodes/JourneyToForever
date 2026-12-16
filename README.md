# Journey to Forever

![Journey to Forever in game: the bar in the whole-journey view, with its tooltip showing all three views](docs/screenshot.png)

An experience bar for World of Warcraft: Forever with three views. Click the bar to switch between them:

1. **This level**: progress to your next level, like a normal XP bar.
2. **These ten levels**: progress through your group of ten levels. At level 22 the bar runs from 20 to 30.
3. **The whole journey**: progress from level 1 to 60.

Hover the bar to see all three at once, with the XP left to go. Rested XP shows as a lighter stretch past the fill.

## Options

Under **Options > AddOns > Journey to Forever**, or type `/jtf` (or `/journeytoforever`, or right-click the bar):

- Lock or unlock the bar to move it
- Width and height
- Bar texture and border, from the game's own and any LibSharedMedia media your other addons bring
- Border size
- Colors for the bar, rested XP, border, background and the XP bars
- Show or hide the XP bars: the nine small lines that split the bar into ten parts
- Bar text: always, on mouseover, or never

Slash commands: `/jtf lock`, `/jtf unlock`, `/jtf reset` (puts the bar back in its starting spot).

## How the views are worked out

The XP needed for each level comes from the game's own table (patch 1.60.1, 4,084,700 XP from 1 to 60). The game's figure for your current level always wins and is remembered, so the bar stays right if Blizzard changes the table.

## Libraries

Embeds LibStub, CallbackHandler-1.0 and LibSharedMedia-3.0 (each under its own licence).

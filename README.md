# Journey to Forever

![Journey to Forever in game: the bar in the whole-journey view, with its tooltip showing all three views](docs/screenshot.png)

An experience bar for World of Warcraft: Forever with three views. Click the bar to switch between them:

1. **This level**: progress to your next level, like a normal XP bar.
2. **These ten levels**: progress through your group of ten levels. At level 22 the bar runs from 20 to 30.
3. **The whole journey**: progress from level 1 to 60.

Right-click the bar to see all three at once, with the XP left to go. Right-click also shows your XP per hour (this session and this level) and your time played on each level. Rested XP shows as a lighter stretch past the fill, and the XP from quests you can turn in now shows in green.

## Options

Under **Options > AddOns > Journey to Forever**, or type `/jtf` (or `/journeytoforever`, or shift-right-click the bar). Two tabs:

**Look and Feel**
- Lock or unlock the bar to move it
- Horizontal or vertical (a vertical bar fills from the bottom up, with its text beside it)
- Length and thickness
- Bar texture and border, from the game's own and any LibSharedMedia media your other addons bring
- Border size
- Colors for the bar, rested XP, completed quests, border, background and the XP bars
- Show or hide the completed quest XP
- Show or hide the XP bars (nine lines that split the bar into ten equal parts, or in the whole journey, lines at levels 10, 20, 30, 40 and 50) and rested XP
- Fade the bar until you point at it, and how see-through it is while faded

**Information**
- Show the text always, on mouseover, or never
- What the text shows: current / total (percent), current / total, percent, XP to go, percent and XP to go, or current XP
- Start the text with the levels (Level 22, or Level 20 to 30), short numbers (19.9K), and text size
- Which view the bar shows
- Show or hide the "Right-click for more info" hint
- Show or hide the XP per hour and the time played in the tooltip

Slash commands: `/jtf lock`, `/jtf unlock`, `/jtf reset` (puts the bar back in its starting spot), `/jtf times` (your time on each level, in chat).

## Time played

The game only keeps two numbers: your total time played and your time on your current level. So the level you are on when you install Journey to Forever gets its full time, each level you finish after that is recorded, and the levels before the addon show added up together. The tooltip lists each level in your current group of ten and one line for each earlier group; `/jtf times` lists every recorded level.

## How the views are worked out

The XP needed for each level comes from the game's own table (patch 1.60.1, 4,084,700 XP from 1 to 60). The game's figure for your current level always wins and is remembered, so the bar stays right if Blizzard changes the table.

## Libraries

Embeds LibStub, CallbackHandler-1.0 and LibSharedMedia-3.0 (each under its own licence).

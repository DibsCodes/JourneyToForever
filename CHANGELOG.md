# Changelog

## 0.3.0

- New **Fade until mouseover** option on the Look and Feel tab: the bar turns see-through until you point at it, then fades back in. **Faded opacity** sets how see-through (0% hides it until you point at it; 30% by default). Off by default. The bar stays solid while its tooltip is open and while it's unlocked

## 0.2.0

- Hovering the bar no longer opens the tooltip. A small "Right-click for more info" shows instead, and a right-click opens the tooltip (right-click again to close it)
- The options moved to shift-right-click (`/jtf` still opens them)
- The options now have two tabs: **Look and Feel** and **Information**
- The bar can run vertically, filling from the bottom up, with its text beside it on the side with more room. Width and height are now Length and Thickness, so switching keeps your size
- New text options on the Information tab: what the text shows (current / total (percent), current / total, percent, XP to go, percent and XP to go, or current XP), whether it starts with the levels, short numbers (19.9K), and text size. The default text now reads "Level 20 to 30  60,700 / 331,800 (17.7%)" in the ten-level and journey views too
- The "Right-click for more info" hint can be turned off
- In the whole-journey view, the XP bar lines mark levels 10, 20, 30, 40 and 50, where each falls by XP (most of the bar is the climb from 50 to 60)
- The XP from quests ready to turn in shows in green past your XP, with the total in the tooltip. Look and Feel has a switch to hide it and a color for it
- The tooltip shows your time played: this level so far, each finished level in your group of ten, earlier groups added up, and your total. Levels from before the addon show added up together, since the game only keeps your total and current level. `/jtf times` lists every level in chat, and the Information tab can hide it
- The tooltip shows your XP per hour this session (since you logged in, kept over a /reload) and on this level (from the game's time played, so it covers the whole level), and about how long the next level will take at this session's pace. The Information tab can hide it
- The addon list shows the Journey to Forever logo as the addon's icon

## 0.1.1

- First CurseForge release. No changes in game since 0.1.0

## 0.1.0

- First version. An experience bar with three views, and a click on the bar switches between them:
  - **This level**: progress to your next level, like the game's own bar
  - **These ten levels**: progress through your group of ten levels (at level 22, from 20 to 30)
  - **The whole journey**: progress from level 1 to 60
- The view is kept for each character
- Rested XP shows past the fill, and hovering the bar shows all three views with the XP left to go
- Options under Options > AddOns, and in a window from `/jtf` (or `/journeytoforever`, or a right-click on the bar): lock and move the bar, width, height, bar texture, border and border size (the game's own and any from LibSharedMedia), colors for the bar, rested XP, border, background and XP bars, the nine XP bar lines on or off, and when to show the text
- `/jtf lock`, `/jtf unlock`, `/jtf reset`

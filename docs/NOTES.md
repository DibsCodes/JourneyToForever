# Journey to Forever: project notes

Read this first when picking the addon up again.

## Target

WoW Forever only (`## Interface: 16001`, build 1.60.1). Not Retail or Classic.

## Where things live

- Repo: `~/Projects/JourneyToForever`, public at github.com/DibsCodes/JourneyToForever, branch `main`.
- Game copy: `_forever_/Interface/AddOns/JourneyToForever` is a **real folder holding the newest release**,
  not a link to the repo. `tools/install-release.sh` puts it there from the highest tag (it writes the tag into
  a `RELEASE` file in that folder). Unreleased work never reaches the game.
- CurseForge: project ID 1880700 (`## X-Curse-Project-ID` in the TOC); the GitHub push webhook already exists.
  A tag `vX.Y.Z-beta` builds a beta, `vX.Y.Z` a full release, and a push to main alone builds an alpha.
- Releasing: commit on main, tag, push **the tag first**, wait 90 s, then push main (pushing both together
  made CurseForge build alphas and drop betas for DibsUI). Then `gh release create` with the zip from
  `tools/build-zip.sh` (`--prerelease` for a beta) and run `tools/install-release.sh`.
- Addon list icon: `Media/Icon.tga`, 128x128 32-bit TGA made from `logo.png`
  (`magick logo.png -resize 128x128 -alpha on -type TrueColorAlpha -depth 8 -compress none -orient BottomLeft Media/Icon.tga`).
  It ships; `logo.png` itself does not.
- Images: `logo.png` and `art/` (the user's logo; `art/logo-medallion.png` is a square close-up) and
  `docs/screenshot.png` (in the README) are left out of both packages.

## Files

| File | What it holds |
|---|---|
| Locales.lua | Every string the player sees (English, fallback to the key) |
| Core.lua | Saved settings and defaults, events, `/jtf` |
| Experience.lua | XP-per-level table and the math for the three views |
| TimePlayed.lua | Time on each level from `TIME_PLAYED_MSG`; records each finished level in `JourneyToForeverCharDB.levelTimes`; `/jtf times` |
| XPRate.lua | XP per hour: session XP counted from `PLAYER_XP_UPDATE` (level-ups included) in `JourneyToForeverCharDB.session`; level rate = UnitXP / time on this level |
| Bar.lua | The bar: background, rested, fill, nine lines, text (and `ns:FormatBarText`), hint, border, tooltip, drag and click; horizontal or vertical |
| Options.lua | The options page with two tabs (Look and Feel, Information), built twice: Options > AddOns and the `/jtf` window |

Saved: `JourneyToForeverDB` (account: look, position, learned XP per level), `JourneyToForeverCharDB`
(character: the view).

## Decisions

- XP table: classic 1-60 values, which match every published Forever bracket total (27,600 / 139,600 /
  331,800 / 655,400 / 1,151,700 / 1,778,600; 4,084,700 in all). `UnitXPMax` for the current level wins and is
  saved in `learned`, so a Blizzard change corrects itself as players level.
- "These ten levels" at levels 1-9 runs from 1 to 10; at the cap every view is full and reads "Max level".
- XP bar lines: nine lines (ten equal parts) in the level and ten-level views. In the whole journey, lines at
  levels 10, 20, 30, 40 and 50, placed by XP (`ns:GetJourneyMarks`), so they bunch toward the start
  (level 10 is under 1%, level 50 about 56%) (2026-12-17, the user's ask).
- The options are one page built twice, not `Settings.OpenToCategory`, so `/jtf` works in combat too.
- Hover shows only a small "Right-click for more info" hint (can be turned off); right-click opens the tooltip,
  shift-right-click the options (2026-12-17, the user's ask).
- `width`/`height` in the saved settings are the bar's length/thickness whichever way it runs, so switching
  to vertical keeps the size. A vertical bar's text and tooltip go on the side of the screen with more room.
- Tabs are the game's `PanelTopTabButtonTemplate` (falls back to plain buttons if that template is missing).
- Completed quest XP (2026-12-17, the user's ask): green overlay from your XP to XP + the rewards of quests ready
  to turn in (`C_QuestLog.ReadyForTurnIn`, falling back to `IsComplete`). The reward comes from
  `GetQuestLogRewardXP(questID)`, which isn't in the API docs for Forever; if it's missing the overlay just never
  shows. Recounted 0.3 s after a burst of `QUEST_LOG_UPDATE` / `QUEST_TURNED_IN`. Layers: rested, quest, fill.
- Time played (2026-12-17, the user's ask): the game has no per-level history, only total and this level
  (`TIME_PLAYED_MSG`). Levels before the addon (or while it was off) show as one added-up line. Asks with
  `RequestTimePlayed` 3 s after login/reload and 5 s after a level-up, with `TIME_PLAYED_MSG` unregistered from
  the chat frames only while its own request is pending (so `/played` still prints). Any answer, including
  other addons' requests, resyncs. The finished level's time at level-up is the estimate since the last answer.
- XP per hour (2026-12-17, the user's ask): session = since login, kept over /reload (GetTime keeps running;
  `isInitialLogin` starts a new one). Level = UnitXP / `ns:GetLevelTime()`. Both need a minute and some XP
  before showing a rate. "Level N in about" uses the session pace (an extra, easy to drop).
- Fade until mouseover (2026-12-20, the user's ask): `fadeOut` (off by default) and `fadeAlpha` (percent, 30).
  The whole bar frame's alpha (text, hint and border with it) fades over 0.25 s by an OnUpdate that removes itself.
  Solid while hovered, while its tooltip is open, and while unlocked or dragging (so it can be found to move it).
- Extras beyond the brief: rested XP overlay (on by default), background and XP bar line colors, border
  size, text mode (default on mouseover), right-click opens the options.

## Testing

- UIForever (headless, profile `~/.cache/jtf-uiforever-profile`, driver `devResources/DibsUI/tools/sim.mjs`).
  Fake XP with `UnitLevel=function() return 22 end UnitXP=... UnitXPMax=... GetXPExhaustion=...` then
  `JourneyToForeverBar:Click()` to redraw.
- 0.1.0 sim (2026-12-16): 0 errors. Checked all three views at level 22 (45.2% / 18.3% / 5.6%, matching the
  table by hand), rested overlay, unlock overlay, lock/unlock/reset commands, texture and border menus
  (texture previews show), Solid border/texture, `/jtf` window, Options > AddOns page opens.
- In game (user's screenshot, 2026-12-16): the bar, tooltip and journey view work at level 29.
- 0.2.0-beta released 2026-12-17. 0.3.0-beta (fade until mouseover) released 2026-12-20. 2026-12-17 sim: 0 errors. Hover hint / right-click tooltip / shift-right-click options; both option tabs;
  all six text formats, short numbers, levels off; vertical bar on the left and right halves with tooltip.
- 2026-12-20 sim (fade until mouseover): 0 errors. Defaults fill in (off, 30); faded 0.30, hovered 1.00, tooltip
  open 1.00, after leaving 0.30, unlocked 1.00, opacity 0 gives 0.00, fade off 1.00; the Fading section fits the
  `/jtf` window.
- Not checked in game yet: the fade with a real mouse, the tabs in the real client, vertical bar textures, real XP events, level-up, dragging, color picker, LibSharedMedia media from other
  addons.

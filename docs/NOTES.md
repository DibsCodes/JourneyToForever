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
- Images: `logo.png` and `art/` (the user's logo; `art/logo-medallion.png` is a square close-up) and
  `docs/screenshot.png` (in the README) are left out of both packages.

## Files

| File | What it holds |
|---|---|
| Locales.lua | Every string the player sees (English, fallback to the key) |
| Core.lua | Saved settings and defaults, events, `/jtf` |
| Experience.lua | XP-per-level table and the math for the three views |
| Bar.lua | The bar: background, rested, fill, nine lines, text, border, tooltip, drag and click |
| Options.lua | The options page, built twice: Options > AddOns and the `/jtf` window |

Saved: `JourneyToForeverDB` (account: look, position, learned XP per level), `JourneyToForeverCharDB`
(character: the view).

## Decisions

- XP table: classic 1-60 values, which match every published Forever bracket total (27,600 / 139,600 /
  331,800 / 655,400 / 1,151,700 / 1,778,600; 4,084,700 in all). `UnitXPMax` for the current level wins and is
  saved in `learned`, so a Blizzard change corrects itself as players level.
- "These ten levels" at levels 1-9 runs from 1 to 10; at the cap every view is full and reads "Max level".
- The nine XP bar lines always split the bar into ten equal parts, in every view.
- The options are one page built twice, not `Settings.OpenToCategory`, so `/jtf` works in combat too.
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
- Not checked in game yet: real XP events, level-up, dragging, color picker, LibSharedMedia media from other
  addons.

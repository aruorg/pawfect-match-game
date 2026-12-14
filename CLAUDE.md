# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Pawfect Match is a Godot 4.x cat-matchmaking game. The **hifi prototype** is playable from start to finish with real art and music: title → studio → match check → three dates with a minigame each → result after every date → couple page → ending after three couples.

- GDScript only — do not use C#.
- Renderer: Compatibility (GL Compatibility, also for mobile); target platform is a web export.
- Base resolution **1280x720**, stretch mode `canvas_items` (aspect `keep`): the game keeps its 16:9 shape and is centred, with black bars in wider or taller windows. Screens are laid out for exactly 1280x720.
- Physics: Jolt Physics (3D).

## Game rules

Source: the *Pawfect Match — Development Spec* (Dec 4, 2026) plus the team's later decisions, which are written down here. **The game design document is out of date**: it still describes XP, studio levels, a score, an "Okay" result and twelve loose traits, none of which exist any more. Trust this file and the code over it.

Every number is a named constant, so it can be tuned in the file given.

- **Flow:** title → How to play (automatically the first time; later from its button) → studio (the hub) → pick two cats → match check → up to 3 dates (cafe, park, seafood restaurant) → result screen after each → couple page, or back to the studio → ending after the third couple. The Menu button (top left, `main.tscn`) goes back to the title from anywhere and drops a pair that is out on a date.
- **Cats** (`scripts/game_state.gd`): 8 cats. Mochi, Biscuit, Pepper and Luna are owned at the start (`STARTING_CATS`); the other four are bought in the studio for 15 treats each (`CAT_PRICE`), in any order. At most 6 cats at once (`MAX_CATS`). If fewer than 2 are left, the next one for sale arrives free.
- **Traits and compatibility** (`scripts/cat_data.gd`, `scripts/compatibility.gd`): every cat has one trait on each of three axes — Lazy/Energetic, Shy/Chatty, Tidy/Messy. Compatibility is how many traits two cats share (0–3 dots on the match check); the rest are clashes. It is only a hint and never changes a date's result. Likes (2 per cat) are only used by the cafe minigame.
- **Mood, rating and treats** (`scripts/game_state.gd`): both cats start every date at 50% mood (`START_MOOD`, stored as 0.0–1.0). The rating is the average mood × 5, rounded: 0–5 points. 3 or more is **Great**, 0–2 is **Failed** (`GREAT_POINTS`); there is no "Okay". Each point pays 4 treats (`TREATS_PER_POINT`). Treats are the only currency.
- **The dates and their gates** (`GameState.outcome_after_date()`):
  1. **Cafe** — always happens. Great goes on. Failed still goes on if the pair's **average willingness is over 60%** (`RESCUE_WILLINGNESS_PERCENT`) — a fixed check, not a roll, so the match check can say it in advance.
  2. **Park** — goes on only if Great. A Failed park can be turned into Great with **Sweet talk**.
  3. **Seafood restaurant** — Great makes the pair a **couple**: both cats leave the game. Failed ends the pair.
  - When a pair ends without becoming a couple, both cats rest for **3 minutes** (`COOLDOWN_SECONDS`) and are greyed out in the studio.
- **Minigames** (one per date, each with its own constants at the top of its script):
  - **Cafe "Remind me-ow"** (`scripts/cafe.gd`): 4 rounds of 30 s; the cats take turns forgetting what the other likes; pick the right like out of 3 tiles. Right: +20% to the cat being remembered; wrong or timeout: −10% to that cat. The player's notes can be opened **once per date, for 3 s** (`PEEK_SECONDS`), after a "Use / Not now" message.
  - **Park "Toy mouse timing"** (`scripts/park.gd`): 5 tries of 10 s; click when the mouse is between the two lines; the zone moves every try and the mouse gets faster (400 px/s +75 per try). Hit: +10% to both; miss or timeout: −10% to both.
  - **Restaurant "Pawfect serve"** (`scripts/restaurant.gd`): 3 rounds; each cat orders 2 of 6 dishes, the player reads as long as they like, then has 30 s to pick each cat's dishes. Each right pick +5% to both, each wrong or missing pick −5% to both.
- **Perks** (`PERK_PRICES` in `scripts/game_state.gd`), bought in the studio's Perk shop and used up when used:
  - Gentle hint (5) — cafe: removes one wrong answer.
  - Dizzy mouse (5) — park: the mouse runs at half speed for one try.
  - Second glance (5) — restaurant: shows the orders again for 3 s.
  - Sweet talk (10) — offered on the result screen after a Failed park; turns it into Great. Once per pair.
  - One minigame perk per date (the button on the date screen).
- **Winning and losing:** three couples (`COUPLES_TO_WIN`) open the ending. There is no way to lose: cats always come back. Nothing is saved — a refresh starts over.

## Project structure

- `assets/` — art, audio, fonts and the UI theme:
  - `assets/backgrounds/` (cafe, park, restaurant), `assets/cats/` (bodies `<id>.png`, portraits `<id>_portrait.png`, and the cat data `<id>.tres`), `assets/tiles/` (`like_<like>.png`, `dish_<dish>.png`), `assets/minigames/` (park pictures), `assets/ui/` (icons, logo, heart, perks, bubbles, `lofi_theme.tres`), `assets/ui/fonts/`, `assets/audio/music/`, `assets/audio/sound_effects/`.
- `scenes/` — one scene per screen, plus reusable pieces. `main.tscn` (project root) is the start scene: it holds the screen host and the HUD (treats counter, Menu button).
- `scripts/` — one script per scene with the same name, plus the shared scripts below.

Screens (keys of `Router.SCREENS`):

| Key | Scene | What it is |
|---|---|---|
| `title` | `title.tscn` | logo, Play, How to play, sound on/off, music credit |
| `help` | `how_to_play.tscn` | four short pages of rules |
| `hub` | `studio.tscn` | the studio: scrollable cat list (cats for sale have a padlock), big cat, profile, pick a pair, buy cats, Perk shop |
| `match` | `match_check.tscn` | both profiles, 0–3 dots, agree/clash, average willingness |
| `date` | `date.tscn` | talk between the cats, then the place's minigame; mood bars and perk button |
| `result` | `result.tscn` | 0–5 rating, treats, the gate in words, Sweet talk offer |
| `couple` | `couple.tscn` | "… became a couple" |
| `ending` | `ending.tscn` | after the third couple; Play again resets the game |

The minigames `cafe.tscn`, `park.tscn` and `restaurant.tscn` are not screens: the date screen adds the right one as a child.

**Autoloads** (Project Settings → Globals → Autoload):

- `GameState` (`scripts/game_state.gd`) — everything the game remembers: treats, owned/for-sale cats, cooldowns, perks, couples, the pair on a date and its mood, and all the rules above.
- `Art` (`scripts/art.gd`) — `Art.tex(path, size)` loads a texture, or shows a magenta square if the file is missing, so missing art never stops the game.
- `Router` (`scripts/router.gd`) — `Router.go_to("hub", data)` swaps the screen inside `main.tscn`'s host and calls the new screen's `setup(data)` if it has one. Screens never call `change_scene_to_file()`. It sends `screen_changed(screen)`.
- `Music` (`scripts/music.gd`) — background music, see below.
- `Sfx` (`scripts/sfx.gd`) — the cats' meows, see below.

**Shared scripts and pieces:**

- `scripts/cat_data.gd` (`CatData`, a Resource): id, name, age, personality, traits, likes, willingness, pictures, and `faces` ("left"/"right": which way the body picture looks). `flip_to_look()` mirrors a cat so two cats on screen always look at each other. To add a cat: make a `<id>.tres` in `assets/cats/` with its pictures, set `faces`, and add it to `CAT_PATHS` in `game_state.gd`.
- `scripts/compatibility.gd` (`Compatibility`): agreement, shared and clashing traits.
- `scripts/date_questions.gd` (`DateQuestions`): the cafe's questions; wrong answers are always likes neither cat has.
- Reusable scenes: `cat_card` (profile panel), `cat_row` (studio list row), `trait_pill`, `tile_button` (answer/dish tile with room for an icon), `mood_bar`, `speech_bubble`.
- Drawn-in-code helpers: `lock_icon.gd` (padlock), `heart_pattern.gd` (the pink tiny-heart background of the studio and match check).

**Minigame interface** — every minigame has the same four parts, so the date screen never needs to know which one is running:

- `begin(pair)` starts it (call after `add_child`, so its nodes are ready).
- `signal scored(cat_index, mood_delta)` — `cat_index` 0 or 1 for one cat, −1 for both; `mood_delta` on the 0–1 scale (0.1 = 10%). The minigame never changes mood itself; the date screen calls `GameState.change_mood()`.
- `signal finished()` when it is over.
- `use_perk()` applies that place's perk; the date screen's perk button calls it.

Run on their own (F6), the minigames start with Mochi and Biscuit and print their signals; test keys there: H (Gentle hint, cafe), D (Dizzy mouse, park), G (Second glance, restaurant).

## Art, fonts and music

- **Art** goes through `Art.tex()`. File names are lowercase without spaces (the web export is case-sensitive); replacing a picture is just copying a file over the old one at the same path. Each cat's `faces` must match its body picture.
- **Theme and fonts:** `assets/ui/lofi_theme.tres` (cream panels, pink buttons). Headings and buttons use **Darumadrop One** (`daruma_drop_one.ttf`, also the project's default font); body text uses **Poppins Medium** (`poppins_medium.ttf`, the theme's `Body` text style). Darumadrop One has no ♥ symbol and Poppins neither, so use pictures (`assets/ui/heart.png`) rather than symbol characters the fonts may not have.
- **Music** (`scripts/music.gd`): "cherry blossom" by snoozy beats on the title, How to play, couple page and ending; "Glowing Tides" by Purrple Cat in the studio, match check, dates and results (`SCREEN_TRACKS`). The same track keeps playing across screens; switching fades over in 1 s. Volume: `VOLUME_DB` (−32). The title's sound button calls `Music.set_enabled()`. Music files are `.ogg` (loops cleanly, small). In the web build, music starts on the first click (browsers block sound before that).
- **Meows** (`scripts/sfx.gd`): every cat has its own meow (`CAT_MEOWS`, by cat id; two cats share each file in `assets/audio/sound_effects/`), played when it is picked for a pair in the studio and every time it says a line on a date (`Sfx.meow(cat)`). `meow_default.ogg` (`Sfx.default_meow()`) plays when the couple page opens, and stands in for a cat without a meow of its own. Volume: `VOLUME_DB` (−14). The title's sound button mutes the meows too (Sfx plays only while `Music.enabled`).
- **Credits:** both music tracks are CC BY 4.0 and the fonts are SIL OFL 1.1. They are credited at the bottom of the title screen and in `CREDITS.md`. **Whenever someone else's work is added (music, art, fonts, sounds), add it to `CREDITS.md`** and keep its licence next to the file.
- **Git LFS is not used** (decided by the team): the files are small. Keep pictures and music reasonably sized instead (e.g. music around 160 kbps Ogg).

## Working with Godot files

- `project.godot` is engine-managed; prefer changing settings through the Godot editor rather than hand-editing.
- `.godot/` is a generated cache (git-ignored). Never edit or rely on files in it.
- `*.import` files are generated by Godot alongside imported assets; don't hand-edit them.
- `*.uid` files are generated by Godot alongside scripts; don't hand-edit them. Both `*.import` and `*.uid` files are committed.
- Autoloads are registered in the editor: Project Settings → Globals → Autoload.
- Resource paths use the `res://` prefix (project root).
- When files change on disk while the editor is open, choose **Reload** in Godot's dialog (not Resave, which would overwrite the changes).

## Conventions

- Files are UTF-8 with LF line endings (`.editorconfig`, `.gitattributes`).
- Asset file names are lowercase without spaces (for example `mochi.png`); the web export is case-sensitive.
- Scripts are commented for beginners: explain what a block does and why, in plain language.
- `/android/` (export templates) and everything in `/build/` (export output) are git-ignored, except `build/.gdignore`.

## Git workflow

This is a team project. `main` and `develop` are both protected by GitHub rulesets: direct pushes, force pushes and deletion are refused, so all changes reach them through pull requests (PRs). Review and comments happen on the PR. **`develop` is the repository's default branch.**

- `main` — stable versions only. `develop` is merged into `main` once the game is ready, via a PR (base `main`, compare `develop`) that needs 1 approval from a teammate with write access. Its ruleset targets `refs/heads/main` by name (not "the default branch").
- `develop` — where finished features collect. Never change files directly on `develop`. Changes arrive only via PRs from feature branches (no approval required).
- `feature/<issue-number>-<short-name>` (for example `feature/16-park-minigame`), or `feature/<short-name>` for work without an issue — one branch per task, created from an up-to-date `develop` (`git pull` first).
- Every time work starts, first create a new feature branch from `develop`, before changing any files.
- Flow: feature branch → review the diff with the user → commit → push the branch → open a PR into `develop` (Claude uses `gh pr create --base develop`) → merge on GitHub → `git pull` on `develop` → delete the feature branch.
- Get the user's explicit approval before each commit, push, PR, merge and branch deletion.
- Claude may merge or close a PR (`gh pr merge` / `gh pr close`) only after the user's explicit approval for that specific PR.
- `gh-pages` holds only the exported web version (see "Publishing the web version"). It is written only when publishing, is never merged into `develop` or `main`, and is not a place to work.
- Remote: `origin` → https://github.com/aruorg/pawfect-match-game (GitHub). `main` and `develop` track their `origin` counterparts.

## Working on issues

Work is planned as GitHub issues. Each issue says what to build, which files it changes, how to test it ("Done when") and which issues it needs.

Before making a work plan:

- Read the whole issue and its comments (`gh issue view <n> --comments`). Comments and hand-off notes can change what to build.
- Only work on an issue assigned to the current user. If it is unassigned or someone else's, say so and ask first.
- Check the "Needs" line. If an issue it depends on is not merged into `develop` yet, say so before starting.

While working:

- Stay inside the files the issue lists. Do not change files that belong to another person's issue; if a change is needed there, ask in that issue instead.
- Before opening the PR, merge the latest `develop` into the branch and fix any conflicts.

The PR:

- The description includes `Closes #<n>`, so GitHub closes the issue when the PR is merged (this works because `develop` is the default branch).
- After a review, read the PR's review comments (`gh pr view <n> --comments`) before changing anything.
- Posting a comment on an issue or PR needs the user's approval, like a push.

## Running

- **F5** runs the whole game from `main.tscn` (title first). Use this to click from screen to screen.
- **F6** runs only the scene that is open. Good for the minigames, the match check, the date, the result and the couple page, which start with test values. Screens that move on to another screen need F5: under F6 there is no screen host, and the Router reports "no host yet".
- Nothing is saved between sessions: treats, cats, perks, couples and cooldowns reset when the game closes.
- Browser: the "Web" preset in `export_presets.cfg` is runnable — use the Remote Debug button (top right, after Stop) to export and open the game in a browser. Thread Support is off so it works on hosts without cross-origin isolation headers.
- Export output goes to `build/web/` (generated, git-ignored). `build/.gdignore` is committed and keeps Godot from importing exported files.
- No build scripts or test framework yet.

## Publishing the web version

The game is published in two places. Neither updates by itself when `develop` changes. Get the user's explicit approval before each publish, as for a push or a merge.

**Export first** (both places use the same build): export the "Web" preset as a release build to `build/web/index.html` — in the editor (Project → Export → Web → Export Project, with "Export With Debug" unticked), or from the command line with `<godot executable> --headless --path . --export-release "Web" build/web/index.html`.

**GitHub Pages** — https://aruorg.github.io/pawfect-match-game/, served from the `gh-pages` branch, which holds only the exported files plus an empty `.nojekyll` file (no source code):

1. Check out `gh-pages` in a temporary worktree outside the project folder (`git worktree add <temp folder> gh-pages`), so the working folder stays on its branch.
2. Replace the files there with the contents of `build/web/`, keeping `.nojekyll`.
3. Commit, push `gh-pages`, and remove the worktree (`git worktree remove <temp folder>`).
4. Open the link and check that the game loads. A new version takes about a minute to appear.

**itch.io** — the final game:

1. Zip the **contents** of `build/web/` so that `index.html` is at the top of the zip (not inside a folder).
2. On the itch.io project page, upload the zip and tick **"This file will be played in the browser"**.
3. Set **Kind of project** to HTML, the embed size to **960 × 540** (exactly 0.75 of 1280 × 720, so nothing is re-laid-out), and tick the **fullscreen button** (fullscreen gives 1920 × 1080). Godot is not auto-detected by itch, so the size has to be typed in.
4. Paste `CREDITS.md` into the page description. The music licence (CC BY) requires the credit.
5. The cover and banner pictures for the page are in `store/` (`cover.png`, `banner.png`).
6. Open the page and check that the game loads and the music starts after the first click.

## Leftovers to know about

- The **game design document** is out of date (see "Game rules").
- `assets/studio/studio_background.png` is no longer used: the studio is pink with a heart pattern now.
- `assets/dates/` is an empty folder.

# Idol Star

An offline singing-competition life sim for Android, built with **Godot 4.3** and GDScript. Lead an unknown singer from a golden-ticket audition through theatre week, the Top 20 showcase, live shows, Results Night sing-offs and the Top 5 Grand Finale. Then keep going: endless seasons, NPC rivals who remember you, a career kit (record deals, singles, albums, tours, endorsements, manager, lawyer) and the **Four Chairs** side mode.

No server, no account, no ads, no analytics. All progress saves in the phone's private storage. All art and audio are drawn or generated in code; songs are original or public-domain titles. There are no licensed recordings, show names or logos.

- **Repo:** https://github.com/steamytooolz-commits/idol-star
- **APK (latest):** https://github.com/steamytooolz-commits/idol-star/releases/latest/download/app-release.apk

## Install the APK

1. Download `app-release.apk` from the link above (release tag `latest-apk`).
2. On your phone, open the file and allow install from this source if Android asks.
3. The CI build is debug-signed when no release signing secrets are set, so it installs on a normal phone. It is not a Play Store upload build.
4. Portrait phone layout, 720x1280 design resolution, touch controls, 60 fps target, Android 5.1+ (arm64 and armv7).

## Controls

- **Everything:** tap or click. Buttons are built for thumbs.
- **Performance minigame:** tap the **left / middle / right lane** (desktop keys `A`, `S`, `D`) when a note reaches the gold hit line. Tap the **HOLD BREATH** button (or hold `Space`) when the cyan bar shows. During a **DANCE BREAK**, tap **LEFT / UP / DOWN / RIGHT** in the shown order (arrow keys on desktop).
- **Back / navigation:** header Back button, bottom bar (Home, Calendar, World, Career), and every modal has Cancel/Close.

## Rules

### Season structure
40 hopefuls start each season. The 14-event schedule runs on these days:

| Day | Event | Field after |
|---|---|---|
| 1 | Producers audition (2 of 3 YES for a golden ticket) | 40 |
| 2 | Judges audition (3 of 4 YES) | 36 |
| 3 | Solo night (judges cut) | 28 |
| 4 | Group night: pick a partner (great / lazy / saboteur) | 28 |
| 5 | Genre challenge | 24 |
| 7 | Top 20 showcase (cut to 10) | 20 then 10 |
| 8 | Live show 1 | 10 |
| 10 | Results Night 1 | 8 |
| 11 | Live show 2 | 8 |
| 13 | Results Night 2 | 6 |
| 14 | Live show 3 | 6 |
| 16 | Results Night 3 | 5 |
| 17 | Grand Finale, part 1: theme song | 5 |
| 18 | Grand Finale, part 2: coronation song | Champion |

The field targets shown by `SeasonFlow.field_target_after` are 40 start, 36 after judges, 28, 24, 20, 10 live finalists, 8, 6, 5, champion.

### Daily loop
Each day gives **3 action points** and **3 daily goals**. When the main event is finished the day ends. Actions cost energy; low energy blocks them. Goals: train voice, train body, learn a genre, rest, rehearse, mentor, post, media. Finish 2+ goals to grow your streak; all 3 pays R400 and 60 fans. Every 7 days living costs R250 are charged and endorsements pay weekly. Vocal drilling raises **strain**; high strain or bad luck can cost your **voice for 2 days** (vocal drills are blocked and performance scores drop 38%).

### Auditions and judge cuts
- Producer panel: 3 producers, need 2 YES. Judges panel: 4 judges, need 3 YES.
- Solo, group, genre and showcase nights are scored by the judges' panel (1-10 each). The top `target` stay; the rest are cut. Your rank and every judge's critique are shown.
- Singing a song an active rival planned **steals** it: they lose their rehearsal edge, remember it (`stole_my_song`, -9 affinity), the media notices, and the first rival becomes your rival.

### Live shows and public vote
`Voting.compute_shares` builds region-weighted shares from fanbase, performance, home-region bonus, style match, likeability, scandal heat, reputation and momentum. A small nightly regional swing is applied. On live nights the judges also score every artist.

On Results Night:
- The **bottom group** is the lowest `eliminations` artists, plus one more if the judges' save is still unused.
- If you are in the bottom, you must **sing for your life** in the performance minigame.
- The judges have **one save for the whole season** and use it on one artist in the bottom group (biased by their scores, public share and their opinion of you).
- The lowest remaining artists are eliminated. The field shrinks to 8, 6 and then 5 finalists.
- Elimination uses `EliminationRules.resolve`; bottom-group and save logic are pure, tested functions.

### Grand Finale
- Finale night 1 (theme song) is 40% of the combined final performance; finale night 2 (coronation song "Coronation") is 60%.
- The winner is chosen by **65% normalised public vote + 35% normalised judges' combined score**.
- Champion prizes: R500 000, an Idol Star Edition SUV, a trophy, 25 000 fans and **three record deal offers**. Runner-up and other finalists become `runner_up` / `finalist` status and keep their career.
- After the finale the season is archived: winner to the Hall of Winners (champions can return as a legend mentor next season), records, rivalries and history are updated.

### Balance
Skills and preparation win; carelessness gets cut early. Performance score = live minigame skill x stat factor x key fit x energy x burnout x voice health x genre proficiency x glitch/arrangement/theme/rehearsal/mentor/group bonuses. The tests check that perfect play beats careless play, stronger stats beat weak stats at the same play, and low energy, burnout, lost voice, bad key fit, stolen momentum and backing-track glitches all lower the score. NPCs are cut using the same biased judge panel, so a prepared player outlasts them.

### Rivals, memory and the world
Contestants, judges, mentors, the host, and producers have archetypes, tastes, favourites, feuds, biases and a memory list. Shading rivals or judges, praising them, song stealing, beating them, group partnership and mentor sessions are remembered and change affinity and later critiques/scores. `WorldSim.tick` runs every day: active contestants post, judges and the host comment, alumni release music, get signed, date, feud, flop or throw back, and gossip spreads. Headlines and the feed are saved with the game.

### Career
- **Record deals:** champion offers (advance, royalty, albums/years, buyout, 360 clause, required tours). Read the fine print. A lawyer on retainer can negotiate each offer once (+4% royalty, +10% advance, -25% buyout, -3% 360 clause). Walking away pays the buyout.
- **Releases:** singles, albums and tours cost an action point, energy and money and can make a profit or a loss. Exact integer money is used throughout. Royalties use `MoneyMath` and pay after your manager's cut.
- **Endorsements:** brands pay a signing bonus plus weekly instalments; risky brands can hurt image if scandal finds you.
- **Manager and lawyer:** manager adds booking skill to tours and takes a commission; can be hired/fired. Lawyer enables negotiation.
- **Scout offers:** an independent artist who reaches 10 000 fans may attract a scout deal offer (once per season).
- **Ledger and career log:** every income and expense is recorded.

### Four Chairs (side mode)
You are a coach, not a singer. 28 artists, 4 teams, team cap 6, 1 block per blind stage. Stages: **blind auditions** (turn, pass, or turn + block a rival coach; rivals with full teams or blocked cannot recruit) -> **battles** (you pick your winners; rival battles auto-resolve; you get one steal from other coaches' losing artists) -> **knockouts** (no steals) -> **live playoffs** (top `clamp(n-3,1,4)` go through automatically, each coach saves one; you choose your save) -> **instant save** (public vote among up to 3 artists saves one) -> **finale** (public vote decides the champion). Endless seasons. Saved separately at `user://four_chairs.sav`.

## Settings
- Master sound, music and SFX toggles, music volume and SFX volume.
- Text size: Normal, Large, Extra Large.
- Language for core menus: English, isiZulu, Sesotho, Afrikaans. Story and commentary remain English.
- Saves: three manual slots plus a rolling autosave, with load/delete and per-slot info. Autosave runs after every action, event and day.
- Saves and settings are plain text in the app's `user://` folder on the phone.

## Architecture

```
project.godot            Godot 4.3, portrait 720x1280, GL Compatibility, autoloads Loc and Audio
scenes/main.tscn         entry scene, runs scripts/main.gd
scripts/main.gd          screen router, event prep modals, results, toasts, abandon-safe flow
scripts/loc.gd           core-menu localisation + settings persistence (autoload)
scripts/audio.gd         procedural WAV sound effects + looping stage groove (autoload)
scripts/ui/
  ui.gd                  palette, labels, buttons, panels, chips, bars, scaffold, bottom nav
  stage_bg.gd            code-drawn dark stage background
  title/create/saves/settings_screen.gd
  home_screen.gd         artist card, today's/next event, daily goals, actions
  calendar_screen.gd     the 14-event season calendar
  world_screen.gd        feed, headlines, roster, judges/staff, legacy
  career_screen.gd       deals, releases, tours, endorsements, manager, lawyer, ledger
  performance_screen.gd  live minigame (lanes, breath, dance, glitch, emotion) and result hand-off
  result_screen.gd       audition, judge cut, live night, results and finale result cards
  four_chairs_screen.gd  full side-mode UI
scripts/core/
  world_data.gd people_data.gd story_data.gd song_library.gd   data tables and 41 songs
  util.gd                deterministic RNG and formatting helpers
  npc_factory.gd         unique names, contestants, judges, host, mentors, staff
  npc_memory.gd          memory records, rivalry creation, affinity labels
  calendar.gd            schedule builder (14 events, 18 days) and helpers
  voting.gd              public vote maths
  elimination.gd         bottom group, judges' save, finale winner
  money_math.gd          royalty, release, tour, endorsement, contract maths
  performance_logic.gd   key fit, scoring, judge evaluation/critique, timeline builder
  game_state.gd          complete serialisable state + helpers
  season_flow.gd         cast creation, judge cuts, auditions, live nights, results, finale, next season, end_day
  world_sim.gd           daily NPC world simulation
  career.gd              contracts, releases, tours, endorsements, manager, lawyer, scout offers
  actions.gd             daily training, social, media actions
  save_manager.gd        three slots + autosave with var_to_str
  four_chairs_game.gd    full Four Chairs state machine + separate save file
tests/
  run_tests.gd           headless runner
  test_rules.gd          voting, elimination, calendar, NPC memory, money, performance, Four Chairs rules
  test_flow.gd           full-season integration, finale, endless seasons, audition fail path, Four Chairs flow
  test_career.gd         actions, media memory, deals/buyout/releases/tours/endorsements, save round trips
  ui_smoke.gd            headless UI walkthrough (screens, modals, scripted performance, Four Chairs flow)
```

### Test commands

```bash
# Download Godot 4.3 stable Linux binary first, then from the repo root:
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/ui_smoke.gd
```

`run_tests.gd` exits non-zero if any check fails. `ui_smoke.gd` is a separate walkthrough and is not included in the exported APK (`tests/*` is excluded).

## Android build and CI

Workflow: `.github/workflows/android.yml` runs on every push to `main` and on manual dispatch.

1. Installs Godot 4.3-stable and its export templates on `ubuntu-latest`, plus Java 17.
2. Uses the runner's Android SDK (installs platform tools/platform 34 if missing) and writes a Godot editor settings file pointing at it.
3. Generates a debug keystore. If the repository secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_USER` and `ANDROID_KEYSTORE_PASSWORD` exist, it decodes the release keystore and exports `--export-release`; otherwise it exports a **debug-signed** APK. Either way the asset is named `app-release.apk`.
4. Runs the test suite, exports to `build/app-release.apk` (prebuilt Android template, arm64-v8a + armeabi-v7a, no internet permission), uploads the artifact `app-release-apk`.
5. Creates or updates the GitHub release tag **`latest-apk`** and uploads `app-release.apk` with `--clobber`, marked latest.

To use your own signing key, add those three repository secrets (base64 of the `.keystore`/`.jks`, key alias, store/key password). Without them, the debug-signed APK installs normally on a phone.

The asset URL is stable: https://github.com/steamytooolz-commits/idol-star/releases/latest/download/app-release.apk

## Assets and licensing

- Code and original text/music data: MIT License (see `LICENSE`).
- Traditional songs included are public domain; original songs and all lyrics hooks were written for this project.
- No third-party art, fonts, audio files, trademarks, show names or logos are bundled. UI and backgrounds are drawn in code; sound effects and the music loop are synthesised at runtime.
- "Idol Star" and the side mode "Four Chairs" are the working names used in this project.

## Known limitations

- The release APK from CI is debug-signed unless signing secrets are configured. It is not a Play Store bundle.
- Story text, song titles and commentary are English only; translations cover core menus and navigation.
- The performance timeline and minigame are designed for touch; keyboard support exists for desktop testing.
- Save editing/cloud sync is not supported; saves stay on the device.

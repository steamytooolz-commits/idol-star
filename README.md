# Idol Star

An offline-first Godot 4.8 mobile life-sim and singing competition for Android.
Audition, survive the rounds, train your voice, manage fans and rivals, and chase the crown. The base game is free; five optional content packs live in the in-game store.

- Engine: Godot 4.8-stable (GDScript, portrait mobile layout, touch controls; the performance pitch lane asks for landscape)
- Platform: Android (APK from CI), desktop keyboard for testing
- Offline: yes. No account, no internet needed. Cloud sync for the community feed is optional and off by default.

## Download

- Latest APK: https://github.com/steamytooolz-commits/idol-star/releases/latest/download/app-release.apk
- CI builds every push to `main` and replaces that file on the `latest-apk` release.
- The APK is debug-signed unless repository signing secrets are set (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). Treat it as a test build, not a Play Store upload.

## What is in the game

### Core season
- Create a singer: name, city and region, voice type, genre. Forty hopefuls start each season.
- Producer and judge auditions, solo, group, genre and showcase nights, Top 20 showcase, live shows with regional public vote, Results Night with sing-off and the judges' one save, then a two-part Grand Finale.
- Stage performance minigame (rebuilt in 1.1): a scrolling pitch lane where you slide or tap to follow the melody line (pitch accuracy and sustain), rhythm beat taps, a breath hold/release meter, a crowd energy meter, stage presence cues (swipe up for a camera cue, hold for a big note, double tap for a dance hit), sweet-spot specials for high notes and ad-libs, and a combo multiplier up to x4. It runs on every audition, live show, sing-off and finale, and inside Four Chairs (live playoffs, instant save and finale). Difficulty scales with the song and the round. Stage Plan (arrangement, harmony, props, risk, rehearsal split) changes the chart as well as the score.
- Results show a clean breakdown: pitch, timing, breath, crowd, stage, plus combo, max multiplier and sweet spots.
- Touch and phone feel: every button has a 48 dp minimum target, a press pop, light haptics and a 240 ms debounce against accidental double taps. Swipe in from the left edge (or Esc / Android back) goes back. Safe-area/notch insets are applied, the performance screen uses a landscape prompt with a portrait fallback, and slow loads and slow saves show a real loading state. Settings has left-handed layout, note speed, landscape pitch lane and haptics.
- Daily life: 3 action points, three daily goals, energy, vocal strain, burnout, streak, living costs every week.
- Career after the show: singles, albums, tours, endorsements, managers, lawyers, contract fine print (advance, royalty, 360 clause).
- Four Chairs side mode: you are the coach. Blind auditions, battles with one steal, knockouts, live playoffs, instant save and finale.

### Research
- [docs/RESEARCH.md](docs/RESEARCH.md): how American Idol, South African Idol, The Voice USA, mobile life-sims and TV talent-show games structure their seasons, judging, votes and monetisation. Sources are linked. Decisions in this game trace back to that file.

### Tutorial and help
- Guided tutorial in a top overlay. It points at the real buttons (marker label + meta tags on the button) and waits for the real action. Reading steps advance with Next.
- Skip at any time, replay from Help, or stop from Help.
- Help screen lists the rules for every round plus scoring in one line.

### Deeper gameplay
- Stage Plan sheet before every performance: arrangement (Band, Stripped, Full Stage, Acoustic, Choir), harmony, crowd work, camera cues, props, setlist risk and rehearsal split for live shows. Every choice adds or subtracts a bounded score bonus with an explanation. Mentor advice adds +0.8 when fresh.
- Daily life events:
  - Morning dilemma: one choice per day with real effects.
  - Media Day: three press questions, once per week, costs 1 AP and 10 energy.
  - Fan club: rename it, pick a perk (voting, streams, merch, etc.), run one campaign per week, vote multiplier on live shows.
- Season variety: four extra contestant archetypes, four extra judges, four extra mentors, seven contestant story arcs with daily beats, and a per-season twist (Callback, Focus Group or Judges' Song Choice).

### Interactive NPCs (People screen)
- Every NPC has relationship score, mood, schedule and a memory log.
- Nine actions: talk, hang out, train together, ask advice, apologise, gift, argue, negotiate, romance.
- Judges and producers carry their opinion into scores within bounds (+/- up to 4.5).
- Four side NPCs arrive each season: vocal coach, show stylist, showbiz journalist, fan club president.

### In-game phone
- Simulated, offline, no real calls or messages.
- Incoming calls with Accept / Decline, call dialogue with real choices, outbound calls, voicemail, call history.
- SMS threads with quick replies, email inbox with reply choices, delays so replies arrive a day or two later.
- Unread badges on the home button and tabs.
- Phone state is part of the save.

### On-device database
- `GameDB` stores slots, entitlements, community data and settings in one versioned JSON database with migrations (`schema_version`).
- Old text saves import into the database autosave slot on first load.
- Entitlements are stored in the database, not in the save, so adding or removing packs never breaks a save.

### Offline community and optional cloud sync
- Feed and global leaderboard work offline against local bots.
- Optional cloud sync: off by default. You enter your own backend URL and anon key in Store -> Community. The game uses Supabase REST (`/rest/v1/idolstar_scores`, `/rest/v1/idolstar_posts`).
- Schema file: [docs/supabase_schema.sql](docs/supabase_schema.sql). Run it in your own Supabase project.
- Only display name, city, best score, season, post text and likes are sent.
- Sync was implemented against the Supabase REST shape but has not been tested against a live backend in this repo.

### Smarter NPCs with on-device learning
- `scripts/core/npc_agent.gd`: every important NPC has a daily goal planner (needs: career, friendship, rivalry, romance, media), a memory store with importance weights and relevance retrieval (`NPCMemory.recall`), a mood and relationship model, and a contextual bandit over social actions (call, text, visit, defy, praise, leak, apologise, ignore) that learns from outcomes against the player and other NPCs.
- Weights save in the on-device database (`agents` table, schema v4) and carry across sessions and seasons by archetype. NPCs visibly change: one that keeps getting rejected stops calling; one that receives gifts warms up. Daily actions show up as texts, calls, visits, headlines and relationship changes.
- Settings -> NPC Learning (debug) shows each NPC's focus, last action and reward, best learned action, epsilon, Q-values and the memory it recalls.
- Optional on-device AI plug-in (`scripts/core/npc_llm.gd`): off by default. It only rephrases NPC lines through a local HTTP endpoint (llama.cpp, Ollama on localhost, or a phone AI runtime wrapper). Requests time out in 1.5 s and fall back to the written line, so the game runs with plain code when no model is present.

### Engine upgrade (1.1)
- Upgraded from Godot 4.3 to Godot 4.8-stable (10 December 2026), the latest stable release at the time. All 600+ headless tests pass on 4.8 and the Android CI exports with the 4.8 export templates.
- Android preset, project settings, CI workflow (`GODOT_VERSION: "4.8-stable"`, templates `4.8.stable`, Android SDK platform 36 / build-tools 36.0.0), app version 1.1.0 and this README are updated to match.
- CI prepackages the APK with the prebuilt template, the same path that worked on 4.3. The Android build still uses JDK 17 and the editor settings file `editor_settings-4.tres`.

### Store and DLC
Five paid packs in the store. Prices are shown for display; billing runs in local test mode and no real money is charged.

| Pack | What it adds |
| --- | --- |
| World Tour Pack | 12 cities (South Africa and international). Book a route of 1-8 cities, one stop per day, tickets, costs, profit, fans. |
| Producer & Songwriter Pack | Write your own songs (genre, mood, structure, hook), produce over 4 steps, release, chart, streams and weekly royalties. |
| Duets & Groups Pack | Start a season as a duo with a partner. Pair-performance bonus from their voice and your relationship. |
| Judges & Feuds Pack | Judges' rivalry table, weekly points, leader and headlines, plus a bonus when the leading judge likes you. |
| Rewards Pack | Six outfits with a small style bonus, six reward songs, and a fourth save slot. |

- Play Billing hook: `scripts/core/billing.gd`. Without a Play account or products it reports TEST MODE.
- Local test codes are listed on the store screen (for example `IDOL-WORLDTOUR-TEST`, `IDOL-PRODUCER-TEST`, `IDOL-DUETS-TEST`, `IDOL-JUDGES-TEST`, `IDOL-REWARDS-TEST`, `IDOL-ALLACCESS-TEST`). Test unlocks are marked as test unlocks in the database.
- Receipt files can be loaded from device storage for testing; the store screen has a Load Receipt Files button.
- All DLC features fail softly when the pack is not owned, and base saves load with or without any pack.

## Project layout

```
scripts/main.gd            screen router, modals, toasts, event flow
scripts/core/              simulation: game state, season flow, NPCs, phone,
                           relationships, community, arcs, DLC, billing, GameDB
scripts/ui/                screens: title, create, home, phone, people, store,
                           studio, help, performance, result, world, career...
scripts/data/              world, songs, phone content banks
tests/                     headless test suites and UI smoke test
docs/                      RESEARCH.md, supabase_schema.sql
```

## Run and test (desktop)

```
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/ui_smoke.gd
```

- `run_tests.gd` runs six suites: rules, flow, career, `test_expansion_a.gd` (tutorial, phone, relationships, database), `test_expansion_b.gd` (DLC, stage plan, day events, community, arcs, DLC gameplay, full expanded season) and `test_upgrade.gd` (minigame scoring and timing, NPC learning convergence, memory retrieval, database migration, LLM plug-in fallback, engine upgrade sanity, full season with agents, Four Chairs boost).
- `ui_smoke.gd` loads the main scene headless, walks every screen, opens event modals, drives the pitch-lane gestures (lane drag, beat tap, swipe-up camera, double-tap dance), runs one scripted performance, drives Four Chairs to the finale, opens the new screens and the NPC debug view, and checks the touch target minimum.

## Build the APK

The GitHub Actions workflow `.github/workflows/android.yml` runs on every push to `main`:

1. Runs `tests/run_tests.gd`.
2. Exports the Android APK (debug-signed unless signing secrets exist).
3. Uploads the APK and updates the `latest-apk` release asset `app-release.apk`.

## Known limits

- The UI was checked with the headless smoke test and a scripted UI driver only. It was not viewed on a real phone or an emulator screen.
- English only.
- The tutorial's create-screen steps are reading steps; the create screen has no highlighted target buttons.
- Save slot 4 is allowed through the autosave path when the Rewards Pack is owned; the manual save-slot check in `SaveManager.save_slot` still validates against the base slot count.
- Billing is test mode only. Real Google Play products and purchase verification are not wired.
- Cloud sync was not tested against a live Supabase project.
- Godot 4.8 was run locally for the headless test suites and the UI smoke test. The 4.8 Android APK export is verified by the GitHub Actions run on this branch.
- The landscape prompt, notch/safe-area insets and haptics could not be checked on real hardware here; they use the standard Godot Android APIs and fall back cleanly on desktop.
- The optional local language-model plug-in was tested with the model off and with a dead endpoint. It was not tested against a real on-device model.
- NPC learning is simulated on the on-device game state; there is no analytics or remote training.

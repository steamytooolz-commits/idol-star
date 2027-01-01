# Idol Star

An offline-first Godot 4.3 mobile life-sim and singing competition for Android.
Audition, survive the rounds, train your voice, manage fans and rivals, and chase the crown. The base game is free; five optional content packs live in the in-game store.

- Engine: Godot 4.3 (GDScript, portrait mobile layout, touch controls)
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
- Performance minigame: pitch lanes, breath holds, dance sequences, emotion match. Plus stage plan before you sing.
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

- `run_tests.gd` runs five suites: rules, flow, career, `test_expansion_a.gd` (tutorial, phone, relationships, database), `test_expansion_b.gd` (DLC, stage plan, day events, community, arcs, DLC gameplay, full expanded season).
- `ui_smoke.gd` loads the main scene headless, walks every screen, opens event modals, runs one scripted performance, drives Four Chairs to the finale and opens the new screens.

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

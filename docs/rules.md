# Game rules

These are the rules for progression, scoring, replays and ads, as decided in the design
discussion on 12 December 2026. This file is the authority for those topics. Where it
differs from `GAME_PLAN.md` (number of worlds, scoring across levels, retries, open
questions in its section 9), this file wins. The rules for a single test (four bridges,
one pick, convoy, stars for vehicles survived) are unchanged from `GAME_PLAN.md`.

Every number in this file is a starting value. Keep all of them in one settings file
so they can be tuned from play data without code changes.

## 1. Structure

- The game has **8 worlds**. Each world has **30 levels**.
- A level is one test: four bridges for the same scenario, the player picks one, the
  convoy crosses, and the pick earns **0 to 3 stars** (one per vehicle carried).
- The world's level order sets each level's scenario and tier. Each level's four bridges
  are a fresh random draw from **that scenario's pool at that tier**, made so that the
  four results are all different: **one bridge worth 0 stars, one worth 1, one worth 2,
  and one worth 3**. Positions are shuffled.
- All worlds are **free**. There is no paid unlock and no purchase in the first release.

## 2. Runs

A world is played as a **run**.

- A run plays the world's levels in order, from level 1.
- The player gets **one pick per level**. A second attempt is a replay (section 5).
- The run's score is the **total stars** earned in it, up to 90.
- A run ends when the player completes level 30, fails a checkpoint (section 3), or
  starts a new run in the same world. It can always be resumed until then: leaving it, closing the app
  or playing another world never ends it.
- Starting a new run is always free and unlimited. There are no lives, energy or timers.
- A new run uses all-new draws.
- **Variety, in every world** (decided 15 December 2026). No bridge comes up too often in a
  level: the draw limits each design's share, and every place's pool has at least 8 whole
  bridges that fail the first test. Spreading the bridges must not make a level harder.
  When a place lacks something (a star value under some load, failing bridges), more designs
  are made for it; the gap is not left.
- **Difficulty, in every world.** Good judgment finishes a run; picking at random should
  not be enough. World 2 should still not be hard to finish.
- **Each world keeps its own open run** (changed 15 December 2026; before, one run was
  open across all worlds). Starting or continuing a run in one world leaves the others
  as they were. Restarting in a world whose run is open ends that run, after the player
  confirms. Its stars are that run's score.
- **Continue** (home and world select) goes on with the run played last. The other open
  runs show their level on their world's tile and continue from their world's screen.
- There is **no quitting** a run (changed 13 December 2026; a Quit button was tried).
- There is no "new bridges" button inside a run. "Watch again" for the test just played
  stays.
- After the pick, tapping the cards does nothing (one bridge could be run again by
  tapping it; removed 14 December 2026). "Watch again" replays all four.

**Saving.** The run is saved at every step, so closing the app never gives a retry:

- A level's four bridges are saved as soon as the level is shown. Returning before the
  pick shows the same four bridges.
- The pick is saved, and final, the moment the player taps Start. Returning after that
  goes straight to that pick's result.
- Returning after the result was shown goes back to the result screen, with any replay
  offer still open.
- A saved run keeps the settings it started with (checkpoint targets, replay limits),
  even if an update changes them.
- A saved level keeps its bridges and their results, even if an update re-tests the
  pools.

## 3. Checkpoints

A run has two checkpoints. If the run's star total is below the target when the
checkpoint is reached, the run ends there.

- **Checkpoint 1:** after level 10.
- **Checkpoint 2:** after level 20.
- The check happens after the level's final result, including any replay of that level.
- Stars earned before a failed checkpoint still count as that run's score.
- The checkpoint is also the score screen for the set of 10 levels just played.
- During a run the screen shows the **stars needed at the next checkpoint** and the
  **replays left** (free and ad).

Targets rise with each world:

| World | Stars needed by level 10 | Stars needed by level 20 |
|---|---|---|
| 1 | 16 | 34 |
| 2 | 17 | 36 |
| 3 | 18 | 38 |
| 4 | 20 | 42 |
| 5 | 21 | 44 |
| 6 | 22 | 46 |
| 7 | 24 | 50 |
| 8 | 25 | 52 |

The level 20 target is the cumulative total since level 1, not the stars earned in
levels 11 to 20.

## 4. World select and unlocking

- The world select screen shows all 8 worlds. At the start only world 1 is available;
  the others are blacked out and show the stars needed to unlock them.
- Each unlocked world shows the player's **best run** in that world (its star total).
- The top of the screen shows the **total**: the sum of the best run in every world.
- The best run includes the world's **open run**: its stars count toward the world's best, and
  so toward the total, as soon as they pass the previous best.
- A world unlocks when the total reaches its requirement, even in the middle of a run.
  Once unlocked it stays unlocked.
- A run that ends at a checkpoint can still be the best run if its score is the highest.
- Players can replay earlier worlds to raise their best run and so their total.

| World | Total stars to unlock | Added requirement over the previous world |
|---|---|---|
| 1 | 0 | |
| 2 | 50 | 50 |
| 3 | 108 | 58 |
| 4 | 172 | 64 |
| 5 | 242 | 70 |
| 6 | 316 | 74 |
| 7 | 394 | 78 |
| 8 | 476 | 82 |

## 5. Replays

A replay gives the player a second attempt at the level just played.

- A replay is offered after the level's result is shown and before moving on.
- No replay is offered after a **3-star** result: it could not improve.
- A replay deals **four new bridges** for the same level. The player picks again.
- The replay's bridges never include the four designs just shown, nor a design with the
  same shape as one of them (the same-shape test the draw already uses). The results
  screen reveals how all four did, so a repeat would give the answer away.
- The level keeps the **better** of the two results. A replay can never lower the score.
- Each level can be replayed **at most once**.

There are two kinds of replay:

**Free replays**

- A run **starts with 1 free replay** (added 15 December 2026).
- The player earns **1 more each time they pass a checkpoint** (after level 10 and after
  level 20), so up to 3 per run.
- Free replays are in addition to the 3 ad replays of a set.
- An unused free replay **carries over** to the rest of the run. It is lost when the
  run ends.
- **Free replays are spent before ads.** While the player holds a free replay, the
  replay button uses it; the ad replay is offered only when none is held. The player can
  still decline the replay and move on.

**Ad replays**

- The player watches a rewarded ad to get the replay.
- At most **3 ad replays per set of 10 levels** (levels 1 to 10, 11 to 20, 21 to 30).
- Unused ad replays do not carry over to the next set.
- The replay is granted, and counts toward the 3, as soon as the ad network **confirms
  the reward**, even if the player closes the ad afterwards.
- If the ad is closed before the reward is confirmed, or cannot be loaded, no replay is
  granted and nothing is used up. If no ad can be loaded, the button shows that no ad is
  available.
- The ad replay button must make clear, before the player taps it, that an ad will play.

## 6. Ads and privacy

- Rewarded ads ship in the **first release**.
- The only ads are **rewarded ads for replays**, as described above. A full run can
  include at most 9 of them.
- There are **no forced ads**: none between levels, none to start a run, none on launch.
- **Consent.** Where the law requires it (the EU, the EEA, the UK and other regions),
  the player is asked for consent before the first ad is requested, using a consent
  tool approved by the ad network. On iOS, Apple's tracking prompt is shown before any
  personalised ads. These prompts are not ads, so they may appear on first launch. The
  player can change their choice later from the settings.
- **Privacy policy.** The game has a privacy policy, linked from the settings and the
  store listings. It must cover:
  - the ad network: what data it collects, why, and the consent choices;
  - the play data collected to tune the numbers in this file, if any;
  - what is saved on the device and in any backup (section 7);
  - how to change consent or ask for data to be deleted.
- **Target age: 13 and over (decided 2026-12-15).** Google Play's target audience is
  set to 13+, so the Families policy does not apply: ordinary rewarded ads, personalised
  only with consent where the law asks for it (EU/UK). The store listing, icon and
  screenshots present it as a puzzle game, not one made for children, so it does not
  read as appealing to them (which would bring the Families rules and COPPA back).

## 7. Results and saves

- **Stars come from the simulation on the phone.** Every pool design's result was also
  tested in advance. If the two ever differ, the player gets the **higher** of the two.
- Progress (best runs, unlocked worlds, the open run of each world) is saved on the device.
- **Backup uses the phone's own backup.** On Android, the export allows user data backup,
  so Auto Backup copies the save to the player's Google account and restores it on a new
  phone. On iOS, the save sits where iCloud device backups include it. There is no
  account sign-in and no sync between Android and iPhone. Android backs up about once a
  day, so a restored save can be up to a day old.

## 7a. Run summary

A summary ends a run after level 30 and after a failed checkpoint. (A run ended by
restarting goes straight to the new run.) It shows:

- the run's stars, for each set of 10 levels and in total;
- **"New best!"** when the run beat the world's best run, otherwise the best to compare;
- how far the run is from 90;
- the run's **longest streak of 3-star picks** (a replay's result counts for its level);
- for a failed checkpoint, the target that was missed.

From the summary the player can restart (a new run) or go to the world select screen.
The button that starts a new run in the same world is called **Restart**. While a run
is open it asks for confirmation first; once the run is over it does not.

## 8. Not decided yet

Do not build these without asking. They were discussed but not settled.

- **A one-time purchase that gives replays without ads.** The buyer would use the 3 ad
  replays per set without watching anything, at the same limits, so the game's balance
  does not change. Whether to offer it, when, and at what price are open. Build the
  replay code so that "ad watched" and "purchase owned" are both ways to grant an ad
  replay, so this can be added later without restructuring.
- **Google Play Games / Game Center saved games**, for sync across phones, on top of
  the phone's own backup.
- **The end of the game:** what happens after world 8, and any extra replay value
  (ideas discussed: a best 3-star streak record per world, a bridge book of every design
  seen, a mixed final world).

## 8a. Decided against

Do not build these.

- **Banner ads**, including on the checkpoint score screen.
- **Second chance** at a failed checkpoint. A missed target always ends the run.
- **Hints** of any kind.
- **Practice mode.**
- **Daily test.**
- **Free retries of a level** beyond the free replays of section 5, including by closing the app (see saving, section 2).

## 9. Expected outcomes, for tuning

These come from a simulation of the rules before 15 December 2026, when a run started
without a free replay: with it, reaching level 30 is a little more likely than shown. They are a reference for checking the
implementation and for tuning, not targets to enforce.

The simulated players choose the 3-star bridge 25% of the time (guesser), 50% (decent),
65% (strong) and 78% (expert). These profiles are assumptions. The simulation does not
model later worlds having harder bridges, or players improving with practice.

It also gives every level the same difficulty. In fact levels in a world get harder:
most of levels 21 to 30 are tier 3, where the bridges are closest in strength. So
checkpoint 2 and the end of a run are harder than modelled, and the figures below are
probably optimistic. Check them in playtests.

Chance of a run reaching level 30:

| World | Guesser, all ad replays | Decent, no ads | Decent, all ad replays | Strong, no ads | Expert, no ads |
|---|---|---|---|---|---|
| 1 | 71% | 96% | 100% | 100% | 100% |
| 2 | 58% | 92% | 99% | 99% | 100% |
| 3 | 44% | 86% | 99% | 99% | 100% |
| 4 | 19% | 65% | 94% | 95% | 100% |
| 5 | 10% | 50% | 90% | 90% | 99% |
| 6 | 5% | 35% | 81% | 82% | 98% |
| 7 | 1% | 11% | 54% | 53% | 90% |
| 8 | 0% | 4% | 37% | 35% | 79% |

Other reference points:

- A pure guesser with no replays averages 1.5 stars a level, 45 for a full run.
- A decent player's finished run averages about 68 stars without ads and about 76 with
  all ad replays.
- A guesser using no ads stalls before world 4. A guesser using every ad replay reaches
  world 6 and stalls before world 7.
- The unlock totals mainly stop guessing. The checkpoints set the difficulty for players
  with real judgment.

If testing shows almost nobody finishing worlds 7 and 8, lower those two checkpoint rows
by one or two stars first.

## 10. Checks the build should include

Automated tests for the rules, separate from the physics tests:

- A run ends at level 10 or level 20 when the total is below the target, and continues
  when it equals the target.
- A level cannot be replayed twice.
- A replay keeps the better result.
- No replay is offered after a 3-star result.
- A replay never deals one of the four designs just shown, or one with the same shape.
- The fourth ad replay in a set is refused; the count resets at levels 11 and 21.
- A run starts with one free replay; another is granted on passing each checkpoint. They
  carry over, and are lost when the run ends.
- While a free replay is held, a replay uses it and no ad replay is offered.
- An ad replay is granted on a confirmed reward even if the ad is then closed; an ad
  closed before the reward, or one that fails to load, uses nothing.
- A run started in another world leaves the open one as it was, and both are saved.
  Restarting in the same world ends the open run and records its score.
- Best run and total update correctly, including for the open run and for runs cut at a
  checkpoint.
- A world unlocks exactly when the total reaches its requirement, also mid-run.
- A saved run resumes at the correct level with the correct total and replay counts.
- Closing the app before the pick brings back the same four bridges; closing it after
  the pick brings back that pick's result; closing it on the result screen keeps the
  replay offer.
- A saved run keeps its starting settings after the settings change.
- The run summary shows the right totals per set, "New best!" only when the run beat
  the best, and the longest 3-star streak counting replays.
- Every level draw contains exactly one bridge of each star value.
- Every pool design gives the same result in the game as in the advance test, on each
  target device; where they differ, the higher one is awarded.

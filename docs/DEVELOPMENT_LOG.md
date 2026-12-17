# VOIDFIT — Development Log

## Environment (2026-12-16)
- Flutter 3.50.3 (stable) · Dart 3.14.3 · JDK 17 (Temurin) · Android SDK 36, build-tools 36.0.0
- Toolchain installed user-locally: `~/development/{flutter,jdk-17}`, `~/Android/Sdk`; paths in `~/.bashrc`.
- Flutter 3.47+ deprecates `package:flutter/material.dart`; the app imports `package:material_ui/material_ui.dart`.

## Architecture decisions
- **Feature-first** (`lib/features/<feature>/{data,domain,presentation}`), shared code in `lib/core`, app wiring in `lib/app`.
- **Drift** (SQLite) is the single source of truth. Repositories expose reactive `Stream`s; Riverpod `StreamProvider`s
  feed the UI, so every screen updates live after a write. Widgets never touch the database directly.
- **Domain logic is pure Dart** (streak, weekly weight change, personal records, challenge progress, schedule) and
  unit-tested independently of Flutter and the database.
- **Clock injection** (`clockProvider`) makes date-dependent logic deterministic in tests.
- **Units**: kg / cm / ml / seconds stored; conversion only at the UI edge.
- **Sets** store `repetitions`, `durationSeconds`, `addedWeightKg`, `assistanceWeightKg` separately — no arbitrary
  bodyweight-volume formula is baked into data. Body weight at session time is snapshotted on the session.
- **Personal records**: per (exercise, kind) where kind ∈ {bodyweight reps, added load, hold duration}. A session's best
  must *strictly* beat all earlier sessions. First session = baseline (not a PR). Assisted sets never count.
- **Weekly weight change**: average of last 7 days vs. the 7 days before; shown only when both windows have data.
  Shown in a neutral colour — whether gain or loss is "good" depends on the user's goal.
- **Targets** (`goals` table): one active row per type, replaced transactionally; old rows kept inactive as history.
- **Fonts** bundled locally (Space Grotesk, Inter; SIL OFL) — no runtime font downloads, works offline.
- Enums persisted by name (`textEnum`): renaming a value requires a migration; adding values is safe.

## Database (schema v1)
Tables: user_profiles (single row), exercises, exercise_secondary_muscles, workout_plans, workout_days,
workout_day_exercises, workout_sessions, exercise_logs, exercise_sets, body_metrics, challenges, progress_photos,
nutrition_logs, water_logs, goals, achievements. Foreign keys enforced (`PRAGMA foreign_keys = ON`), cascades on
owned children, `RESTRICT` on exercises referenced by history, check constraints on numeric ranges, indexes on
date and FK columns. Photos are stored as relative file paths, never blobs.

First-launch seed: baseline profile (177 cm, 64 kg, intermediate, hypertrophy/strength, back priority, calisthenics,
pull-ups 5–9, push-ups 41–60, 7-week program), default targets (protein 120 g, water 3000 ml, 4 workouts/week —
all editable/clearable), and 16 built-in calisthenics exercises. **No activity history is seeded.**

## Phase 1 — Foundation & UI ✅
- Theme system (palette, typography, tabular numerals, component themes), reusable widgets
  (`VfCard`, `SectionHeader`, `EmptyState`, `StatValue`, `DeltaPill`, progress bar/ring, `AsyncValueView`).
- GoRouter `StatefulShellRoute` with 5 tabs, each preserving its own stack.
- Dashboard (all live from DB): weekly completion ring vs target, day streak, Start Workout, body weight + weekly
  change + log-weight sheet, upcoming scheduled session, latest workout summary, recent PRs, protein & water
  progress with quick water add (+ undo), transformation challenge start/progress.
- Train: searchable exercise library with muscle filters and detail sheets.
- Progress: weight card and weigh-in history.
- Nutrition: today's calories/macros/water vs targets, quick water add.
- Profile: profile summary, full profile editor with validation, editable/clearable daily targets.
- Tests: 45 (domain, repository, database constraints, widget/navigation flows).

## Phase 2 — Workout plan builder (2026-12-16)
- Train tab is now a hub: Start Workout, workout plans list, links to exercise library, history and records.
- Plan editor (`/train/plan/:id`): active toggle, description, length, Mon–Sun week strip, days with reorder.
- Day editor (`/train/plan/:id/day/:dayId`): weekday picker, exercises with target sets, rep/hold range and rest
  (bottom sheet opens right after adding an exercise), reorder and remove.
- Home: Start Workout opens the start sheet (today's plan day first); Up next card has a Start button when the
  session is today, and an empty-state link to plan the week.
- Test: end-to-end widget test builds a plan, schedules today, and starts it from Home.

## Phase 3 (partial) — Progress tab: weight chart & photos
- Weight trend chart (custom painter, no chart dependency): each weigh-in as a dot, 7-day average as a line,
  1M / 3M / 1Y / All ranges. The average uses weigh-ins just before the window so the first points aren't skewed.
- Progress photos: add from camera or gallery (`image_picker`) with a pose (`PhotoView`), copied into
  app-private `progress_photos/`; the DB stores only the file name. Tagged with the active challenge week.
  3-column grid, full-screen swipe/zoom viewer, delete (record + file).
- Not yet run on a physical device; camera flow untested on hardware.

## Phase 3 (rest) — Measurements
- Tape measurements (10 sites) logged from the Progress tab; each entry may cover any subset of sites. The list shows
  the latest value per site and the change since that site's previous reading. Stored in `body_metrics` alongside weigh-ins.

## Phase 4 — Analytics
- Train → Analytics: sessions / sets / reps / added load (Σ added kg × reps) for the last 8 ISO weeks, with change vs.
  last week. Pure-Dart `weeklyBuckets`, unit-tested. No bodyweight-volume formula is assumed.

## Phase 5 — Nutrition history
- Nutrition tab: 7-day calorie bars with average and target (`NutritionRepository.watchHistory`, zero-filled days).

## Phase 6 (partial) — Release
- Release signing reads optional `android/key.properties`; falls back to debug signing when absent. Keystore and
  properties are git-ignored. A real keystore still has to be created by the owner.

## Phase 7 — Planner, library, journal, goal weight, midnight fix
- **Weekly planner** (Train → Plan your week): per-weekday focus (chest, back, legs, push, pull, full body…) with
  suggestions from `recommendExercises` (direct muscle/category match first, then secondary; closest to the user's
  experience level, harder-than-level penalised double). Saves into the active plan (created as "My week" if none);
  re-saving keeps tuned sets/reps/rest. Start Workout already prefers today's planned day.
- **Schema v3**: library grew from 16 to 66 built-ins. Upgrade inserts only names not already present
  (case-insensitive, incl. custom/archived), so user data is never duplicated or overwritten.
- **Schema v4**: `challenge_check_ins` (one per challenge + week, optional 1–5 feeling, notes). Progress tab shows
  the current week's check-in plus past ones. Note: `m.createTable` does not create `@TableIndex` indexes — the
  migration creates `idx_checkins_challenge` explicitly (caught by the migration test).
- **Goal weight**: Progress card with progress from the profile starting weight to the target, either direction.
- **Midnight rollover fixed**: `currentDayProvider` ticks at local midnight and on app resume; `clockProvider`
  depends on it, so every "today" provider rebuilds. Wall clock is injectable for tests.
- Drift-generated schema helpers in `test/drift/**/generated` are excluded from analysis.

## Phase 8 — Reminders
- Profile → Reminders: workout days (on each weekday the active plan has exercises, with the day's name in the text),
  water (every N h within a window, max 12/day), weekly weigh-in, weekly challenge check-in (only while a challenge is
  active). All off by default; permission is requested only when the user turns one on, and a refusal leaves it off.
- Pure `buildReminders` / `nextOccurrence` (tested) → `ReminderScheduler` interface → `flutter_local_notifications`
  with `zonedSchedule` (weekly/daily repeat, **inexact** alarms: no exact-alarm permission, may fire minutes late).
  `reminderSyncProvider` reschedules when settings, plan weekdays or challenge change. Settings: SharedPreferences.
- Android: `compileSdk` 37 (plugin requirement; installed `platforms;android-37.0`), core-library desugaring,
  boot/schedule receivers + RECEIVE_BOOT_COMPLETED. Not supported on web (screen explains this).
- A workout reminder still fires on a day you already trained (repeating alarms can't know); skipping those is a
  possible later refinement. Not yet verified on a physical device.

## Known issues / limitations
- Not yet run on a physical device (none connected during Phase 1); debug APK builds successfully.
- Release build still uses the debug signing config (Phase 6).

## Remaining phases
Left: release keystore (owner), on-device pass of the camera flow, App Store assets/privacy policy if publishing to iOS.

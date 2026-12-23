# FinTrack: project review against the course lectures

Reviewed: 2026-12-16, branch `develop` (merged up to PR #20) plus the M2 fixes below.
Method: every lecture (1-8) was read, then the whole repo was checked with
`flutter analyze`, the full test run (626 tests), code searches, and a screen
probe (18 screens at 800x360 landscape and at 320x568 with 160% text).

## Verdict in one paragraph

The project is complete and healthy: analyze is clean, all 626 tests pass, every
Supabase table has Row Level Security, and the layering rule (screens never call
Supabase) holds in every module. The risks are not missing features. They are
(1) places where we chose a different tool than the lectures and the team must be
able to explain why, (2) a few contradictions between documents and code, and
(3) two design limits that an examiner can reach with a "what if" question.
Files in this folder cover each one.

| File | For whom | What it holds |
| --- | --- | --- |
| `01-lecture-mapping.md` | everyone | each lecture topic, what we used, why, and what happens if it is swapped |
| `02-defense-qa.md` | everyone | practice questions with short answers, grouped by topic |
| `m1-yasmine.md` | M1 | findings and a task brief |
| `m3-hamdi.md` | M3 | findings and a task brief |
| `m4-rawan.md` | M4 | findings and a task brief |
| `m5-bodz.md` | M5 | findings and a task brief |
| `m2-hatem.md` | M2 | what was changed in M2's code and what is still open |
| `03-decisions.md` | everyone | one row per open decision, with its owner, options and a recommendation; each owner fills in the choice and the reason |

## Contradictions and inconsistencies found

| # | What contradicts what | Owner | Severity |
| --- | --- | --- | --- |
| 1 | **Two env files.** `.env` is the real, git-ignored file (bundled as an asset). `.env.example` is the committed template. This is intended, but: the template says `USE_MOCKS=false` while the README and CI treat mock mode as the safe first run (CI rewrites it to `true`); `.gitignore` lists only `.env`, so a file named `.env.local` would be committable (Lecture 5 slide 56 ignores `.env` and `.env.*`); and the file ships inside the APK, so it may only ever hold the public anon key, never a service-role or secret key (Lecture 5 slide 55 warns about exactly this). | M1 | medium |
| 2 | **Flutter version.** the project notes file and CI pin 3.38.7, README says "stable", `pubspec.yaml` says `sdk: ^3.5.0`. `develop` once needed Flutter 3.44 or newer to resolve (`shared_preferences ^2.5.6`); this was fixed during the PR #10 merge. | M1 | medium |
| 3 | **Debug screens in release.** The "Developer" tiles are guarded by `kDebugMode`, but the routes `/profile/offline-test` and `/profile/categorise-test` are registered in every build, and both screens use hard-coded English text. | M1 | low |
| 4 | **Hard-coded text.** The README rule says no hard-coded text. Exceptions: the two debug screens, the "Developer" tiles in `profile_screen.dart`, and `'EGP'` in `onboarding_screen.dart:668`. | M1 / M4 | low |
| 5 | **Plan vs code.** The plan lists `csv` in the export stack and `mocktail` in testing. `csv` is not in `pubspec.yaml` (the CSV is built by hand in `report_csv_builder.dart`) and `mocktail` is a dev dependency used by zero tests. README and the pubspec comment still name `csv`. | M5 / M1 | low |
| 6 | **Plan vs code: "atomic".** The plan says transfers update two balances atomically and the Definition of Done says "works offline". Locally each row is saved in its own database transaction, so a transaction plus its wallet balance (or a transfer plus two wallets) were separate writes. **Fixed for M2's code** with `SyncedTable.saveMany` (M1's atomic API); the same applies to any other module that updates several rows. Groups are online-only by design. | M1 + M2 | medium |
| 7 | **Theme font.** `AppTheme.fontFamily = 'Poppins'`, but the font files are not in the project (the `fonts:` block in `pubspec.yaml` is commented out), so Flutter silently falls back. Poppins has no Arabic glyphs either. | M3 | low |
| 8 | **Generated files committed.** `lib/l10n/app_localizations*.dart` are generated (`generate: true`) but tracked, so every `pub get` on Windows rewrites them with different line endings and they show up as modified. | M4 / M1 | low |
| 9 | **Lecture stack vs project stack.** Lectures 7-8 teach Firebase and sqflite; the project uses Supabase and Drift. This is allowed if explained: see `01-lecture-mapping.md`. | all | defense |
| 10 | **Plan vs code: details screen.** The plan lists a "Transaction details" screen. It is merged into the edit screen. | M2 | low |
| 11 | **Riverpod version.** Lecture 6 (slide 23) teaches Riverpod 3.0 (`Notifier`, `StateNotifier` legacy). The project is on 2.6.1 and uses `StateProvider` in three places (theme, language, selected report month). Fine on 2.6.1, but know the answer. | M1 / M4 / M5 | defense |
| 12 | **Push vs local notifications.** The plan says alerts "arrive as push notifications". The app uses `flutter_local_notifications` (scheduled on the phone), not Firebase or server push. Correct the plan text or explain it: local reminders work offline and need no server. | M3 | low |
| 13 | **Course material in the repo folder.** `Lecture/` (23 MB) sits in the project folder, untracked and not ignored. It is now excluded locally for M2 only (`.git/info/exclude`); every other member should not `git add .` it. | everyone | low |

## Design limits an examiner can reach (not bugs, but know them)

1. **The local database is a generic JSON row store.** `LocalRows(entity, id, payload JSON)` holds all eight tables, so one sync engine serves every module. The cost: no per-table columns, no SQL `WHERE` or indexes, and filters run in Dart after loading the table. Lecture 8 teaches typed tables, `where` and `whereArgs`, and `onUpgrade` migrations; here `schemaVersion` is 1 and there is no migration path yet. Good for hundreds to a few thousand rows; say so.
2. **Wallet balance is stored, not derived, and conflicts are last-write-wins.** Two phones that both add an expense offline will each write a balance; the later `updated_at` wins and one expense is not reflected in the balance. Fixes: derive the balance from an opening balance plus all transactions and transfers (no conflict possible), or repair the balance after each sync. Not built; state it as a known limit and the chosen fix.
3. **Local multi-row writes are not atomic.** See #6 above. A crash between "save transaction" and "save wallet" would leave them out of step until repaired. `m1-yasmine.md` has the exact API to add.

## What was changed in this review

Only M2's own files (details in `m2-hatem.md`). Nothing was edited for M1, M3, M4 or M5; each has a brief instead.

## Suggested order

1. Everyone reads `01-lecture-mapping.md` and their own brief (30 minutes).
2. M1 fixes the medium items (#1, #2, #6, limit 3), M3 / M4 / M5 the low ones.
3. Run the practice questions in `02-defense-qa.md` as a team, with the member who owns the topic answering first.

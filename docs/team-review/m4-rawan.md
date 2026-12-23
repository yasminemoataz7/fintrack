# Review brief for M4 (Rawan): groups, split expenses, profile, settings, localisation, documents

Scope reviewed: `features/groups`, `features/profile`, `core/settings`,
`lib/l10n`, `supabase/migrations/008_groups.sql`, README sections 7a and 7b.

## What is good (keep it)

- Splits are computed in piastres (`split_calculator.dart`), so equal, exact and percentage splits always add up; `debt_simplifier.dart` gives at most n - 1 payments.
- `008_groups.sql` saves an expense and its splits together and checks that shares add up to the amount, with `search_path` set on the functions.
- Theme and language are saved with `shared_preferences`, default to the phone setting, and are loaded in `main()` before the first frame so there is no flash.
- Groups follow the "screens never call Supabase" rule: Supabase appears only in `groups/data` and `groups/logic`.

## Findings

1. **Offline claim (medium, wording).** The Definition of Done says "works offline", but groups are online-only by design. The README says so in 7a; the final report and user manual must say it too, and the app should show a clear message when a group action fails offline (check `group_dialogs.dart` and the add-expense screen).
2. **Profile and settings tests are thin (low).** `test/features/profile` has 7 test cases for profile edit, settings, categories manager and persistence. Add cases for: saved theme and language restored on start, the categories manager actions (including delete with confirmation), and edit-profile validation (Egyptian phone format).
3. **Generated l10n files (low).** `lib/l10n/app_localizations*.dart` are tracked, so every `pub get` on Windows shows them modified. Agree with M1 on `.gitattributes` (`eol=lf`) or untracking.
4. **ARB hygiene (low).** Both ARB files should have exactly the same keys; check with a short script or a test that loads both files and compares key sets, so a missing Arabic key fails CI instead of showing English in Arabic mode.
5. **Documents are M4's duty and need the lecture comparison.** The final report must include the table in `01-lecture-mapping.md` (what the lectures teach, what we used, why) and the limits listed in `00-overview.md`. The test plan should list the 626 automated tests by area and the manual cases not covered (real device, iOS, Arabic receipts).
6. **Lecture alignment (defense).** Settings toggle is Lecture 7's dark-mode switch, done with a Riverpod `StateProvider` and persistence instead of `setState` in `MyApp`. Localisation is beyond the lectures: be ready to explain ARB files, `AppLocalizations`, right-to-left layout, and why Arabic strings are Egyptian Arabic.

## Task brief (paste as is)

> You own groups and split expenses, profile and settings, localisation, and the final documents of FinTrack. Do not rename repository contracts.
>
> 1. **Offline behaviour for groups.** Find every group action (create group, add member, add shared expense, settle up) and make sure a failure without internet shows a friendly localised message instead of a raw error. Add a widget test for at least the add-expense case using the mock repository set to throw a connection error.
> 2. **ARB key check.** Add `test/l10n_keys_test.dart` that reads `lib/l10n/app_en.arb` and `app_ar.arb`, ignores keys starting with `@`, and fails with the list of missing keys if the sets differ.
> 3. **More tests.** In `test/features/profile`, cover: saved theme and language restored, the categories manager actions (including delete with confirmation), edit-profile phone validation.
> 4. **Documents.** In the final report add a chapter "Course alignment" with the table from `docs/team-review/01-lecture-mapping.md` and a chapter "Known limits" from `00-overview.md` (JSON local table, balance conflicts, non-atomic local writes, groups online-only, Arabic receipts). In the test plan list automated tests by area and the manual cases still needed.
> 5. **Generated l10n files.** Agree with M1 on `.gitattributes` or untracking, and apply it.
>
> Done means: analyze and tests pass, the changes are in a PR into `develop`, and you can answer the groups, localisation and settings questions in `02-defense-qa.md`.

## Decisions you must make (fill in and send back)

Each decision has an owner (you) and a deadline. Write the choice and the reason; the reason is what you will say in the defense.

**D1. Groups without internet.**
- A. Keep groups online-only and show a clear message when offline; state this in the report and manual.
- B. Add a read-only local copy of groups and balances (larger change, needs M1).
- Recommendation: A. Decision: A  Reason: a group is shared, so every member must see the same balances; an old copy on the phone could show wrong debts. The app says clearly that groups need internet.  Decided: 2026-12-23

**D2. Generated l10n files (with M1).** Untrack them or keep them with `.gitattributes` `eol=lf`. Recommendation: keep tracked with `eol=lf`. Decision: keep tracked with `eol=lf` (M1 added the rule in `.gitattributes`)  Reason: one line in `.gitattributes` stops the false changes on Windows, and the project still opens without generating files first.  Decided: 2026-12-23

**D3. Landscape for groups, profile and settings.** Build a landscape layout or record that portrait-only use is intended. Recommendation: record it, unless time remains. Decision: record  Reason: portrait use is intended; the screens were checked for overflow at 800x360 and at 320 px with 160% text.  Decided: 2026-12-23

**D4. Where the "Course alignment" chapter lives.** Put the lecture comparison table in the final report only, or also in the user manual. Decision: report only  Reason: the comparison is for examiners; the manual is for students who use the app.  Decided: 2026-12-23

## UI/UX walk-through (2026-12-23): please do the same test

The emulator test so far covered Home, Wallets and Budgets, not your screens. Run the app on an emulator or phone and go through groups (create, add a member, add an expense, settle up), Profile, Settings and the categories manager. Write down anything that is slow, unclear, crowded or inconsistent with the rest of the app, in the same form: problem, where, proposed fix, your decision.

**M4-U1. Walk-through findings and decisions.** Decision: ____  Reason: ____  Decide by: ____

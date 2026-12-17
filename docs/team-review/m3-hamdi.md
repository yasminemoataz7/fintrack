# Review brief for M3 (Hamdi): budgets, goals, notifications, design

Scope reviewed: `features/budgets`, `features/goals`, `features/notifications`,
`core/theme`, and how M3 code touches M2's data.

## What is good (keep it)

- The deepest tests in the project: about 230 test cases across budgets (100), goals (77) and notifications (55).
- Budget screens already use `LayoutBuilder` (Lecture 7 slides 13-14), and sheets lift above the keyboard with `MediaQuery.viewInsetsOf`.
- `budget_calculator.dart` and `notification_planner.dart` are plain Dart without Flutter or a clock inside, so they are easy to test and to explain.
- Hard-coded text: none found in the budget, goal and notification screens.

## Findings

1. **Theme font does not exist (low).** `app_theme.dart:27` sets `fontFamily = 'Poppins'`, but the font files are not in the repo and the `fonts:` block in `pubspec.yaml` is commented out, so Flutter silently falls back. Poppins also has no Arabic glyphs. Either add the files and uncomment the block, or remove `fontFamily` and say the app uses the platform font.
2. **"Push" notifications (low, wording).** The plan says alerts arrive as push notifications. The app uses `flutter_local_notifications` and `timezone`: scheduled on the phone, no server, works offline. That is a reasonable choice; the plan text and the report must say "local notifications" and give the reason (offline, no server, no Firebase Messaging, which would also need the Firebase setup of Lecture 7).
3. **Dependency pin (resolved, confirm).** `shared_preferences ^2.5.6` needed Dart 3.11 and could not resolve on the pinned Flutter 3.38.7. It was loosened to `^2.5.3` in the PR #10 merge. Confirm nothing in the notification settings needs a newer API.
4. **Orientation (defense).** Lecture 7 asks for Column in portrait and Row in landscape. Budgets use `LayoutBuilder` already; extend the same idea to the budget overview or say it was not needed.
5. **Design system claim.** The README Definition of Done says "matches Figma". If the Figma file is the source of truth, link it in the README; if not, remove the claim.
6. **Explain the formulas.** Safe-to-spend = (remaining allowance - upcoming recurring bills) / days to next allowance. The recurring part comes from M2's `recurring_rules`; know which rules count as "upcoming" and what happens when a rule is paused or overdue.
7. **Lecture alignment (defense).** Nothing in the lectures covers notifications; justify `flutter_local_notifications` as the standard plugin and say what changes with push (a server and a token). State management follows Lecture 6 (Riverpod).

## Task brief (paste as is)

> You own budgets, savings goals, notifications and the visual design of FinTrack. Do not change repository contracts or M2's `TransactionRepository`.
>
> 1. **Font.** Decide: add `Poppins-*.ttf` files under `assets/fonts/` and uncomment the `fonts:` block in `pubspec.yaml`, or delete `fontFamily` from `AppTheme` and the commented block. Check that Arabic text still renders (Noto Naskh is already in `assets/fonts/`; consider using it as the Arabic fallback).
> 2. **Wording.** In the plan, report and any README text, replace "push notifications" with "local notifications" and add one sentence on why (offline, no server).
> 3. **Responsive check.** On the budgets overview and goals list, verify there is no overflow at 320 px wide with 160% text and at 800x360 landscape. If you want to match Lecture 7, add a two-column layout when `MediaQuery.orientationOf(context)` is landscape. Add a widget test for each case you handle.
> 4. **Explainer.** Add `docs/m3-planning.md` (one page, in the style of `docs/member5-reports.md`) with the safe-to-spend formula, the 80% / 100% alert rules, the required-per-month goal formula and the notification schedule, each with one worked example using numbers from the tests.
> 5. **Figma.** Add the link to the README or remove the "matches Figma" line from the Definition of Done.
>
> Done means: analyze and tests pass, the changes are in a PR into `develop`, and you can answer the budget and notification questions in `02-defense-qa.md` without opening the code.

## Decisions you must make (fill in and send back)

Each decision has an owner (you) and a deadline. Write the choice and the reason; the reason is what you will say in the defense.

**D1. Theme font.**
- A. Add the Poppins files to `assets/fonts/` and uncomment the `fonts:` block (check Arabic still renders).
- B. Remove `fontFamily` and use the platform font, with Noto Naskh for Arabic.
- Recommendation: B (no new files, Arabic already handled). Decision: ____  Reason: ____  Decide by: ____

**D2. Notifications: local or push.**
- A. Keep local notifications and change the plan and report wording.
- B. Add server push (needs a server, tokens and Firebase Messaging; large change).
- Recommendation: A. Decision: ____  Reason: ____  Decide by: ____

**D3. Figma claim.** Link the Figma file in the README as the source of truth, or delete "matches Figma" from the Definition of Done. Decision: ____  Reason: ____  Decide by: ____

**D4. Landscape for budgets and goals.** Build a two-column layout in landscape (Lecture 7 slide 15) or record that portrait-only use is intended (no overflow was found at 800x360). Recommendation: record it, unless time remains. Decision: ____  Reason: ____  Decide by: ____

**D5. Which recurring rules count as "upcoming" in safe-to-spend.** Decide and write down how paused rules and overdue rules are treated, so the formula and M2's rules agree. Decision: ____  Reason: ____  Decide by: ____

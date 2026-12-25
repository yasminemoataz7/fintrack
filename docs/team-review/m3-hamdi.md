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
- Recommendation: B (no new files, Arabic already handled). Decision: remove (B)  Reason: Poppins was never in the repo. The app uses the platform font, with Noto Naskh for Arabic. Already done in the code.  Decided: 2026-12-24

**D2. Notifications: local or push.**
- A. Keep local notifications and change the plan and report wording.
- B. Add server push (needs a server, tokens and Firebase Messaging; large change).
- Recommendation: A. Decision: local (A)  Reason: Works offline and needs no server, tokens or Firebase Messaging. Push would only be needed for messages sent by a server.  Decided: 2026-12-24

**D3. Figma claim.** Link the Figma file in the README as the source of truth, or delete "matches Figma" from the Definition of Done. Decision: delete  Reason: There is no Figma link to share, so the claim is removed from the README.  Decided: 2026-12-24

**D4. Landscape for budgets and goals.** Build a two-column layout in landscape (Lecture 7 slide 15) or record that portrait-only use is intended (no overflow was found at 800x360). Recommendation: record it, unless time remains. Decision: record  Reason: Portrait use is intended. Nothing overflows at 800x360, in English or Arabic (tested).  Decided: 2026-12-24

**D5. Which recurring rules count as "upcoming" in safe-to-spend.** Decide and write down how paused rules and overdue rules are treated, so the formula and M2's rules agree. Decision: paused: not counted; overdue: counted once per missed date  Reason: A paused bill will not be paid; a missed one still has to be. The code already did this; explained in `docs/m3-planning.md`.  Decided: 2026-12-24

## UI/UX findings from the emulator test (2026-12-23): decide what to do

Found while running the real app on the Android emulator. Each item needs your decision: do it, change it, or decline with a reason.

**M3-U1. Numbers use a different font from the text.** On Home, Wallets and Budgets, amounts such as "EGP 450.00" and the year in "December 2026" look serif next to the sans-serif words around them.
- Likely cause (not yet confirmed): commit `8d4b3db` (Dec 17) set `fontFamilyFallback = ['NotoNaskhArabic']` on the whole theme. With no main font set, the Arabic font is first in line for any glyph it has, including digits and bold letters.
- To confirm: remove `fontFamilyFallback` from `app_theme.dart` (lines 57 and 66) and re-run; the digits should turn sans-serif.
- Options: (A) apply the Arabic fallback only when the app language is Arabic; (B) set an explicit Latin font first, then the Arabic one; (C) leave it and call it a design choice.
- Recommendation: A. Check Arabic mode afterwards.
- Decision: Arabic font only in Arabic (A)  Reason: Cause confirmed: the Arabic font has digits but no Latin letters, so digits came from it. Test: `app_theme_test.dart`.  Decided: 2026-12-24

**M3-U2. Button styles are not consistent.** Budgets shows a black "Set a budget" button while the rest of the app uses mint buttons and a mint floating button. Pick one primary button style and use it everywhere, or document why this one differs.
- Decision: one style: black, white in dark mode  Reason: Black was already the theme default. The floating buttons now use it too, on every screen.  Decided: 2026-12-24

**M3-U3. Safe-to-spend is not explained, and may clash with the allowance idea.** The card says "Safe to spend today EGP 327.78 · 9 days until your allowance". That is (3000 allowance - 50 spent) / 9 days, but the user's wallet shows 450, so two different amounts of money look unrelated. Decide with M1 (M1-U2) and M2 (M2-U6): if the allowance becomes real income in a wallet, confirm that safe-to-spend does not count it twice. Add one line of explanation or an info button on the card.
- Decision: explain on the card  Reason: One line says what the number is and that it is not the wallet balance. No double counting: income in the default "Allowance" category is never added.  Decided: 2026-12-24

**Also noticed.** The test `turning budget alerts on shows an alert for each budget at 80%+ (once)` failed once in a full run and passed when run alone. It looks timing-dependent; check for a real-clock dependency. Fixed: the test waited a fixed 50 ms and depended on the order of the two switches. It now counts event-loop turns.

## Brief for M2-U7: skip adjustments in budgets and safe-to-spend

**Context.** M2 added an "Adjust balance" button to the wallet sheet. It records the difference between the stored balance and the real one as a normal transaction, so the wallet balance and the history agree. Today that correction is saved under the category "Other income" or "Other", so it counts as income or spending in budgets and reports. It is neither. The proposal (decision M2-U7) is a flag on the transaction, `is_adjustment`, that every spending/income calculation skips. The wallet balance still includes it.

**Nothing below is built yet.** It only goes ahead if M1, M3 and M5 all accept it. If you decline, say so in the decision log; M2 keeps the category fallback and documents it as a known limit.

**Your part** (after M1's migration and M2's model change land)
1. In `lib/features/budgets/logic/budget_calculator.dart`, ignore transactions where `isAdjustment` is true when computing: spent per category, total spent, extra income, and the safe-to-spend figure.
2. Add tests: an adjustment of +200 does not raise "extra income"; an adjustment of -200 does not reduce safe-to-spend and does not count against the "Other" budget.
3. Check the alert planner (`notification_planner.dart`) the same way, so a correction never triggers an 80% or 100% budget alert.

**Done when:** adding a correction of any size changes no budget figure, spent amount or alert.

- Decision: accept, and accept M2-U8 (opening-balance row with the same flag)  Reason: a correction or an opening balance is neither income nor spending. Built after M1's migration and M2's model field land.  Decided: 2026-12-24

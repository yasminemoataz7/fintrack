# Review brief for M4 (Rawan): groups, split expenses, profile, settings, localisation, documents

Scope reviewed: `features/groups`, `features/profile`, `core/settings`,
`lib/l10n`, `supabase/migrations/008_groups.sql`, README sections 7 and 8.

## What is good (keep it)

- Splits are computed in piastres (`split_calculator.dart`), so equal, exact and percentage splits always add up; `debt_simplifier.dart` gives at most n - 1 payments.
- `008_groups.sql` saves an expense and its splits together and checks that shares add up to the amount, with `search_path` set on the functions.
- Theme and language are saved with `shared_preferences`, default to the phone setting, and are loaded in `main()` before the first frame so there is no flash.
- Groups follow the "screens never call Supabase" rule: Supabase appears only in `groups/data` and `groups/logic`.

## Findings

1. **Offline claim (medium, wording).** The Definition of Done says "works offline", but groups are online-only by design. The README says so in section 7; the final report and user manual must say it too, and the app should show a clear message when a group action fails offline (check `group_dialogs.dart` and the add-expense screen).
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

**M4-U1. Walk-through: done on 2026-12-23** on the Android emulator (1080x2400) with fake data (`USE_MOCKS=true`), in English and light mode, then Arabic and dark mode. Not covered: the real Supabase, slow or lost internet, and a real phone. M4-U2 to M4-U10 are decided and built below; they were checked with automated tests, not again on the emulator.

Works well: creating a group, the "no user has this email" message, live split totals, settling up, theme and language switching, right-to-left layout, and forms staying visible above the keyboard.

**M4-U2. Bug: Edit profile does not close after saving (high).** Changing the allowance day from 1 to 25 and tapping Save shows "Profile saved", but the form stays open and shows 1 again. The new value is saved; the user thinks it is not, and a second Save would write the old value back.
- Cause: `ref.invalidate(myProfileProvider)` refreshes the router while the screen is closing, and the router puts the screen back. File: `edit_profile_screen.dart`, `_save()`.
- Fix (tried in a copy, works): reload the profile one frame after `context.pop()`, or use `context.go(Routes.profile)`. Closing first and reloading in the same frame is not enough. The earlier test used a small test router and missed this.
- Decision: fixed (reload one frame after closing)  Reason: it looked as if the change was lost, and a second Save wrote the old value back. Test with the real router in `edit_profile_test.dart`.  Decided: 2026-12-23

**M4-U3. Signing out without internet can lose changes (high, with M1).** The dialog says "Your data is saved to the cloud first", but `profile_screen.dart` ignores the result of `syncNow()`, and sign-out then clears the phone's data together with the upload queue. Found by reading the code, not tested.
- Fix: if changes are still waiting after the sync, stop and warn ("3 changes are not uploaded yet"), with "Stay signed in" and "Sign out anyway".
- Recommendation: fix now. Decision: fixed: warn first  Reason: Signing out wiped changes that were not uploaded. Now the app warns, with "Stay signed in" and "Sign out anyway". Tests in `sign_out_test.dart`. No change to the sync code; tell M1.  Decided: 2026-12-23

**M4-U4. Group payments do not reach the wallet (medium, with M2).** Paying a shared expense or tapping "Mark paid" changes only the group. The wallet, Home and Reports do not change, and nothing says so.
- Options: (A) one line of text saying that wallets are not changed; (B) an optional "Also add to my wallet" choice; (C) leave it.
- Recommendation: A now, B if time remains. Decision: A: explain  Reason: A short note in Add expense and in the payment sheet is honest and small. Option B needs M2's wallet code, so it is left out.  Decided: 2026-12-23

**M4-U5. Default categories stay in English in Arabic mode (medium, with M2).** The categories manager shows "Food & Drinks", "Groceries" and so on under Arabic headings.
- Fix: translate the default names when showing them, using keys in the ARB files; the user's own categories stay as typed.
- Recommendation: fix. Decision: translate (categories manager done)  Reason: Names are translated when shown; the database is unchanged. M2, M3 and M5 can use `categoryLabel()` on their own screens, which still show English names.  Decided: 2026-12-23

**M4-U6. "You" is put into sentences wrongly (medium).** English: "Omar Khaled pays You", "Nour Hassan paid You". Arabic: "يدفع لـ أنت" and "دفع أنت", which are not correct Arabic.
- Fix: separate texts for "you" ("Omar Khaled pays you", "You pay Omar Khaled"; "Omar Khaled يدفع لك", "دفعت أنت").
- Recommendation: fix. Decision: separate texts  Reason: "pays You" and "لـ أنت" were wrong grammar.  Decided: 2026-12-23

**M4-U7. Mistakes in groups are hard to correct (medium).** A shared expense can only be deleted, not edited, and a recorded payment cannot be undone at all. The expense details do not show who paid or the date. Deleting a group shows the same warning even when people still owe money, although leaving is blocked in that case.
- Fix: show payer and date in the details, let the user delete a payment they recorded, and mention open debts before deleting a group.
- Recommendation: do these three; leave expense editing as a known limit. Decision: three small fixes  Reason: Details show payer and date, a payment can be deleted by the two people in it, and deleting a group mentions open debts. Editing an expense is declined (known limit): delete it and add it again.  Decided: 2026-12-23

**M4-U8. Messages cover the main button (low).** "Salma Tarek was added" and "Payment saved" hide most of the "Add expense" button for a few seconds. Saving an expense shows no message at all.
- Fix: floating messages above the button, and an "Expense added" message.
- Recommendation: fix. Decision: floating messages  Reason: The "Add expense" button stays usable, and saving an expense now shows "Expense added".  Decided: 2026-12-23

**M4-U9. Small inconsistencies in groups (low).** Add expense shows its first two field names only as hints, which disappear when typing, while Edit profile has labels above the fields. The payment field shows "2020.00" with no EGP. "You" has the avatar "Y" in the payment sheet and the first letter of the name elsewhere. A new group with one member says "Settled up" and suggests adding an expense; it should suggest adding a member first.
- Recommendation: fix together. Decision: fix  Reason: Labels above the fields, EGP on the payment field, the same avatar letter everywhere, and a new group suggests adding friends first.  Decided: 2026-12-23

**M4-U10. Details for Arabic and screen readers (low).** In Arabic, amounts use 2,900.00 but dates use ٢٠٢٦; pick one style of digits (with M3). The icons in the category editor have no names, so a screen reader cannot tell them apart.
- Recommendation: fix. Decision: fix: 0-9 in dates  Reason: Amounts already use 0-9. Set once in `main.dart`, so it changes Arabic dates in the whole app; tell M3. Category icons have names for screen readers.  Decided: 2026-12-23

Also visible on these screens: M3-U1 (numbers in a different font) and M3-U2 (black buttons next to mint ones). M3 decides those.

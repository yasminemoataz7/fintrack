# M2 (Hatem): what was reviewed, what was changed, what is open

Scope: wallets, transactions, transfers, categories data, search and filter,
recurring rules, receipt scanning and upload, the demo data generator.

## Changed in this review (M2 files only)

1. **Home card overflow fixed.** At 320 px wide with 160% text the "Total balance / Wallets" row in `home_screen.dart` overflowed by 215 px. Both labels now shrink with an ellipsis. Test added in `money_screens_test.dart`: the home, add transaction, wallets, transfer, search and recurring screens must show no layout error at 320x568 and text scale 1.6 (all six failed before the fix, all pass now).
2. **Home feed uses `ListView.builder`.** It was a `ListView` with every transaction of the month built at once. It now builds only visible rows (Lecture 6 slides 6-7, Lecture 4 slide 41). Same screen, same keys, all tests pass.
3. **Housekeeping.** Deleted the old local scratch files `m2_checks.log` and `run_m2_checks.bat` (untracked). Excluded the `Lecture/` folder from git for this clone only (`.git/info/exclude`); it was untracked and not ignored.

Result: `flutter analyze` clean, 626 tests pass (620 before plus 6 new). Nothing is committed.

## Open items for M2

| # | Item | Needs | Notes |
| --- | --- | --- | --- |
| 1 | ~~Atomic transaction + wallet write, atomic transfer~~ | done | `LocalTransactionRepository` (add, update, delete) and `LocalWalletRepository.transfer` now use `SyncedTable.saveMany`: the entry and its wallets are one write. Tests in `local_m2_repositories_test.dart`. The recurring runner uses the same repository; its rule update is a separate write but safe, because a repeated occurrence is detected by its fixed id and skipped. |
| 2 | Wallet balance can lose an entry when two phones edit offline | Team decision with M1 | Derived balance (opening balance + entries) removes the conflict. If chosen, M2 changes `Wallet`, the repositories and the seed script. |
| 3 | Real Supabase test | An account (dashboard "Add user" with Auto Confirm, or wait out the email limit), `USE_MOCKS=false` | Check wallets, transactions, transfer, recurring rule, receipt upload (`receipts/<user id>/...`), offline then online sync, and the seed SQL. |
| 4 | Transaction details screen | Decision | Listed in the plan; today it is the edit screen. Either build a read-only details page or change the plan text. |
| 5 | Viewing a saved receipt | Decision | The row stores the Storage path. Showing the photo needs `createSignedUrl` on the private bucket. |
| 6 | Landscape layouts | Optional | No overflow found at 800x360; a Row layout for home and wallets would match Lecture 7 slide 15. |
| 7 | Arabic receipts | Known limit | ML Kit text recognition here reads Latin script only; digits and dates are parsed, the user confirms every field. |

## M2 decisions to be ready to defend

- **Local-first repositories over `SyncedTable`**, with checks before writes, because the README requires offline use and `LocalStore` keeps tests fast.
- **Recurring rules**: deterministic transaction id from rule id and date, so a second run or second phone cannot duplicate a bill; catch-up runs oldest first; insufficient funds leaves the rule "Overdue" without stopping the others.
- **Receipts**: on-device OCR, parsing rules for total, date and merchant, a confirm sheet, photos kept per user on the phone and uploaded to a private bucket when online. Why not a cloud API: see `02-defense-qa.md`, section 1.
- **Categories**: chips instead of a dropdown, with the suggestion chip from M1's `CategorySuggester`; `recordChoice` is called on save so the model learns.
- **Validation** lives in `core/validation/validators.dart` (amount greater than 0 with at most 2 decimals, no future date, different wallets for a transfer).

## Decisions you must make (fill in and send back)

**D1. Wallet balance conflicts (with M1, who decides the approach).** Derived balance (opening balance plus entries), recompute after sync, or document as a known limit. Your part: agree to the model change and update the wallet model, repositories and seed script. Decision: ____  Reason: ____  Decide by: ____

*Decided 2026-12-24:* known limit for now (M1 proposed, M2 agrees). No code change.

**D2. Transaction details screen.**
- A. Build a read-only details page (amount, category, wallet, note, receipt, recurring rule).
- B. Change the plan text: details and editing are one screen.
- Recommendation: B, unless there is time after the real-backend test. Decision: ____  Reason: ____  Decide by: ____

**D3. Viewing a saved receipt photo.**
- A. Show it on the edit screen using a signed URL from the private bucket.
- B. Leave it as stored only, and say so.
- Recommendation: A if D2 is A, otherwise B. Decision: ____  Reason: ____  Decide by: ____

**D4. Landscape for home and wallets.** Build a Row layout (Lecture 7 slide 15) or record that portrait use is intended. Recommendation: record it. Decision: ____  Reason: ____  Decide by: ____

## UI/UX findings from the emulator test (2026-12-23): decide what to do

Found while running the real app on the Android emulator. Nothing here is built yet; each item needs your decision.

**M2-U1. A category name appears twice.** A transaction with no note shows the category as its title and again in the subtitle ("Entertainment" over "Entertainment · Wed, Dec 23"). Fix: show only the date when the title is the category. File: `transaction_tile.dart`. Decision: ____  Decide by: ____

**M2-U2. Income and expense are marked differently.** Expenses show "-EGP 50.00" and income shows "EGP 500.00". Fix: add "+" to income. Decision: ____  Decide by: ____

**M2-U3. One icon, two meanings.** The ⇄ icon is "recurring bills" on Home and "transfer" on Wallets. Fix: keep swap arrows for transfers and use a repeat-calendar icon for recurring. Decision: ____  Decide by: ____

**M2-U4. Wallet balances are small.** In the wallet list the amount is smaller than the name. Fix: larger, with shrink-to-fit so it still passes the 320 px / 160% text test. Decision: ____  Decide by: ____

**M2-U5. No way to correct a balance.** The balance field exists only when adding a wallet. Fix: an "Adjust balance" button in the wallet sheet: the user types the real balance and the app records the difference as a correction transaction (one atomic save). Decision: ____  Decide by: ____

**M2-U6. The allowance is not shown on Home.** Add one line on the Home card ("Monthly allowance EGP 3,000 · 9 days to go"), and, if M1-U2 chooses an automatic allowance rule, make sure the rule shows in the recurring list. Depends on M1-U2 and M3-U3. Decision: ____  Decide by: ____

Test steps for the real-backend check (recurring, offline, offline receipt) are in the team chat; steps 8, 9 and 11 of the checklist.

**M2-U7. Balance corrections should not count as income or spending.** Proposal: an `is_adjustment` flag on the transaction (see the briefs in M1, M3 and M5). My part, once M1's migration is applied: add the field to the model and JSON; make "Adjust balance" set it and use no category; skip flagged rows in the Home income/expense card; show them in the feed as "Balance correction" without a "+"; update the seed script and tests. Until then the correction is saved under "Other income" / "Other".
- Options: (A) leave the category fallback and document it as a known limit; (B) the flag, with all three members changing their part.
- Recommendation: B if M1, M3 and M5 accept; otherwise A.
- Decision: ____  Decide by: ____

**M2-U8. Opening balances and transfers leave no row in the feed.** A wallet created with money, or a transfer, changes the total balance without any transaction, so the Home card ("Income 500 / Expense 0") does not explain the total. Found when the total read 491.12 on an account with one income row.
- Options: (A) leave it and add a line on Home explaining that the total includes opening balances and transfers; (B) when a wallet is created with money, also create an "Opening balance" row marked so it is not counted as income (needs the same `is_adjustment` flag as M2-U7, so decide both together); (C) show transfers in the feed as their own rows.
- Recommendation: B together with M2-U7, and C if time allows.
- Decision: ____  Decide by: ____


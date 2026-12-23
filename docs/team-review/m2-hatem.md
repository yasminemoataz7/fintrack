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

**D2. Transaction details screen.**
- A. Build a read-only details page (amount, category, wallet, note, receipt, recurring rule).
- B. Change the plan text: details and editing are one screen.
- Recommendation: B, unless there is time after the real-backend test. Decision: ____  Reason: ____  Decide by: ____

**D3. Viewing a saved receipt photo.**
- A. Show it on the edit screen using a signed URL from the private bucket.
- B. Leave it as stored only, and say so.
- Recommendation: A if D2 is A, otherwise B. Decision: ____  Reason: ____  Decide by: ____

**D4. Landscape for home and wallets.** Build a Row layout (Lecture 7 slide 15) or record that portrait use is intended. Recommendation: record it. Decision: ____  Reason: ____  Decide by: ____

# Test plan

## Automated tests

703 tests on 23 December 2026, run with `flutter test`. CI runs
`flutter analyze` and all tests on every pull request into `develop` or `main`.
702 pass. One fails: "saves an expense, then edits and deletes it" in
`money_screens_test.dart` (M2). It expects EGP 3,500.00 once on the home
screen and finds it twice.

| Area | Owner | Tests | What they cover |
| --- | --- | --- | --- |
| App start, login redirect, sync, validators | M1 / M2 | 30 | `app_test.dart`, `core/` |
| Category suggestions (rules, Naive Bayes) | M1 | 25 | `category_suggester_test.dart`, `naive_bayes_test.dart` |
| Money screens, search, wallets, transactions, recurring rules, demo data | M2 | 51 | `money_screens_test.dart`, `search_transactions_test.dart`, `local_m2_repositories_test.dart`, `mock_repositories_test.dart`, `recurring_rules_test.dart`, `demo_data_test.dart` |
| Receipts (parsing, scan, upload) | M2 | 28 | `receipt_*_test.dart` |
| Budgets and income allocation | M3 | 132 | `budgets/` |
| Goals | M3 | 89 | `goals/` |
| Notifications and allowance dates | M3 | 79 | `notifications/`, `allowance_dates_test.dart` |
| Groups and split expenses | M4 | 56 | `groups/`: splits, debt simplifier, screens, every group action without internet |
| Profile, settings, categories manager | M4 | 25 | `profile/`: saved theme and language, categories, edit profile, phone format |
| Localisation | M4 | 1 | `l10n_keys_test.dart`: English and Arabic have the same keys |
| Reports, forecast, unusual days, export | M5 | 187 | `reports/` |
| **Total** | | **703** | |

Automated tests use fake data or a local database. They do not reach the real
Supabase project.

## Manual cases still needed

Fill in the result, device and date when each case is run.

| # | Case | Expected | Result |
| --- | --- | --- | --- |
| 1 | Real Android phone, `USE_MOCKS=false`: sign up, confirm the email, finish onboarding | Home opens with the first wallet | |
| 2 | Google sign-in on a real phone | Returns to the app, signed in | |
| 3 | Airplane mode: add a transaction, then reconnect | Saved at once, then appears in Supabase | |
| 4 | Two accounts in one group: A adds an expense, B pulls to refresh | B sees the expense and the right balance | |
| 5 | Airplane mode: create a group, add a member, add an expense, settle up, delete an expense | The offline message each time, never a raw error; nothing is saved | |
| 6 | Turn the internet off while a group is open, then pull to refresh | "Couldn't load your groups" with a retry button that works after reconnecting | |
| 7 | Choose dark mode and Arabic, close the app fully, open it again | Opens dark and in Arabic with no flash | |
| 8 | Go through every screen in Arabic | Right-to-left layout, no English text, no cut-off text | |
| 9 | Scan a printed Latin receipt, then an Arabic one | Total and date are filled in; Arabic words may be missing; the user confirms | |
| 10 | Upload a receipt photo offline, then reconnect | Uploaded to the user's own folder | |
| 11 | Reminders on a real phone, with the app closed | The notification arrives on time | |
| 12 | Export PDF and CSV, share to another app | Files open and Arabic is readable | |
| 13 | iPhone: build, sign in, camera permission, notifications | Same behaviour as Android | |

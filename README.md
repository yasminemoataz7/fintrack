# FinTrack 💸

Student finance app for Egyptian university students — Flutter + Supabase.

## 0. One-time repo creation (M1 only)

This starter has no `android/` and `ios/` folders yet. Generate them once,
then commit everything:

```bash
flutter create --org io.fintrack --project-name fintrack --platforms android,ios .
rm test/widget_test.dart          # Flutter's sample test, not needed
git init && git add . && git commit -m "Project skeleton"
git branch develop
```

## 1. First-time setup (everyone)

1. Install Flutter 3.38.7 (see `.fvmrc`) and run `flutter doctor`.
2. Clone the repo and switch to `develop`:
   ```bash
   git clone <repo-url> && cd fintrack
   git checkout develop
   ```
3. Create your `.env` (it is git-ignored, never commit it):
   ```bash
   cp .env.example .env
   ```
   Fill in `SUPABASE_URL` and `SUPABASE_ANON_KEY` (ask M1), **or** set
   `USE_MOCKS=true` to run with fake data and a fake signed-in user.
4. Run:
   ```bash
   flutter pub get
   flutter run
   ```

## 2. Folder structure

```
lib/
  main.dart                 loads .env, starts Supabase, runs the app
  app.dart                  MaterialApp: theme, language, router
  core/                     shared by everyone
    config/env.dart         reads .env
    router/                 go_router + routes.dart (add your paths here)
    theme/app_theme.dart    M3's design system goes here
    validation/             shared validators (M2)
    widgets/                shared widgets (bottom nav, placeholders…)
    data/in_memory_table    helper for mock repositories
    sync/                   offline database (Drift) + SyncService (M1)
    providers.dart          useMocksProvider, supabaseClientProvider
  features/<module>/
    data/                   models, repository interface, Supabase + mock implementations
    logic/                  Riverpod providers
    ui/                     screens and widgets
  l10n/app_en.arb, app_ar.arb   all UI text (M4 owns; everyone adds strings)
supabase/schema.sql         database schema + RLS (run in Supabase SQL Editor)
supabase/migrations/        later database changes (run in order: 002, 003, …)
test/                       unit + widget tests, same folders as lib/
```

## 3. Rules

- **Screens never call Supabase.** Only classes in `data/` do. Screens use
  Riverpod providers.
- **Week 1 contracts** — don't rename these without telling the team:
  `AuthService`, `ProfileRepository`, `WalletRepository`,
  `CategoryRepository`, `TransactionRepository`.
  Until a real implementation exists, the provider returns the mock.
- **No hard-coded text.** Add strings to both `app_en.arb` and `app_ar.arb`,
  then use `AppLocalizations.of(context).yourKey`.
- **Money** is `numeric(12,2)` in the database; always format with `formatEgp()`.
- **Definition of done:** light + dark, validation + errors,
  works offline (groups: a clear "no internet" message), strings localised, ≥1 unit test, merged into `develop`.

## 4. Git workflow

| Branch | Purpose |
|---|---|
| `main` | Only working, demo-able code. Merged from `develop` at each gate. |
| `develop` | Integration branch. All PRs go here. |
| `m1-backend`, `m2-transactions`, `m3-planning`, `m4-social`, `m5-reports` | One long-lived branch per member. |

- Pull from `develop` often: `git pull origin develop`.
- Open a PR into `develop` **at least twice a week**.
- Every PR needs one review (M1 or another member) and green CI.
- GitHub → Settings → Branches: protect `main` and `develop`
  (require PR + passing status checks).

## 5. Adding your module (example: M3 budgets)

1. `lib/features/budgets/data/budget_repository.dart` — interface.
2. `mock_budget_repository.dart` + `supabase_budget_repository.dart`.
3. `logic/budget_providers.dart` — providers that pick mock or real.
4. `ui/` — screens; add sub-routes under the Budgets branch in `app_router.dart`.
5. Tests in `test/features/budgets/`.

## 6. Offline-first data (M1) — how to use it in your module

Data for these tables lives **on the phone first** and syncs to Supabase
automatically: `wallets, categories, transactions, transfers,
recurring_rules, budgets, goals, goal_contributions`.
(Groups / split expenses stay online-only because they are shared.)

In your repository, use a `SyncedTable` instead of calling Supabase:

```dart
final table = ref.watch(syncedTableProvider('transactions'));

table.watchAll();               // Stream<List<Map>> — live, works offline
await table.save(tx.toJson());  // insert or update (adds id + user_id)
await table.delete(id);         // soft delete, synced as deleted_at
```

Rules:
- `toJson()` must use the **Supabase column names** and JSON-safe values
  (dates as ISO strings, not `DateTime`).
- Don't set `updated_at` yourself — `save()` does it.
- Show sync state with `syncStatusProvider` / `pendingChangesCountProvider`
  (see the "Sync now" row on the Profile screen).

If you change the Drift tables in `lib/core/sync/drift/app_database.dart`,
regenerate the database code (the `--force-jit` flag is required):

```bash
dart run build_runner build --force-jit --delete-conflicting-outputs
```

How it works: `save()` writes to the local Drift database and adds the change
to a queue. `SyncService` uploads the queue (oldest first) and downloads
changes from other devices using `server_updated_at`. Conflicts:
last-write-wins on `updated_at` (an older edit never overwrites a newer one).

## 7. Groups & split expenses (M4)

Groups are **online-only** (shared between users), so `GroupRepository`
talks to Supabase directly instead of using `syncedTableProvider`. Without
internet every group action shows a translated message (`groupErrorText`),
never a raw error.

- Run `supabase/migrations/008_groups.sql` after 007. It adds
  `group_member_list`, `add_group_member_by_email` and `add_shared_expense`
  (expense + splits saved together; shares must add up to the amount).
- Splits are worked out in piastres (`split_calculator.dart`), so equal /
  exact / % splits always add up exactly. `debt_simplifier.dart` turns net
  balances into the fewest "who pays whom" payments (at most n − 1).
- Mock mode: add members with `omar@`, `nour@`, `youssef@`, `mariam@` or
  `salma@fintrack.app`.
- Settle-up reminders: every Saturday at 18:00 while you owe money in a group,
  if the switch in Notifications is on (`groupDebtsProvider`,
  `settleUpReminderSyncProvider`).
- Theme and language are saved on the phone (`settings_providers.dart`,
  loaded in `main.dart`). Profile → Settings / Categories / Edit profile.

## 8. Packages added later (by owner)

| Package | Owner | When |
|---|---|---|
| `drift`, `drift_flutter`, `build_runner`, `drift_dev` | M1 | Week 4 ✅ |
| `fl_chart` | M5 | Week 3 |
| `google_mlkit_text_recognition`, `image_picker` | M2 | Week 5 |
| `http` | M2 | December 2026 (currency converter) |
| `uuid` | M1 | December 2026 (row ids) |
| `flutter_local_notifications` | M3 | Week 5 |
| `pdf`, `share_plus` | M5 | Week 6 (CSV is built by hand, no package) |

## 9. Supabase setup (M1)

1. Create the project, then run in **SQL Editor**, in this order:
   `supabase/schema.sql`, then every file in `supabase/migrations/` (002, 003, 004…).
2. **Authentication → URL Configuration → Redirect URLs**: add
   `io.fintrack.app://login-callback` (used by the sign-up and password-reset
   emails).
3. GitHub → Settings → Secrets → Actions: add `SUPABASE_URL` and
   `SUPABASE_ANON_KEY` (used by the release APK build).

## 10. Currency converter and landscape Home (M2)

- **Currency converter**: Add transaction → "Convert from another currency"
  turns an amount in another currency into pounds. Rates come from the free
  `open.er-api.com` REST API (no key), so it needs the internet. Code in
  `lib/features/currency/`; mock mode uses fixed rates.
- **Landscape Home**: `home_screen.dart` uses `MediaQuery.orientationOf` to put
  the summary card beside the transaction list when the phone is sideways.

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

1. Install Flutter (stable) and run `flutter doctor`.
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
    providers.dart          useMocksProvider, supabaseClientProvider
  features/<module>/
    data/                   models, repository interface, Supabase + mock implementations
    logic/                  Riverpod providers
    ui/                     screens and widgets
  l10n/app_en.arb, app_ar.arb   all UI text (M4 owns; everyone adds strings)
supabase/schema.sql         database schema + RLS (run in Supabase SQL Editor)
test/                       unit + widget tests, same folders as lib/
```

## 3. Rules

- **Screens never call Supabase.** Only classes in `data/` do. Screens use
  Riverpod providers.
- **Week 1 contracts** — don't rename these without telling the team:
  `AuthService`, `ProfileRepository`, `WalletRepository`,
  `CategoryRepository`, `TransactionRepository`, `CategorySuggester`.
  Until a real implementation exists, the provider returns the mock.
- **No hard-coded text.** Add strings to both `app_en.arb` and `app_ar.arb`,
  then use `AppLocalizations.of(context).yourKey`.
- **Money** is `numeric(12,2)` in the database; always format with `formatEgp()`.
- **Definition of done:** matches Figma, light + dark, validation + errors,
  works offline, strings localised, ≥1 unit test, merged into `develop`.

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

## 6. Packages added later (by owner)

| Package | Owner | When |
|---|---|---|
| `drift`, `sqlite3_flutter_libs`, `build_runner`, `drift_dev` | M1 | Week 4 |
| `fl_chart` | M5 | Week 3 |
| `google_mlkit_text_recognition`, `image_picker` | M2 | Week 5 |
| `flutter_local_notifications` | M3 | Week 5 |
| `pdf`, `csv`, `share_plus` | M5 | Week 6 |

## 7. Supabase setup (M1)

1. Create the project, then run `supabase/schema.sql` in **SQL Editor**.
2. **Authentication → Providers → Google**: enable and add the OAuth client.
3. **Authentication → URL Configuration → Redirect URLs**: add
   `io.fintrack.app://login-callback`.
4. GitHub → Settings → Secrets → Actions: add `SUPABASE_URL` and
   `SUPABASE_ANON_KEY` (used by the release APK build).

# Review brief for M1 (Yasmine): backend, auth, sync, CI

Scope reviewed: `lib/core/` (sync, router, config, providers), `features/auth`,
`features/categories` (suggester), `supabase/` (schema, migrations 002-008, Edge
Function), `.github/workflows/ci.yml`, `.env` handling.

## What is good (keep it)

- Row Level Security is enabled on all 17 tables; `security definer` functions set `search_path`.
- The Edge Function checks the caller with `auth.getUser()` and works only on that user's rows.
- `LocalStore` is an interface with a Drift and an in-memory version, which is why every module can be tested without a database.
- Sync rules (queue, soft delete, `server_updated_at` cursor, last-write-wins) are written down in the README.
- CI runs analyze and tests on every PR and builds the APK from secrets on `main`.

## Findings, in priority order

1. **No atomic multi-row write (medium).** `LocalStore.writeLocal(entity, row)` saves one row in one Drift transaction (`drift_local_store.dart:55`). M2's add/edit/delete transaction saves the transaction, then the wallet; a transfer saves three rows. A crash between two saves leaves the wallet out of step with its entries, and the plan promises atomic transfers. Lecture 8 (slides 21-22) is exactly this: a transaction is all-or-nothing.
2. **Wallet balance conflicts (medium, design).** The balance is a stored number, synced last-write-wins. Two phones adding expenses offline lose one amount in the balance. Decide the fix with M2: derive the balance (opening balance plus entries) or repair it after each sync.
3. **Env handling (medium).** `.gitignore` ignores only `.env`; use `.env` and `.env.*` with `!.env.example` (Lecture 5 slide 56). `.env.example` has `USE_MOCKS=false` while the README and CI treat mocks as the safe first run; pick one default and say so in the file. State in the README that `.env` is bundled in the APK, so it may hold only the public anon key.
4. **Flutter version (medium).** the project notes file and CI say 3.38.7, README says "stable", `pubspec.yaml` says `sdk: ^3.5.0`. Pin one version everywhere. `develop` once could not resolve on 3.38.7 because the lock was made with Flutter 3.44+; confirm the lock in `develop` now matches the pinned version.
5. **Debug screens in release (low).** `app_router.dart:202-203` registers `/profile/offline-test` and `/profile/categorise-test` in every build; only the tiles are behind `kDebugMode`. Wrap the two routes in `if (kDebugMode)`. Both screens and `onboarding_screen.dart:668` (`'EGP'`) have hard-coded English text; move to the ARB files or keep the debug screens out of release.
6. **Local schema (design, defense).** All eight tables live in one JSON table (`LocalRows`) with `schemaVersion` 1 and no migration. Add a one-paragraph note in the README on why (one sync engine) and what the migration plan is (Lecture 8 slide 24).
7. **Generated files (low).** `lib/l10n/app_localizations*.dart` are generated and tracked. Either stop tracking them (CI already runs `pub get`, which generates them) or add `.gitattributes` with `lib/l10n/app_localizations*.dart text eol=lf` to end the line-ending noise.
8. **Lecture alignment (defense).** Be ready to explain Supabase vs Firebase, Drift vs sqflite, the custom `uuidV4()` vs the `uuid` package, and Naive Bayes in an Edge Function vs a cloud AI API. Answers are in `01-lecture-mapping.md` and `02-defense-qa.md`.

## Task brief (paste as is)

> You own the backend and sync layer of FinTrack (Flutter, Riverpod, Drift, Supabase). Make these changes without renaming any public repository contract (`AuthService`, `ProfileRepository`, `WalletRepository`, `CategoryRepository`, `TransactionRepository`, `CategorySuggester`).
>
> 1. **Atomic writes.** Add `Future<void> writeLocalMany(List<({String entity, Map<String, dynamic> row})> writes)` to `LocalStore`, implemented in `DriftLocalStore` with one `db.transaction(...)` that does the same work as `writeLocal` for every item (row upsert, remove older queue entry for the same row, insert queue entry), and in `InMemoryLocalStore`. Expose it as `SyncedTable.saveAll(...)` or a small helper that takes several tables. Tests: if the second write throws, neither row nor queue entry exists; the queue order is the call order; the existing sync tests still pass. Then tell M2 so the transaction, transfer and recurring repositories can use it.
> 2. **Balance conflicts.** Together with M2, choose between (a) storing an `opening_balance` and deriving the balance from entries, or (b) recomputing the balance after each sync. Write the choice and the reason in the README section 6.
> 3. **Env.** Update `.gitignore` to ignore `.env` and `.env.*` but keep `.env.example`. In `.env.example` set `USE_MOCKS=true` as the default with a comment on how to switch. Add one README paragraph: `.env` is bundled in the app, only the public anon key goes in it, never a service-role key.
> 4. **One Flutter version.** Use 3.38.7 (or the newer one the team agrees on) in the project notes file, README, CI, `.fvmrc`, and set `environment.sdk` in `pubspec.yaml` to match. Run `flutter pub get` on that version and commit the lock.
> 5. **Debug routes.** Register the two test routes only when `kDebugMode`.
> 6. **Generated l10n.** Pick one of: untrack the generated files, or add `.gitattributes` with `eol=lf` for them.
> 7. **README.** Add 5 lines under section 6 on the generic JSON table: why, the limits (no SQL filters, no indexes), and the migration plan.
>
> Done means: `flutter analyze --no-fatal-infos` and `flutter test` pass, CI is green, and a PR into `develop` lists each of the seven items as done or declined with a reason.

## Decisions you must make (fill in and send back)

Each decision has an owner (you) and a deadline. Write the choice and the reason; the reason is what you will say in the defense.

**D1. Wallet balance conflicts (with M2).** Two phones adding expenses offline lose one amount in the balance.
- A. Derive the balance: store an opening balance, balance = opening + entries (no conflict possible; M2 changes the wallet model and repositories).
- B. Keep the stored balance and recompute it after every sync.
- C. Keep as is and document it as a known limit.
- Recommendation: A. Decision: ____  Reason: ____  Decide by: ____

**D2. Local database shape.** One generic JSON table (`LocalRows`) or typed tables.
- A. Keep the JSON table and document limits and a migration plan.
- B. Add typed tables for transactions only (SQL filters and indexes), keep the rest generic.
- Recommendation: A, unless performance tests with about 5,000 rows show a problem. Decision: ____  Reason: ____  Decide by: ____

**D3. Default for `USE_MOCKS` in `.env.example`.** `true` (safe first run, matches CI) or `false` (real backend). Recommendation: `true`. Decision: ____  Reason: ____  Decide by: ____

**D4. Flutter version for everyone.** Keep 3.38.7, or move the team and CI to a newer one (then regenerate the lock and re-run all tests). Recommendation: keep 3.38.7 until after the final demo. Decision: ____  Reason: ____  Decide by: ____

**D5. Riverpod version.** Stay on 2.6.1 (current, uses `StateProvider`) or upgrade to 3.0 as in Lecture 6 slide 23 (`StateProvider` moves to `legacy.dart`). Recommendation: stay on 2.6.1 and say why. Decision: ____  Reason: ____  Decide by: ____

**D6. Debug screens.** Register the two test routes only in debug builds, or delete both screens before release. Recommendation: debug-only routes. Decision: ____  Reason: ____  Decide by: ____

**D7. Unused `mocktail`.** Remove it from `pubspec.yaml` or use it in a test. Recommendation: remove. Decision: ____  Reason: ____  Decide by: ____

**D8. Generated l10n files (with M4).** Untrack them or keep them with `.gitattributes` `eol=lf`. Recommendation: keep tracked with `eol=lf`. Decision: ____  Reason: ____  Decide by: ____

## UI/UX findings from the emulator test (2026-12-23): decide what to do

Found while running the real app on the Android emulator. Each item needs your decision: do it, change it, or decline with a reason.

**M1-U1. The email confirmation link does not work.** After sign-up, the email link opens `http://localhost:3000/?error=access_denied&error_code=otp_expired...`, which nothing serves on a phone.
- Cause: `signUpWithEmail` in `supabase_auth_service.dart` does not pass `emailRedirectTo`, so Supabase falls back to the project's Site URL, still the default `http://localhost:3000`. Google sign-in and password reset already pass `redirectUrl`.
- Options: (A) add `emailRedirectTo: redirectUrl` to `signUp(...)` and set the Supabase Site URL and Redirect URLs to `io.fintrack.app://login-callback`; (B) turn off "Confirm email" for the demo project (weaker, but no email step).
- Recommendation: A. It must be done before real users sign up on the shared project.
- Decision: ____  Reason: ____  Decide by: ____

**M1-U2. The monthly allowance entered in onboarding is invisible.** The user enters 3000 and the allowance day, then sees a wallet at 0 EGP and the number nowhere. It feeds only "Safe to spend today" on Budgets. The first wallet is created empty.
- Options: (A) after the allowance step, ask "Add this month's allowance to your first wallet now?" and create the wallet with that opening balance; (B) create a monthly "Allowance" income rule on the allowance day using M2's recurring rules, so the balance fills itself; (C) only explain it: add a sentence under the allowance field saying what it is used for.
- Recommendation: B, together with M2-U6 (allowance line on Home). Needs M3 to confirm the allowance is not counted twice in safe-to-spend (see M3-U3).
- Decision: ____  Reason: ____  Decide by: ____

## Brief for M2-U7: add the `is_adjustment` flag (database and sync)

**Context.** M2 added an "Adjust balance" button to the wallet sheet. It records the difference between the stored balance and the real one as a normal transaction, so the wallet balance and the history agree. Today that correction is saved under the category "Other income" or "Other", so it counts as income or spending in budgets and reports. It is neither. The proposal (decision M2-U7) is a flag on the transaction, `is_adjustment`, that every spending/income calculation skips. The wallet balance still includes it.

**Nothing below is built yet.** It only goes ahead if M1, M3 and M5 all accept it. If you decline, say so in the decision log; M2 keeps the category fallback and documents it as a known limit.

**Your part**
1. Add a migration (next number after the current latest) that runs: `alter table public.transactions add column is_adjustment boolean not null default false;`. Existing rows keep `false`.
2. Add `is_adjustment` to the sync column list / table definition for `transactions`, so push and pull carry it. Check that `updated_at` handling and last-write-wins are unaffected.
3. Check that RLS needs no change (the column sits on a row the user already owns) and that no view or function sums `transactions` without the filter, for example the wallet-balance trigger (it must still include adjustments) and anything that reports income or expense.
4. Tell M2 the migration is applied on the shared project, so M2 can ship the model change.

**Done when:** the column exists on the shared project, a row with `is_adjustment = true` syncs both ways, and the wallet balance still includes it.

- Decision: ____  Reason: ____  Decide by: ____

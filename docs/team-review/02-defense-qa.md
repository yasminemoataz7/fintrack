# Practice questions for the defense

Each answer is short on purpose: say it in 20 seconds, then show the file.
Format: **Q**, **A**, and where to point.

## 1. Choice of tools

**Q. The lectures use Firebase. Why Supabase?**
A. Our data is relational (wallets, transactions, categories, group splits) and money must be exact. Postgres gives joins, `numeric(12,2)` and SQL functions that save an expense and its splits together. Firestore has no joins (L7 s5). We still get what Firebase offers: email and Google sign-in, realtime, storage. Point to: `supabase/schema.sql`, `008_groups.sql`.

**Q. What if we remove Supabase and use Firebase?**
A. Only the `data/` classes change; screens call providers and repositories, never the backend. Policies become Firebase Security Rules. The offline sync layer gets smaller because Firestore caches by itself. Group saves that are now one SQL function would become client batches. Point to: the README rule "screens never call Supabase".

**Q. The lectures use sqflite. Why Drift?**
A. Both are SQLite. Drift gives live streams (`watch`), so every screen updates when data changes, and it runs in tests with an in-memory store. With sqflite each screen would reload manually (L8 s31). Point to: `core/sync/drift/`.

**Q. What if we replace Drift with sqflite?**
A. Only `DriftLocalStore` changes, because everything uses the `LocalStore` interface. We would lose streams and add a manual notifier. The rest (sync queue, repositories) is unchanged.

**Q. Your local database is one JSON table. Isn't that a bad schema?**
A. It is a trade-off: one sync engine for eight tables, and a table can be added with no migration. The cost is no SQL `WHERE` or indexes; filters run in Dart over the loaded rows (fine for thousands of rows). If the data grew, we would add typed tables for transactions only and keep the sync queue. Point to: `app_database.dart`. Be honest that `schemaVersion` is 1 and there is no migration path yet (L8 s24).

**Q. Why Riverpod and not setState, Provider, or Bloc?**
A. `setState` cannot update another screen (L6 s16: AddTransaction must update Home). Provider fails at runtime if a provider is missing; Riverpod providers are global and compile-safe (L6 s15). Bloc needs more boilerplate for the same result. We use the lecture's three `ref` methods.

**Q. Lecture 6 says `StateNotifier` is legacy. You use `StateProvider`.**
A. We are on Riverpod 2.6.1 where both are current. `StateProvider` is used three times for single values (theme, language, selected month). On 3.0 they move to `legacy.dart` or become `Notifier`. A one-hour change.

**Q. Why go_router instead of Navigator?**
A. Named paths in one file, an automatic redirect to login when signed out, bottom tabs that keep their state, and a deep link for the Google sign-in callback. `Navigator.pop` is still used to close dialogs.

**Q. Why does the receipt scanner run on the phone, not an AI API like in Lecture 5?**
A. Privacy (a receipt shows spending), offline use, no cost, no key to protect. L5 s55 itself warns that a key in `.env` can be extracted from the app. Cost: it reads Latin text only, so Arabic words are missed, and the user confirms every field anyway.

**Q. What if we used a cloud vision API instead?**
A. It would read Arabic, but we would need internet, a per-call fee, user consent for sending photos, and the key would have to live in an Edge Function, not the app.

**Q. Why your own Naive Bayes and not an LLM?**
A. It learns from each user's own corrections, runs offline, is free, explainable, and no text leaves the account. Order: exact history, then Naive Bayes (after 5 or more choices and 50% confidence), then same merchant, then keyword rules.

**Q. Why not the `uuid` package from Lecture 4?**
A. `uuidV4()` produces the same v4 ids with `Random.secure()`. Rows need an id while offline. Swapping to the package is a one-file change.

**Q. Why not the `http` package?**
A. `supabase_flutter` makes the REST calls; the Edge Function is called through the same client, so errors come back typed.

## 2. Data and money

**Q. How is money stored and why?**
A. `numeric(12,2)` in Postgres, `roundMoney()` in Dart, `formatEgp()` for display; M5 sums in integer piasters. Never floats in the database.

**Q. What happens when you add a transaction?**
A. Validate, check the wallet would not go below zero (`InsufficientFundsException` unless the wallet allows negative), save the transaction, save the new wallet balance, both locally first; the sync queue uploads them later. Point to: `local_transaction_repository.dart`.

**Q. Is that atomic?**
A. Honest answer: the two local writes are separate database transactions. A crash exactly between them would leave the balance one entry behind. The fix is one atomic multi-row write in `LocalStore` (brief for M1). Until then the checks run first so normal failures write nothing.

**Q. What if two phones add an expense offline?**
A. Conflicts are last-write-wins on `updated_at` per row. The transactions both survive (different ids), but the wallet balance row is overwritten by the later one, so one amount is missing from the balance. Fix: derive the balance from opening balance plus all entries, so it can never conflict.

**Q. How do recurring rules avoid creating a bill twice?**
A. Each generated transaction gets a deterministic id from the rule id plus the date. A second run, or a second phone, produces the same id and overwrites instead of duplicating. Missed dates are caught up oldest first. Insufficient funds leaves that rule "Overdue" and continues with the others.

**Q. How does offline mode work end to end?**
A. Writes go to the local database and a queue; `SyncService` uploads oldest first and downloads by `server_updated_at`. Deleting is a soft delete (`deleted_at`) so it syncs. Receipt photos wait in a folder per user and upload when the network returns.

## 3. Security

**Q. Is the `.env` file safe inside the app?**
A. It holds only the public Supabase URL and anon key, which are designed to be public; Row Level Security on every table decides what a user can read. A service-role or secret key must never be put there (L5 s55).

**Q. Why are there two `.env` files?**
A. `.env` is the real, ignored file. `.env.example` is the committed template you copy. CI creates a mock-mode `.env` from the template.

**Q. Can one user read another user's receipt?**
A. No. The bucket is private and the policies allow read, upload and delete only where the first folder name equals the user's id. (L7 s53's rule, `request.auth != null`, would allow it.)

**Q. The Edge Function was deployed with `--no-verify-jwt`.**
A. The function checks the caller itself with `auth.getUser()` on the incoming `Authorization` header, then trains only that user's rows.

## 4. UI

**Q. Do you handle landscape (L7)?**
A. The layouts flex and showed no overflow on 18 screens at 800x360; we did not build a separate Row layout. It would be a `LayoutBuilder` on home and wallets.

**Q. Dark mode and language?**
A. Light and dark themes, `ThemeMode.system` by default, saved with `shared_preferences`; English and Egyptian Arabic with right-to-left through ARB files.

**Q. Why ChoiceChips for categories instead of the lecture's `DropdownButton`?**
A. Fewer taps: every option is visible at once, and the suggested category is a chip right under the note. A dropdown hides the options. `DropdownButton` is still used where the list is long (budget editor, income decision sheet, shared-expense form).

**Q. Why `ListView.builder` only on some lists?**
A. It matters for lists that grow: home feed, search, goals, groups. Forms and tiny lists use `ListView(children)`.

## 5. Process and testing

**Q. How do you know it works?**
A. `flutter analyze` clean and 626 tests: repositories, parsers, sync, widget tests of the screens, and a small-screen check. CI runs both on every pull request.

**Q. What is not tested?**
A. A real device with a live Supabase project end to end, iOS builds, and Arabic receipts with real photos.

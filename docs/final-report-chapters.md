# Final report: chapters by M4

Ready to copy into the final report. Chapter 1 comes from
`team-review/01-lecture-mapping.md`, chapter 2 from
`team-review/00-overview.md`. If either changes, update this file too.

## Chapter 1. Course alignment

This chapter compares what the lectures teach with what FinTrack uses and
says why. "L7 s24" means Lecture 7, slide 24. Lectures: L1 Flutter intro,
L2 Dart and widgets, L3 images and assets, L4 debugging, IDs, navigation and
lists, L5 AI APIs, HTTP and secure keys, L6 state management, camera and maps,
L7 Firebase, dark mode and responsive UI, L8 sqflite.

### 1.1 Same as the lectures

| Topic | Lecture | In FinTrack | Where |
| --- | --- | --- | --- |
| Flutter, Material widgets, Scaffold, Card, ListTile, ListView.builder | L1, L2, L4 (s41), L6 (s6-7) | Same. Long lists use `ListView.builder` (home feed, search, goals, groups); short forms use `ListView(children)`. | `transactions/ui/home_screen.dart`, `search_transactions_screen.dart` |
| Riverpod: `ProviderScope`, `ConsumerWidget`, `ref.watch` / `ref.read` / `ref.listen` | L6 (s20-29) | Same library and same three `ref` rules. 44 files use `Consumer...` widgets. | `main.dart`, all `logic/` folders |
| Async state shows loading / error / data | L6 (s28) | `StreamProvider` (12 files) and `.when(...)` | all list screens |
| `image_picker` camera and gallery, iOS permission texts | L3 (s29-33), L6 (s30-34) | Same package. iOS `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` added; no Android storage permission (L6 s34). | `receipts/data/receipt_scanner.dart`, `ios/Runner/Info.plist` |
| `showDatePicker`, `AlertDialog`, `DropdownButton` | L7 (s6-8) | Same widgets (6, 9 and 3 files). | `add_transaction_screen.dart`, `core/widgets/confirm_delete.dart` |
| Dark mode with `theme`, `darkTheme`, `themeMode` | L7 (s9-11) | Same `MaterialApp` setup; the switch lives in a provider, defaults to the phone setting, and is saved. | `app.dart`, `core/settings/settings_providers.dart` |
| Form validation with `TextFormField.validator` | L7 (s38-39) | Same mechanism, centralised in one `Validators` class and tested. | `core/validation/validators.dart` |
| `flutter_dotenv` and `.env` in assets, ignored by git | L5 (s55-56) | Same. It holds only the public Supabase URL and anon key. | `core/config/env.dart`, `pubspec.yaml` |
| Model classes with `toMap/fromMap` or `toJson/fromJson` | L5 (s12), L8 (s10-12) | Same idea: every model has `fromJson` / `toJson` using the Supabase column names. | `*_models.dart` |
| Delete asks for confirmation | L8 (s41-42) | Shared `confirmDelete` dialog. No swipe-to-delete (`Dismissible`) on purpose. | `core/widgets/confirm_delete.dart` |
| Check `mounted` after `await` | L8 (s32, s44) | Used before `context.pop()` and snackbars after awaits. | add/edit screens |
| Unique IDs with the `uuid` package | L4 (s20-23) | Same package, version 4 ids. Rows get their id on the phone, so they can be saved offline. | `core/utils/uuid.dart` |

### 1.2 Different from the lectures

| Topic | Lecture teaches | We use | Why | If we swapped it back |
| --- | --- | --- | --- | --- |
| **Backend and auth** | Firebase Auth + Cloud Firestore (L7 s5, s17-23) | Supabase Auth + Postgres + Row Level Security | Money data is relational: wallets, categories, transactions, transfers, group splits. Postgres gives joins, `numeric(12,2)` for exact money, and SQL functions that save an expense and its splits together and check that shares add up (`008_groups.sql`). Firestore is a document store with no joins (L7 s5). Both give email sign-in and realtime. | Rewrite only the `data/` classes (screens never call the backend). The sync layer would shrink because Firestore has its own offline cache (L7 s5). Rules move from SQL policies to Firebase Security Rules; the group functions would become client code or Cloud Functions. |
| **Local database** | `sqflite` with a `DatabaseHelper` singleton, one table per entity, `onUpgrade` (L8) | `drift` (SQLite) behind a `LocalStore` interface, generic JSON row table plus a sync queue | Drift is also SQLite, adds streams (`watch`) so screens update live, and works on tests with an in-memory store. One generic table let one sync engine serve all 8 tables. | `sqflite` works too but has no streams: every screen would need `setState` + reload (L8 s31) or a manual stream controller. Typed per-table columns would allow SQL `WHERE` and indexes (L8 s23) but need one migration per table and a sync adapter per table. |
| **Storage of receipt photos** | `firebase_storage` `putFile`, rule `request.auth != null` (L7 s24, s53) | Supabase Storage, private `receipts` bucket, files in `<user id>/<file>`, three policies (read / upload / delete own) | Stricter than L7: the lecture rule lets any signed-in user read every file; ours limits each user to their own folder. The row stores the path, not a public link. Photos wait on the phone until the upload works (offline-first). | Firebase Storage needs the paid plan now (L7 s24). With Firebase, store the download URL and write a per-user rule. |
| **State: legacy classes** | `StateNotifier` in L6 s21-22, then marked legacy in Riverpod 3.0 (L6 s23) | `flutter_riverpod 2.6.1`: `StateProvider` (3), `Notifier` (2), `AsyncNotifier` (1), `StreamProvider` (12) | The pinned stack (go_router 14, drift) was built against 2.x. `StateProvider` is the lecture's "legacy" class in 3.0 but is correct in 2.6.1. | On 3.0, import `flutter_riverpod/legacy.dart` or rewrite those 3 providers as `Notifier`. |
| **Navigation** | `Navigator.push` / `pop` (L4 s30-33) | `go_router`: path routes, `StatefulShellRoute` bottom tabs, login redirect, deep link for the sign-up and password-reset emails | Declarative routes, one place for all paths (`routes.dart`), auth redirect, and the links in the sign-up and password-reset emails open the app through the deep link `io.fintrack.app://login-callback`. `Navigator.pop` is still used to close dialogs (16 files). | Plain `Navigator` would need manual guards on every screen and cannot receive the email deep link cleanly. |
| **Receipt reading (OCR)** | Cloud AI over HTTP: OpenAI API key, `http`, JSON (L5 s13-28, s61 "image captioning") | `google_mlkit_text_recognition`, on the phone, plus our own parser | The receipt shows what the student spends, so it stays on the device; works offline (the app is offline-first); free; no API key to leak (L5 s55 warns the `.env` ships in the app). Trade-off: Latin script only, so Arabic words are not read (digits and dates still are), and the user always confirms. | A cloud vision API reads Arabic but needs internet, costs per call, and the key must sit behind an Edge Function (L5 s55 note), plus user consent for sending photos. |
| **HTTP and JSON** | `http` + `jsonDecode` (L5 s8-12) | The same `http` + `jsonDecode` for exchange rates in the currency converter (`currency/data/exchange_rate_service.dart`). For our own backend, `supabase_flutter` does the REST calls. | Fewer places to forget error codes (401, 429, 500, L5 s61). The converter handles no connection, a timeout and a bad answer itself. | Call the Supabase REST API with `http` plus `jsonEncode`, and add the login token and error handling by hand. |
| **Responsive layout** | `MediaQuery.orientationOf` and `LayoutBuilder`: Column in portrait, Row in landscape (L7 s12-15) | Home uses `MediaQuery.orientationOf`: in landscape the summary card sits beside the list. Budgets and the donut chart use `LayoutBuilder`; `MediaQuery.viewInsetsOf` handles the keyboard. The other screens keep one layout. | FinTrack is meant for portrait use, so only the screens that gain from the width change. Probe result: 18 screens show no overflow at 800x360 landscape; one overflow at 320 px / 160% text (home card) was fixed. | Give the remaining screens, such as wallets, the same Row layout. |
| **Beyond the lectures** | none | `fl_chart` (charts), `pdf` + `share_plus` (export), `flutter_local_notifications` + `timezone` (reminders), `shared_preferences` (saved settings), `intl` + ARB files (Arabic RTL and English) | Each is the standard pub.dev package for its job and is wrapped behind our own class, so a swap touches one file. | One wrapper class per package. |

### 1.3 Lecture topics we did not use

| Topic | Lecture | Why not used |
| --- | --- | --- |
| Google Maps, location, geocoding, geofencing | L6 (s35-47) | No place-based feature in a finance app. Camera and gallery from the same lecture are used. |
| Text to speech, chat UI, image generation | L5 | Not part of the feature list. |
| Firebase Analytics | L7 (s17) | Privacy of financial data; not needed. |
| GridView, Drawer | L1, L4 | Not needed by the screens; the shell uses a bottom `NavigationBar`. |

## Chapter 2. Known limits

| Limit | What it means | Why, and what we would do next |
| --- | --- | --- |
| **Groups are online-only** | Groups, shared expenses and settlements need internet. Without it the app shows "No internet connection. Groups need to be online." in the app's language, and a half-filled expense form is kept so the user can retry. Everything else (wallets, transactions, budgets, goals, reports) works offline. | A group is shared, so every member must see the same balances. Next step: a read-only copy of groups on the phone. |
| **One JSON table on the phone** | All eight synced tables are stored in one local table as JSON. There are no per-table columns, SQL filters or indexes; filtering runs in Dart. The local schema is version 1 with no migration path yet. | One sync engine serves every module. It suits hundreds to a few thousand rows. Next step: a typed table for transactions, with a migration (L8 s24). |
| **Balance conflicts** | The wallet balance is stored, and the latest change wins. If two phones add an expense offline, both expenses are kept but the balance misses one of them. | Next step: calculate the balance from an opening balance plus all entries, so it cannot conflict. |
| **Arabic receipts** | The scanner reads Latin letters only. Arabic words are missed; the user confirms every field before saving. | Reading happens on the phone for privacy, offline use and no cost. A cloud service could read Arabic but needs internet, consent and a protected key. |
| **Currency converter needs internet** | It gets the day's exchange rate online. Without internet it says so, and the user can type the amount in pounds instead. | A saved old rate could be wrong. Next step: keep the last rate and show its date. |
| **Portrait use** | Only Home and Budgets rearrange for a wide screen. The other screens keep their portrait layout. | FinTrack is meant for portrait use. It was checked for overflow at 800x360 and at 320 px with 160% text. |

Solved since the review: a transaction or transfer and its wallet balances are
now saved in one all-or-nothing write (`SyncedTable.saveMany`, L8 s21-22), so a
crash cannot leave a balance out of step.

## Text for the user manual

> **Groups need the internet.** You can use FinTrack without internet for your
> own wallets, transactions, budgets, goals and reports. Groups are shared with
> your friends, so creating a group, adding a member, adding a shared expense
> and settling up need a connection. If you see "No internet connection. Groups
> need to be online.", reconnect and try again. Pull down to refresh and see
> what your friends added.
>
> **Paid in another currency?** On Add transaction, tap "Convert from another
> currency", choose the currency, type the amount and tap Convert. "Use this
> amount" fills in the pounds for you. This needs a connection.
>
> **Turn your phone sideways** on Home to see your balance beside your
> transactions.

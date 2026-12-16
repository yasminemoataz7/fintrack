# Lecture content vs what FinTrack uses

How to read this: for each topic the lectures teach, the table shows what we
did, whether it is the same or different, why, and what changes if it is swapped.
"L7 s24" means Lecture 7, slide 24.

Lectures covered: L1 Flutter intro, L2 Dart and widgets, L3 images and assets,
L4 debugging, IDs, navigation, lists, L5 AI APIs / HTTP / secure keys,
L6 state management (Riverpod), camera and maps, L7 Firebase, dark mode,
responsive UI, L8 sqflite.

## A. Same as the lectures

| Topic | Lecture | In FinTrack | Where |
| --- | --- | --- | --- |
| Flutter, Material widgets, Scaffold, Card, ListTile, ListView.builder | L1, L2, L4 (s41), L6 (s6-7) | Same. Long lists use `ListView.builder` (home feed, search, goals, groups); short forms use `ListView(children)`. | `transactions/ui/home_screen.dart`, `search_transactions_screen.dart` |
| Riverpod: `ProviderScope`, `ConsumerWidget`, `ref.watch` / `ref.read` / `ref.listen` | L6 (s20-29) | Same library and same three `ref` rules. 44 files use `Consumer...` widgets. | `main.dart`, all `logic/` folders |
| Async state shows loading / error / data | L6 (s28) | `StreamProvider` (12 files) and `.when(...)` | all list screens |
| `image_picker` camera and gallery, iOS permission texts | L3 (s29-33), L6 (s30-34) | Same package. iOS `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` added; no Android storage permission (L6 s34). | `receipts/data/receipt_scanner.dart`, `ios/Runner/Info.plist` |
| `showDatePicker`, `AlertDialog`, `DropdownButton` | L7 (s6-8) | Same widgets (6, 9 and 3 files). | `add_transaction_screen.dart`, `core/widgets/confirm_delete.dart` |
| Dark mode with `theme`, `darkTheme`, `themeMode` | L7 (s9-11) | Same `MaterialApp` setup; the switch lives in a provider, defaults to the phone setting, and is saved. | `app.dart`, `core/settings/settings_providers.dart` |
| Form validation with `TextFormField.validator` | L7 (s38-39) | Same mechanism, centralised in one `Validators` class and tested. | `core/validation/validators.dart` |
| `flutter_dotenv` and `.env` in assets, ignored by git | L5 (s55-56) | Same. Differences are in the overview, item 1. | `core/config/env.dart`, `pubspec.yaml` |
| Model classes with `toMap/fromMap` or `toJson/fromJson` | L5 (s12), L8 (s10-12) | Same idea: every model has `fromJson` / `toJson` using the Supabase column names. | `*_models.dart` |
| Delete asks for confirmation | L8 (s41-42) | Shared `confirmDelete` dialog. No swipe-to-delete (`Dismissible`) on purpose. | `core/widgets/confirm_delete.dart` |
| Check `mounted` after `await` | L8 (s32, s44) | Used before `context.pop()` and snackbars after awaits. | add/edit screens |

## B. Different from the lectures (be ready to justify)

| Topic | Lecture teaches | We use | Why | If we swapped it back |
| --- | --- | --- | --- | --- |
| **Backend and auth** | Firebase Auth + Cloud Firestore (L7 s5, s17-23) | Supabase Auth + Postgres + Row Level Security | Money data is relational: wallets, categories, transactions, transfers, group splits. Postgres gives joins, `numeric(12,2)` for exact money, and SQL functions that save an expense and its splits together and check that shares add up (`008_groups.sql`). Firestore is a document store with no joins (L7 s5). Both give email sign-in, Google sign-in and realtime. | Rewrite only the `data/` classes (screens never call the backend). The sync layer would shrink because Firestore has its own offline cache (L7 s5). Rules move from SQL policies to Firebase Security Rules; the group functions would become client code or Cloud Functions. |
| **Local database** | `sqflite` with a `DatabaseHelper` singleton, one table per entity, `onUpgrade` (L8) | `drift` (SQLite) behind a `LocalStore` interface, generic JSON row table plus a sync queue | Drift is also SQLite, adds streams (`watch`) so screens update live, and works on tests with an in-memory store. One generic table let one sync engine serve all 8 tables. | `sqflite` works too but has no streams: every screen would need `setState` + reload (L8 s31) or a manual stream controller. Typed per-table columns would allow SQL `WHERE` and indexes (L8 s23) but need one migration per table and a sync adapter per table. |
| **Storage of receipt photos** | `firebase_storage` `putFile`, rule `request.auth != null` (L7 s24, s53) | Supabase Storage, private `receipts` bucket, files in `<user id>/<file>`, three policies (read / upload / delete own) | Stricter than L7: the lecture rule lets any signed-in user read every file; ours limits each user to their own folder. The row stores the path, not a public link. Photos wait on the phone until the upload works (offline-first). | Firebase Storage needs the paid plan now (L7 s24). With Firebase, store the download URL and write a per-user rule. |
| **State: legacy classes** | `StateNotifier` in L6 s21-22, then marked legacy in Riverpod 3.0 (L6 s23) | `flutter_riverpod 2.6.1`: `StateProvider` (3), `Notifier` (2), `AsyncNotifier` (1), `StreamProvider` (12) | The pinned stack (go_router 14, drift) was built against 2.x. `StateProvider` is the lecture's "legacy" class in 3.0 but is correct in 2.6.1. | On 3.0, import `flutter_riverpod/legacy.dart` or rewrite those 3 providers as `Notifier`. |
| **Navigation** | `Navigator.push` / `pop` (L4 s30-33) | `go_router`: path routes, `StatefulShellRoute` bottom tabs, login redirect, deep link for Google sign-in | Declarative routes, one place for all paths (`routes.dart`), auth redirect, and the OAuth callback `io.fintrack.app://login-callback` is a deep link. `Navigator.pop` is still used to close dialogs (16 files). | Plain `Navigator` would need manual guards on every screen and cannot receive the OAuth deep link cleanly. |
| **Receipt reading (OCR)** | Cloud AI over HTTP: OpenAI API key, `http`, JSON (L5 s13-28, s61 "image captioning") | `google_mlkit_text_recognition`, on the phone, plus our own parser | The receipt shows what the student spends, so it stays on the device; works offline (the app is offline-first); free; no API key to leak (L5 s55 warns the `.env` ships in the app). Trade-off: Latin script only, so Arabic words are not read (digits and dates still are), and the user always confirms. | A cloud vision API reads Arabic but needs internet, costs per call, and the key must sit behind an Edge Function (L5 s55 note), plus user consent for sending photos. |
| **Auto-categorisation** | Calling an LLM API (L5) | Own Naive Bayes, trained per user in a Supabase Edge Function, scored on the phone, with keyword rules as fallback | Tiny, explainable, learns from the user's own corrections, works offline, free, and no text leaves the account. | An LLM would handle new words better but costs money per call, needs internet and a hidden key. |
| **Unique IDs** | `uuid` package (L4 s20-23) | 12-line `uuidV4()` using `Random.secure()` | Same v4 standard. Rows must get an id on the phone while offline; this avoids one dependency. | Swap in the `uuid` package: change one file (`core/utils/uuid.dart`). |
| **HTTP and JSON** | `http` + `jsonDecode` (L5 s8-12) | No direct `http` use: `supabase_flutter` does the REST calls; the Edge Function is called through the Supabase client | Fewer places to forget error codes (401, 429, 500, L5 s61). | Use `http` plus `jsonEncode` for calls to the Edge Function. |
| **Responsive layout** | `MediaQuery.orientationOf` and `LayoutBuilder`: Column in portrait, Row in landscape (L7 s12-15) | `LayoutBuilder` in budgets and the donut chart, `MediaQuery.viewInsetsOf` for the keyboard; no separate landscape layouts | Phone app used in portrait. Probe result: 18 screens show no overflow at 800x360 landscape; one overflow at 320 px / 160% text (home card) was fixed. | A landscape Row layout for home and wallets would match L7 s15 exactly. Not built. |
| **Beyond the lectures** | none | `fl_chart` (charts), `pdf` + `share_plus` (export), `flutter_local_notifications` + `timezone` (reminders), `shared_preferences` (saved settings), `intl` + ARB files (Arabic RTL and English) | Each is the standard pub.dev package for its job and is wrapped behind our own class, so a swap touches one file. | See `02-defense-qa.md`. |

## C. Lecture topics we did not use, and why that is fine

| Topic | Lecture | Why not used |
| --- | --- | --- |
| Google Maps, location, geocoding, geofencing | L6 (s35-47) | No place-based feature in a finance app. Camera and gallery from the same lecture are used. |
| Text to speech, chat UI, image generation | L5 | Not part of the feature list. |
| Firebase Analytics | L7 (s17) | Privacy of financial data; not needed. |
| Stack, GridView, Drawer, InkWell | L1, L4 | Not needed by the screens; the shell uses a bottom `NavigationBar`. |

## D. The three lecture rules the project must still show

1. **State lives outside widgets** (L6 s16): AddTransaction must update Home without constructor passing. This is exactly what the providers do.
2. **Transactions are all-or-nothing** (L8 s21-22). The sync write is atomic per row; the wallet-plus-transaction pair is not yet. See overview, limit 3.
3. **Never ship a secret key** (L5 s55, s61): only the public Supabase key is in `.env`; per-user safety comes from Row Level Security (all 17 tables) and the storage policies.

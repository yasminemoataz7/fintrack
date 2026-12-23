# Decision log

One row per decision. The owner fills in the last two columns and sends the file back. A decision with no reason is not finished: the reason is the defense answer.

| ID | Decision | Owner | Options | Recommended | Chosen | Reason |
| --- | --- | --- | --- | --- | --- | --- |
| M1-D1 | Wallet balance conflicts | M1 (with M2) | derive / recompute after sync / document | derive | | |
| M1-D2 | Local database shape | M1 | keep JSON table / typed transactions table | keep | | |
| M1-D3 | `USE_MOCKS` default in `.env.example` | M1 | true / false | true | | |
| M1-D4 | Flutter version | M1 | keep 3.38.7 / upgrade | keep | | |
| M1-D5 | Riverpod version | M1 | stay 2.6.1 / go to 3.0 | stay | | |
| M1-D6 | Debug screens | M1 | debug-only routes / delete | debug-only | | |
| M1-D7 | `mocktail` | M1 | remove / use | remove | | |
| M1-D8 | Generated l10n files | M1 + M4 | untrack / `eol=lf` | `eol=lf` | | |
| M2-D2 | Transaction details screen | M2 | build / change plan | change plan | | |
| M2-D3 | View saved receipt | M2 | signed URL / stored only | follows D2 | | |
| M2-D4 | Landscape: home, wallets | M2 | build / record | record | | |
| M3-D1 | Theme font | M3 | add Poppins / remove | remove | | |
| M3-D2 | Local or push notifications | M3 | local / push | local | | |
| M3-D3 | Figma claim | M3 | link / delete | | | |
| M3-D4 | Landscape: budgets, goals | M3 | build / record | record | | |
| M3-D5 | "Upcoming" recurring rules in safe-to-spend | M3 (with M2) | write down paused / overdue handling | | | |
<<<<<<< HEAD
| M4-D1 | Groups without internet | M4 | online-only with message / local read copy | online-only | online-only with message | Shared balances must be the same for every member; an old copy could show wrong debts. |
| M4-D2 | Generated l10n files | M4 + M1 | untrack / `eol=lf` | `eol=lf` | `eol=lf` | One line in `.gitattributes` stops the false changes on Windows. |
| M4-D3 | Landscape: groups, profile | M4 | build / record | record | record | Portrait use intended, checked for overflow at 800x360 and at 320 px with 160% text. |
| M4-D4 | Where the course comparison goes | M4 | report only / report + manual | | report only | The comparison is for examiners; the manual is for app users. |
| M5-D1 | `csv` package | M5 | hand-written / add package | hand-written | | |
| M5-D2 | Forecast name | M5 | statistical forecasting / AI feature | statistical | | |
| M5-D3 | `selectedReportMonthProvider` | M5 | `StateProvider` / `Notifier` | keep | | |
| M5-D4 | Landscape: reports | M5 | build / record | record | | |
=======
| M4-D1 | Groups without internet | M4 | online-only with message / local read copy | online-only | | |
| M4-D2 | Generated l10n files | M4 + M1 | untrack / `eol=lf` | `eol=lf` | | |
| M4-D3 | Landscape: groups, profile | M4 | build / record | record | | |
| M4-D4 | Where the course comparison goes | M4 | report only / report + manual | | | |
| M5-D1 | `csv` package | M5 | hand-written / add package | hand-written | hand-written | Already written and tested (BOM, CRLF, RFC 4180 quoting, formula protection, fixed number format); no extra dependency. `csv` removed from README and the pubspec comment. |
| M5-D2 | Forecast name | M5 | statistical forecasting / AI feature | statistical | statistical | It is a 14-day moving average and a mean + 2 SD rule, not a trained model. Honest name; little data, no training, offline, every number explainable. |
| M5-D3 | `selectedReportMonthProvider` | M5 | `StateProvider` / `Notifier` | keep | keep | Correct on Riverpod 2.6.1, which the project uses. Moving only one of the three `StateProvider`s would mix styles; switch all three together if M1 moves to Riverpod 3.0 (M1-D5). |
| M5-D4 | Landscape: reports | M5 | build / record | record | record | Portrait use intended. No overflow at 800x360. At 320x568 with 160% text the new test found two chart legends overflowing; they now wrap, and `reports_small_screen_test.dart` keeps it checked in English and Arabic. |
>>>>>>> 1077de322b75b8b66a75a250ad511e8dd8a0e336

| M1-U1 | Email confirmation link goes to localhost | M1 | add `emailRedirectTo` + Site URL / turn off confirmation | add `emailRedirectTo` | | |
| M1-U2 | Onboarding allowance is invisible and the wallet starts empty | M1 (with M2, M3) | add to wallet now / monthly Allowance rule / explain only | monthly rule | | |
| M3-U1 | Numbers in a different font | M3 | Arabic fallback only in Arabic / explicit Latin font / leave | Arabic only in Arabic | | |
| M3-U2 | Button style consistency | M3 | one primary style / document the difference | one style | | |
| M3-U3 | Safe-to-spend explanation and double counting | M3 (with M1, M2) | explain on card / info button / both | both | | |
| M2-U1 | Category shown twice in a row | M2 | date only / leave | date only | | |
| M2-U2 | "+" on income | M2 | add / leave | add | | |
| M2-U3 | Recurring and transfer use the same icon | M2 | different icon / leave | different | | |
| M2-U4 | Wallet amount size | M2 | larger with shrink-to-fit / leave | larger | | |
| M2-U5 | Adjust balance | M2 | build / leave | build | | |
| M2-U6 | Allowance line on Home | M2 (with M1, M3) | add / leave | add after M1-U2 | | |
| M2-U7 | Balance corrections count as income/spending | M2 (with M1, M3, M5) | leave category fallback / `is_adjustment` flag | flag if all accept | | |
| M2-U8 | Opening balances and transfers leave no feed row | M2 (with M1, M3, M5) | explain on Home / opening-balance row via flag / show transfers | opening row via the M2-U7 flag | | |
| M4-U1 | Walk-through of groups, profile, settings | M4 | report findings | | | |
| M5-U1 | Walk-through of Reports and export | M5 | report findings | | | |

Rules: M1-D5 and M1-D1 change other members' work, so M1 announces the choice to the team before anyone edits. Every "record" choice means one sentence in the report: portrait use intended, checked for overflow at 800x360 and at 320 px with 160% text.

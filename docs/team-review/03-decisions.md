# Decision log

One row per decision. The owner fills in the last two columns and sends the file back. A decision with no reason is not finished: the reason is the defense answer.

| ID | Decision | Owner | Options | Recommended | Chosen | Reason |
| --- | --- | --- | --- | --- | --- | --- |
| M1-D1 | Wallet balance conflicts | M1 (with M2) | derive / recompute after sync / document | derive | document as a known limit (M1 proposed, M2 confirmed 2026-12-24) | Two phones editing one wallet offline is rare for one student; a derived balance would change the wallet model right before the demo. |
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
| M3-D1 | Theme font | M3 | add Poppins / remove | remove | remove (B) | Poppins was never in the repo. The app uses the platform font, with Noto Naskh for Arabic. Already done in the code. |
| M3-D2 | Local or push notifications | M3 | local / push | local | local (A) | Works offline and needs no server, tokens or Firebase Messaging. Push would only be needed for messages sent by a server. |
| M3-D3 | Figma claim | M3 | link / delete | | delete | There is no Figma link to share, so the claim is removed from the README. |
| M3-D4 | Landscape: budgets, goals | M3 | build / record | record | record | Portrait use is intended. Nothing overflows at 800x360, in English or Arabic (tested). |
| M3-D5 | "Upcoming" recurring rules in safe-to-spend | M3 (with M2) | write down paused / overdue handling | | paused: not counted; overdue: counted once per missed date | A paused bill will not be paid; a missed one still has to be. The code already did this; explained in `docs/m3-planning.md`. |
| M4-D1 | Groups without internet | M4 | online-only with message / local read copy | online-only | online-only with message | Shared balances must be the same for every member; an old copy could show wrong debts. |
| M4-D2 | Generated l10n files | M4 + M1 | untrack / `eol=lf` | `eol=lf` | `eol=lf` | One line in `.gitattributes` stops the false changes on Windows. |
| M4-D3 | Landscape: groups, profile | M4 | build / record | record | record | Portrait use intended, checked for overflow at 800x360 and at 320 px with 160% text. |
| M4-D4 | Where the course comparison goes | M4 | report only / report + manual | | report only | The comparison is for examiners; the manual is for app users. |
| M5-D1 | `csv` package | M5 | hand-written / add package | hand-written | hand-written | Already written and tested (BOM, CRLF, RFC 4180 quoting, formula protection, fixed number format); no extra dependency. `csv` removed from README and the pubspec comment. |
| M5-D2 | Forecast name | M5 | statistical forecasting / AI feature | statistical | statistical | It is a 14-day moving average and a mean + 2 SD rule, not a trained model. Honest name; little data, no training, offline, every number explainable. |
| M5-D3 | `selectedReportMonthProvider` | M5 | `StateProvider` / `Notifier` | keep | keep | Correct on Riverpod 2.6.1, which the project uses. Moving only one of the three `StateProvider`s would mix styles; switch all three together if M1 moves to Riverpod 3.0 (M1-D5). |
| M5-D4 | Landscape: reports | M5 | build / record | record | record | Portrait use intended. No overflow at 800x360. At 320x568 with 160% text the new test found two chart legends overflowing; they now wrap, and `reports_small_screen_test.dart` keeps it checked in English and Arabic. |
| M1-U1 | Email confirmation link goes to localhost | M1 | add `emailRedirectTo` + Site URL / turn off confirmation | add `emailRedirectTo` | | |
| M1-U2 | Onboarding allowance is invisible and the wallet starts empty | M1 (with M2, M3) | add to wallet now / monthly Allowance rule / explain only | monthly rule | | |
| M3-U1 | Numbers in a different font | M3 | Arabic fallback only in Arabic / explicit Latin font / leave | Arabic only in Arabic | Arabic font only in Arabic (A) | Cause confirmed: the Arabic font has digits but no Latin letters, so digits came from it. Test: `app_theme_test.dart`. |
| M3-U2 | Button style consistency | M3 | one primary style / document the difference | one style | one style: black, white in dark mode | Black was already the theme default. The floating buttons now use it too, on every screen. |
| M3-U3 | Safe-to-spend explanation and double counting | M3 (with M1, M2) | explain on card / info button / both | both | explain on the card | One line says what the number is and that it is not the wallet balance. No double counting: income in the default "Allowance" category is never added. |
| M3-U4 | Skip adjustments in budgets and alerts (M3's part of M2-U7 and M2-U8) | M3 | accept / decline | | accept both | A correction or an opening balance is neither income nor spending. Built after M1's migration and M2's `isAdjustment` field land. |
| M2-U1 | Category shown twice in a row | M2 | date only / leave | date only | | |
| M2-U2 | "+" on income | M2 | add / leave | add | | |
| M2-U3 | Recurring and transfer use the same icon | M2 | different icon / leave | different | | |
| M2-U4 | Wallet amount size | M2 | larger with shrink-to-fit / leave | larger | | |
| M2-U5 | Adjust balance | M2 | build / leave | build | | |
| M2-U6 | Allowance line on Home | M2 (with M1, M3) | add / leave | add after M1-U2 | | |
| M4-U1 | Walk-through of groups, profile, settings | M4 | report findings | | done 2026-12-23 | Findings are M4-U2 to M4-U10 in `m4-rawan.md`. |
| M4-U2 | Edit profile does not close after saving | M4 | fix / leave | fix now | fixed | It looked as if the change was lost, and a second Save wrote the old value back. |
| M4-U3 | Signing out offline can lose changes | M4 (with M1) | warn first / leave | warn first | fixed: warn first | Signing out wiped changes that were not uploaded. Now the app warns, with "Stay signed in" and "Sign out anyway". Tests in `sign_out_test.dart`. No change to the sync code; tell M1. |
| M4-U4 | Group payments do not reach the wallet | M4 (with M2) | explain / optional wallet entry / leave | explain | A: explain | A short note in Add expense and in the payment sheet is honest and small. Option B needs M2's wallet code, so it is left out. |
| M4-U5 | Default categories in English in Arabic mode | M4 (with M2) | translate / leave | translate | translate (categories manager done) | Names are translated when shown; the database is unchanged. M2, M3 and M5 can use `categoryLabel()` on their own screens, which still show English names. |
| M4-U6 | "You" in group sentences | M4 | separate texts / leave | separate texts | separate texts | "pays You" and "لـ أنت" were wrong grammar. |
| M4-U7 | Correcting mistakes in groups | M4 | three small fixes / leave | three small fixes | three small fixes | Details show payer and date, a payment can be deleted by the two people in it, and deleting a group mentions open debts. Editing an expense is declined (known limit): delete it and add it again. |
| M4-U8 | Messages cover the main button | M4 | floating messages / leave | floating | floating messages | The "Add expense" button stays usable, and saving an expense now shows "Expense added". |
| M4-U9 | Small inconsistencies in groups | M4 | fix / leave | fix | fix | Labels above the fields, EGP on the payment field, the same avatar letter everywhere, and a new group suggests adding friends first. |
| M4-U10 | Arabic digits, icon names for screen readers | M4 (with M3) | fix / leave | fix | fix: 0-9 in dates | Amounts already use 0-9. Set once in `main.dart`, so it changes Arabic dates in the whole app; tell M3. Category icons have names for screen readers. |
| M2-U7 | Balance corrections count as income/spending | M2 (with M1, M3, M5) | leave category fallback / `is_adjustment` flag | flag if all accept | | |
| M2-U8 | Opening balances and transfers leave no feed row | M2 (with M1, M3, M5) | explain on Home / opening-balance row via flag / show transfers | opening row via the M2-U7 flag | | |
| M5-U1 | Walk-through of Reports and export | M5 | report findings | | done 2026-12-24: fixed U1a-U1c, declined U1d-U1f | Fixed: Arabic category names (M4's `categoryLabel()`), donut colours that repeated, the daily chart's axis title. Declined: the double category list (the legend is the donut's colour key), rent flagged as unusual (needs M2's recurring rules), left-to-right charts in Arabic (numbers and time read that way). Details in `m5-bodz.md`. |
| M5-U2 | Skip adjustments in Reports (M5's part of M2-U7) | M5 | accept / decline | | accept | A correction is neither income nor spending. Built after M1's migration and M2's `isAdjustment` field land: one filter in `reportTransactionsProvider`, plus tests. |

Rules: M1-D5 and M1-D1 change other members' work, so M1 announces the choice to the team before anyone edits. Every "record" choice means one sentence in the report: portrait use intended, checked for overflow at 800x360 and at 320 px with 160% text.

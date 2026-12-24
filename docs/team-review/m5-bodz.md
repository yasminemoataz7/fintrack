# Review brief for M5 (Bodz): reports, charts, forecast, export

Scope reviewed: `features/reports`, `docs/member5-reports.md`, the 21 report test
files, and the export packages in `pubspec.yaml`.

## What is good (keep it)

- The best-documented module: `docs/member5-reports.md` explains the formulas, the one shared database stream, how to run the tests, and the limits.
- Pure Dart logic (`AnalyticsService`, `SpendingForecast`, `AnomalyDetector`) with the clock passed in, so tests pin the date.
- Money is summed in integer piastres, never floats.
- 21 test files including database integration, CSV and PDF export, and performance; the PDF uses a bundled Arabic font.
- Reads M2's `TransactionRepository.watchAll()` through one shared provider, as the contract intends.

## Findings

1. **Unused or missing packages (low).** The plan, README and the `pubspec.yaml` comment list `csv`, but the package is not in `pubspec.yaml`; the CSV is built by hand in `report_csv_builder.dart`. Either say that (and why: no dependency, exact control of escaping and the number format) or remove `csv` from the docs. `mocktail` is a dev dependency used by no test; ask M1 to remove it or use it.
2. **`StateProvider` (defense).** `selectedReportMonthProvider` (`report_providers.dart:14`) is a `StateProvider`. Correct on Riverpod 2.6.1; Lecture 6 slide 23 calls it legacy in 3.0. Know the answer, or move it to a `Notifier`.
3. **Forecast is statistics, not machine learning (defense).** The plan counts forecasting as an AI feature. It is a 14-day moving average plus a standard-deviation rule for unusual days. That is fine and honest, but the report should call it "statistical forecasting" and explain why it beats a trained model here: a student has little data, the method needs no training, works offline, and every number can be explained. Lecture 5 covers calling AI APIs, which this feature deliberately does not do.
4. **Performance claim wording.** The doc says visiting three months used to open 8 streams and now opens 1 (87.5% fewer). The doc already says this counts subscriptions, not speed; keep that sentence in the slides and the demo.
5. **Small-screen check passed.** The Reports tab had no overflow at 800x360 landscape or at 320 px wide with 160% text in the probe run. Add one widget test that keeps it that way (`tester.platformDispatcher.textScaleFactorTestValue = 1.6` with a 320x568 view).
6. **Demo duties.** The demo video and slides need real data: use `tool/seed_data.dart` (about 90 days of transactions) on a test account, not the few mock rows. Run it against the real Supabase project once, and open the project the day before the demo (free projects pause).

## Task brief (paste as is)

> You own reports, charts, forecast, anomaly detection and export in FinTrack. Do not change `TransactionRepository` or other members' files.
>
> 1. **Packages.** Make the docs and `pubspec.yaml` agree: remove `csv` from the README table and the pubspec comment (the CSV is built by hand), and add one sentence in `docs/member5-reports.md` on why. Tell M1 that `mocktail` is unused.
> 2. **Small screens.** Add `test/features/reports/reports_small_screen_test.dart`: pump the Reports screen with the existing test app at 320x568 and text scale 1.6, in English and Arabic, and expect no exception.
> 3. **Forecast wording.** In `docs/member5-reports.md`, the report and the slides, call the feature "statistical forecasting (moving average and standard deviation)". Add a short "Why not machine learning" paragraph with the reasons above.
> 4. **Optional.** Replace `selectedReportMonthProvider`'s `StateProvider` with a `Notifier`, keeping the same public name and test behaviour.
> 5. **Demo data.** Run `fvm dart run tool/seed_data.dart <test-account-email>` against the real project, check the Reports tab on a phone, and note the steps in `docs/member5-reports.md`.
>
> Done means: analyze and tests pass, changes are in a PR into `develop`, and you can answer the reports and forecast questions in `02-defense-qa.md` (add three of your own).

## Decisions you must make (fill in and send back)

Each decision has an owner (you) and a deadline. Write the choice and the reason; the reason is what you will say in the defense.

**D1. The `csv` package.**
- A. Keep the hand-written CSV builder and delete `csv` from the README and the pubspec comment.
- B. Add the `csv` package and use it in `report_csv_builder.dart`.
- Recommendation: A (already written and tested; say why). Decision: **A**  Reason: the hand-written builder is already tested for the byte order mark, CRLF, RFC 4180 quoting, formula protection and a fixed number format; a package would add a dependency and still need our own escaping and number rules.  Decided: 2026-12-17

**D2. Name of the forecast feature.** Call it "statistical forecasting" in the report and slides, or keep it under "AI features" with an explanation. Recommendation: statistical forecasting. Decision: **statistical forecasting (moving average and standard deviation)**  Reason: that is exactly what it is; with a student's few weeks of data it needs no training, runs offline and every number can be checked by hand (see "Why not machine learning" in `docs/member5-reports.md`).  Decided: 2026-12-17

**D3. `selectedReportMonthProvider`.** Keep `StateProvider` (correct on Riverpod 2.6.1) or move it to a `Notifier`. Recommendation: keep unless M1 chooses Riverpod 3.0. Decision: **keep `StateProvider`**  Reason: correct on Riverpod 2.6.1; theme and language use it too, so all three should move together if M1 picks 3.0 (M1-D5).  Decided: 2026-12-17

**D4. Landscape for the Reports tab.** Build a landscape layout (charts side by side) or record that portrait use is intended (no overflow was found). Recommendation: record it. Decision: **record**  Reason: a phone budgeting app used in portrait; no overflow at 800x360. The new small-screen test found that two chart legends overflowed at 320x568 with 160% text; they now wrap, and the test guards it.  Decided: 2026-12-17

## UI/UX walk-through (2026-12-23): please do the same test

The emulator test so far covered Home, Wallets and Budgets, not Reports. Run the app, open Reports on a test account with the seed data, and check: are the numbers readable, do the charts make sense without explanation, is the forecast understandable to a student, does export work and share correctly. Write down anything slow, unclear or inconsistent, in the form: problem, where, proposed fix, your decision.

**M5-U1. Walk-through findings and decisions.** Done 2026-12-24 on the 90-day demo data (`demoTransactions`), December and November, English and Arabic, light and dark, at 390x844. Numbers are readable, the forecast card says where its estimate comes from ("based on an average of EGP 117.50 a day over the last 14 days") and that it is not a guarantee, and every unusual day explains itself.

| # | Problem | Where | Proposed fix | Decision |
| --- | --- | --- | --- | --- |
| U1a | In Arabic, default categories are in English ("Groceries" next to Arabic text) | donut legend, spending breakdown, top category, unusual days, PDF and CSV | use M4's `categoryLabel()` (M4-U5) | **fixed**; test `reports_category_labels_test.dart` |
| U1b | Two pairs of categories share a colour (Rent & Housing and Transport both pink, Entertainment and Subscriptions both teal), so the donut cannot be read | donut chart | inside one chart, a colour that is already taken moves to the next free one | **fixed**; tests in `chart_colors_test.dart` |
| U1c | The "Day" axis title sits under the legends, so it looks like part of the legend | daily spending chart | put it right under the day numbers | **fixed** |
| U1d | The category list appears twice: as the donut legend and again as "Spending breakdown" | Reports, middle | drop one of them | **declined**: the legend is the only colour key for the donut, the breakdown adds icons and bars; removing either loses information, and it is late to redesign before the defense |
| U1e | Rent on the 2nd is flagged as an unusual day every month | unusual days | skip planned bills (recurring rules) | **declined for now**: already a known limit in `docs/member5-reports.md`; needs M2's recurring rules in the detector |
| U1f | In Arabic the charts still run left to right (day 1 on the left) | daily and monthly charts | mirror the axis | **declined**: time axes and numbers are read left to right in Arabic too |
| U1g | Share sheet not tried | export | try PDF and CSV on a real phone | **open**: needs a phone; automated tests cover the files |

Decision: fix U1a, U1b, U1c; decline U1d, U1e, U1f.  Reason: the three fixes are small, local to Reports and tested; the others are either a redesign or need another member's code.  Decided: 2026-12-24

## Brief for M2-U7: skip adjustments in reports, forecast and export

**Context.** M2 added an "Adjust balance" button to the wallet sheet. It records the difference between the stored balance and the real one as a normal transaction, so the wallet balance and the history agree. Today that correction is saved under the category "Other income" or "Other", so it counts as income or spending in budgets and reports. It is neither. The proposal (decision M2-U7) is a flag on the transaction, `is_adjustment`, that every spending/income calculation skips. The wallet balance still includes it.

**Nothing below is built yet.** It only goes ahead if M1, M3 and M5 all accept it. If you decline, say so in the decision log; M2 keeps the category fallback and documents it as a known limit.

**Your part** (after M1's migration and M2's model change land)
1. In the report calculations (totals, category breakdown, trends, comparisons) and the forecast, ignore transactions where `isAdjustment` is true. Do this once where the data is loaded, not in every chart.
2. In the CSV and PDF export, leave adjustments out of the income and expense totals. Either omit them or list them in a separate "Balance corrections" line.
3. Add tests: with one adjustment in the data, the totals, charts, forecast and export totals equal the same data without it.

**Done when:** a correction changes no report number, forecast or export total.

- Decision: **accept** (M5 will do its part once M1's migration and M2's `isAdjustment` field are merged)  Reason: a balance correction is neither income nor spending, so counting it makes the totals, the forecast and the unusual days wrong. Filtering once in `reportTransactionsProvider` means one line for every Reports feature, and the export reads the same data. Nothing is built yet because the field does not exist on `develop`.  Decided: 2026-12-24

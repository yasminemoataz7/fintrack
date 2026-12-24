# Reports, forecast, unusual days and export (Member 5)

This page explains the Reports tab: what it shows, how it is built, the
formulas behind the forecast and the unusual-day check, how to run and
test it, and its known limits.

## What the Reports tab does

| Feature | Where |
| --- | --- |
| Monthly summary: income, expenses, net, savings rate, count, average expense, top category | `ui/widgets/financial_summary.dart`, `report_statistics.dart` |
| Spending breakdown by category | `ui/widgets/category_spending_list.dart` |
| Charts: category donut, daily spending line, 6-month income vs expenses bars | `ui/charts/` |
| Month navigation (future months disabled) | `ui/widgets/report_month_selector.dart` |
| Statistical forecasting (moving average and standard deviation) of this month's and next month's spending, with budget comparison | `logic/spending_forecast.dart`, `ui/widgets/spending_forecast_card.dart` |
| Unusual spending days, also shown as red dots on the daily chart | `logic/anomaly_detector.dart`, `ui/widgets/unusual_spending_card.dart` |
| Export the selected month as PDF or CSV, then share | `export/`, `ui/widgets/export_report_button.dart` |

All paths are under `lib/features/reports/`. Everything works in English
and Arabic (right to left), in light and dark mode, and offline.
Default categories are shown in the app language with M4's
`categoryLabel()` (on screen and in the PDF and CSV); a user's own
categories stay as typed. In the donut, each category keeps its usual
colour unless another slice already has it, then it takes the next free
colour (`ReportChartColors.forCategories`), so no two slices look alike.

## Architecture

```
ReportsScreen and widgets (ui/)
        │  watch
Riverpod providers (logic/*_providers.dart)
        │  one shared stream: reportTransactionsProvider → watchAll()
TransactionRepository (M2)
        │
Local SQLite through Drift (M1 SyncedTable)  ⇄  SyncService  ⇄  Supabase (RLS)
```

- **One database stream for the whole tab.** `reportTransactionsProvider`
  watches all transactions once. `reportTransactionsByMonthProvider` groups
  them by local month, and every feature reuses that: the monthly report,
  the 6-month chart, the forecast and the unusual days. Measured in
  `report_performance_test.dart`: visiting three months used to open 8
  month streams; now it opens 1 (87.5% fewer stream subscriptions). This is
  a count of subscriptions, not a speed benchmark.
- **Pure Dart logic.** `AnalyticsService`, `SpendingForecast` and
  `AnomalyDetector` have no Flutter, storage or clock inside. The clock is
  passed in (`forecastClockProvider`), so tests pin the date.
- **Exact money.** All sums are integer piasters (100 piasters = 1 EGP) and
  converted to pounds only for display.
- **Auto-dispose providers**, so streams close when nothing listens.

## Spending forecast (statistical forecasting)

The forecast and the unusual-day check are **statistical forecasting
(moving average and standard deviation)**. No machine-learning model is
trained or called.

`SpendingForecast.forMonth(month, transactions, asOf, budgetLimit?, categoryId?)`
is the public contract, also offered to M3 for the budget screen.

**This month** (moving average of daily spending):

```
projected = spent so far this month
          + average daily spending over the last 14 complete days
            × days left in the month after today
```

- Today is not a complete day: it counts in "spent so far" but not in the
  average.
- The 14-day window may reach into last month, so the estimate is steady
  on the 1st of the month.
- Days before the first recorded transaction are unknown, not zero. With
  fewer than 7 complete days of history the card says "not enough data".
- With an overall budget for the month (from M3's budgets), the card shows
  "X over budget" or "X under budget".

**Next month:** the average of the last 3 complete months, needing at least
2. The current, unfinished month is never used.

### Why not machine learning

The project plan lists forecasting under AI features. We chose statistics
on purpose, and say so plainly:

- **Little data.** A student has a few weeks or months of transactions. A
  trained model needs far more history than that to beat an average, and a
  trend line (regression) can run away to negative or huge totals.
- **No training.** A moving average and a standard deviation work from the
  first week. There is no model to train, store, version or retrain.
- **Offline and private.** Everything runs on the phone from the local
  database. No transaction leaves the device, no API key is needed, and it
  costs nothing per call. (Lecture 5 covers calling AI APIs over HTTP; this
  feature deliberately does not.)
- **Every number can be explained.** The card's total can be checked by
  hand with the one-line formula above, and each unusual day shows how
  many times the usual amount it is.

## Unusual spending days

`AnomalyDetector.forMonth(month, transactions, asOf)`

```
a day is unusual when  spending(day) > mean + 2 × standard deviation
```

- The mean and the sample standard deviation (n − 1) come from the **30
  days before** that day. The day itself is not in its own baseline.
- Days with no spending count as 0.
- A day is checked only when it has 30 days of recorded history before it.
- Each flagged day shows its amount, how many times the usual daily amount
  it is, and that day's categories. The wording says "unusual", not
  "wrong". Phone alerts are left to M3 (notifications).

## Export (PDF and CSV)

The export icon in the Reports app bar opens a menu: **Export PDF** or
**Export CSV**. It exports the month on screen, saves the file to the app's
temporary folder, and opens the phone's share sheet. Nothing leaves the
phone unless the user picks an app there. Both files use the app's current
language.

- **Contents:** summary, spending breakdown, and every transaction of the
  month (date, type, category, wallet, amount). Notes and receipts are left
  out because they can be personal. Totals and rows come from one snapshot,
  so they always agree.
- **File names:** `fintrack-report-YYYY-MM.pdf` / `.csv`.
- **PDF:** A4, multi-page with page numbers. Arabic uses the bundled
  Noto Naskh Arabic font (SIL Open Font License, in `assets/fonts/`) and a
  right-to-left layout. Latin names inside Arabic text, and Arabic names in
  an English report, are laid out in their own direction.
- **CSV:** UTF-8 with a byte order mark (so Excel shows Arabic), CRLF line
  ends, RFC 4180 quoting. Numbers stay machine-readable in both languages:
  amounts like `1500.50`, percentages like `27.3`, dates like `2026-11-03`.
  Expenses are negative, so the amount column sums to the net. Text that a
  spreadsheet could run as a formula (starting with `= + - @`) gets a
  leading `'`.

Packages: `pdf`, `share_plus` (and `image` kept below 4.11.0, which does
not compile with the `archive` version `pdf` allows). There is no `csv`
package: the CSV is built by hand in `export/report_csv_builder.dart`
because it is about 150 lines, adds no dependency, and gives exact control
over the byte order mark, quoting, formula protection and the number
format, all of which are covered by `report_csv_export_test.dart`.

## Demo data

The team seed script (by M2) fills one account with about 90 days of
realistic student spending in EGP:

```
dart run tool/seed_data.dart <demo account email>
```

It writes `build/seed_demo.sql`. Paste it into Supabase → SQL Editor and
run it. It looks the account up by email, adds three wallets named
"Demo …", and does nothing if they already exist, so running it twice is
safe. Use a dedicated demo account, never a real user's.

The data includes two planned expensive days: "New shoes" (EGP 1,200, 50
days ago) and "Dentist" (EGP 900, 17 days ago).
`test/features/reports/demo_data_reports_test.dart` checks what the demo
shows. With the data generated on 15 Dec 2026:

| Feature | Expected |
| --- | --- |
| December forecast | EGP 3,030 spent so far, about EGP 6,493 by month end |
| January forecast | about EGP 6,648 (average of October and November) |
| Unusual days | 26 Oct (shoes), 28 Nov (dentist), and the rent days on 2 Nov and 2 Dec |
| September | "not enough data yet" (less than 30 days of history) |

The numbers shift with the date you run the script, but the same features
always show.

### Before recording the demo or the slides

1. Create a test account in the app (never a real user's account) and sign
   in once, so the account exists in Supabase.
2. Run `fvm dart run tool/seed_data.dart <test-account-email>` (or
   `dart run …` without fvm) and run the generated `build/seed_demo.sql`
   in the real project's Supabase SQL Editor.
3. On a phone, sign in with the test account, wait for sync, and open
   Reports. Check this month's forecast card, last month's unusual days
   (red dots), the 6-month bars and both exports.
4. Open the Supabase project the day before the demo: free projects pause
   after a week without activity and take a few minutes to wake up.

## Running and testing

```
flutter pub get
flutter run                     # USE_MOCKS=true in .env for fake data
flutter analyze
flutter test test/features/reports
flutter test                    # whole project
```

Reports tests: 193 in `test/features/reports/` (unit, widget, real SQLite
integration and performance). They cover totals and precision, month and
year edges, empty, loading and error states, Arabic and dark mode, the
forecast and unusual-day formulas with known answers, the PDF in both
languages, CSV quoting and formula protection, and the export menu.

## Known limits

- **Portrait is the intended layout.** There is no separate landscape
  layout. The tab was checked for overflow at 800x360 landscape and at
  320x568 with 160% text. The small-screen test found two chart legends
  (daily line, 6-month bars) running off the card; they now wrap onto a
  second line. `reports_small_screen_test.dart` keeps this checked in
  English and Arabic.

- **Balance corrections count as spending or income** until M2-U7 lands.
  M5 accepted the `is_adjustment` flag; the filter goes in
  `reportTransactionsProvider` once the field exists.
- **Fixed bills look unusual.** Rent on the 2nd of each month is far above
  normal daily spending, so it is flagged. The check does not know which
  costs are planned.
- **The forecast assumes the recent pace continues.** A big one-off
  purchase raises the 14-day average for two weeks.
- **New accounts** need 7 days for the forecast, 2 full months for next
  month, and 30 days for unusual days.
- **One full-history stream** keeps all transactions in memory. That is
  fine for a student's history, but years of data could need paging.
- **Export** was tested with automated tests and rendered PDFs. The share
  sheet itself depends on the phone.

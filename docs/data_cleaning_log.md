# Data Cleaning Log

What was wrong in the two source files, how often it happened, and what `02_Silver_Layer.sql` and `03_Gold_Layer.sql` do about it. Bronze is never changed, so every decision here can be checked against the raw data.

**Rule followed:** fix what has one clear answer, flag what doesn't, and delete only exact copies.

Counts marked † come from the [scorecard output](../results/data_quality_scorecard.txt). The others were counted directly in the CSV files.

## Scorecard: before and after

| Metric | Website: Bronze | Website: Silver | App: Bronze | App: Silver |
|---|---|---|---|---|
| Total rows † | 50,500 | 50,000 | 27,000 | 27,000 |
| Duplicate rows † | 500 | 0 | 0 | 0 |
| Null rate, customer identifier † | 0.00% | 0.00% | 7.90% | 0.00% (labelled `Guest`) |
| Null rate, customer name † | 5.21% | 0.00% (labelled `Unknown`) | no column | no column |
| Null rate, shipping address † | 5.08% | 0.00% (labelled `Not Provided`) | no column | no column |
| Negative prices † | 1,024 | 1,014 (flagged) | 0 | 0 |
| Total mismatches † | 1,030 | 1,023 (flagged) | 549 | 549 (flagged) |
| Distinct status values † | 24 | 6 | 10 | 5 |
| Distinct date formats † | 5 | 1 | 3 | 1 |
| Distinct currency values, not counting blanks † | 9 | 3 | 9 | 3 |

Negative prices and mismatches fall slightly on the website only because some of those rows were duplicates. A null rate of zero means that blanks now carry a label, not that the missing value was found.

## Website orders

| Issue | What was found | Treatment |
|---|---|---|
| Duplicates | 500 exact copies † | Every business column must match before a row is removed. The same product can appear on two genuine lines of one order, so order and product alone are not enough |
| Dates | `YYYY-MM-DD`, `MM/DD/YYYY`, `DD-Mon-YYYY`, `DD.MM.YYYY`, `YYYY/MM/DD` | Converted to `DATE`. The original text is kept in `order_date_raw` |
| Emails | 24,230 spellings of 17,185 addresses | Lowercased and trimmed |
| Product codes | `PROD-001`, `prod-001`, `PROD001`, `P001` | Converted to `PROD-NNN` |
| Status | 24 spellings † | See the mapping below |
| Currency | `USD`, `usd`, `$` and similar, plus 1,531 blanks | Standardised to `USD`, `GBP`, `EUR`. Blanks filled from country |
| Negative prices | 1,014 lines after deduplication † | Kept with `is_negative_price = 1`, left out of revenue. The sign was not flipped, because nothing in the data proves it is a typing error |
| Total mismatch | 1,023 lines after deduplication † | Kept with `is_total_mismatch = 1`. Gold recalculates the total |

The brief describes the total check as quantity × unit price. On the website that would flag nearly every row, because the stated total also includes discount and delivery. The check used is:

`total_amount = quantity × unit_price − discount + shipping_cost`

## Mobile app transactions

| Issue | What was found | Treatment |
|---|---|---|
| Timestamps | ISO with `T`, plain date and time, Unix seconds (8,946 rows) | Converted to `DATETIME`. The original text is kept in `transaction_timestamp_raw` |
| Unix seconds one hour early | All 8,946 fall at 23:00 the day before. All other rows fall at 00:00 | One hour added |
| Emails | 2,134 blank † | Labelled `Guest`. Left out of customer analysis, kept in revenue |
| Product codes | `APP-001`, `APP_001`, `M001`, `MOB-PROD-001` | Converted to `PROD-NNN`, which matches the website codes |
| Categories | 30 spellings | Mapped to the website's 6 categories, for example Tech → Electronics |
| Status | 10 spellings of 6 codes | See the mapping below |
| Currency | Same problems as the website, 820 blanks † | Same treatment |
| Promo codes | Mixed case and stray `-`, `_`, `%` | Uppercased, symbols removed: 10 codes remain. 80.95% of rows have no code † |
| Devices | 7 spellings, including iPhone and iPad | Mapped to `iOS` and `Android` |
| Total mismatch | 549 rows † | Kept and flagged. Here the check is `gross_total = qty × price`, because the app keeps the delivery fee separate |

## Status mapping

| Standard value | Website labels | App codes |
|---|---|---|
| Completed | Completed, Complete, Success | not used |
| Delivered | Delivered | DLV |
| Shipped | Shipped, Dispatched, In Progress | SHIP |
| Pending | Pending | PEND, PROC |
| Cancelled | Cancelled, Canceled | CANC |
| Returned | Returned | RET |

Upper and lower case versions are included in each group.

## Revenue rules set in Gold

| Rule | Effect |
|---|---|
| Totals are recalculated from quantity, price, discount and delivery fee | Both channels use the same definition |
| 1 GBP = 1.35 USD, 1 USD = 0.85 EUR | Project assumption, not a market average |
| `is_net_sale = 0` for Cancelled and Returned | $2,176,402 left out of revenue |
| `is_negative_price = 1` | 1,014 lines left out of revenue and of the "orders placed" figure |

## Known issue that was not changed

In 9,987 of 33,794 website orders, lines of the same order carry different statuses. There is no rule in the source for which one is right, so each line keeps its own status.

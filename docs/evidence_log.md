# Evidence Log

Each question in the project brief, the query that answers it, and what the query returned. The query numbers match the comments in [`06_Analysis.sql`](../sql/06_Analysis.sql). The full output is in [`analysis_results.txt`](../results/analysis_results.txt).

Unless stated otherwise, revenue is net: it leaves out cancelled lines, returned lines and negative prices. All amounts are in US dollars.

## Executive question

*If ShopSphere invests $500,000 in targeted digital advertising next quarter, who should it target, on which channel, and with which bundles?*

| Part | Answer | Evidence | Query |
|---|---|---|---|
| Who | Champion, Loyal, Potential Loyalist and At Risk | 8,091 customers (39.2%) bring in 64.4% of identified customer revenue | 4.8, 4.11 |
| Which channel | Website $344,712, Mobile App $155,288 | The website earns 68.9% of this group's revenue | 4.9, 4.11 |
| Which bundles | Test the top 5 pairs, starting with Storage Bins + Basketball | Only 14 shared orders, lift 1.75 | 4.10 |
| Promo codes | No blanket codes. Run a small test and record the discount | $120.49 per order with a code, $119.58 without | 3.1, 4.11 |

## 1. Channel performance

| Question | Answer | Query |
|---|---|---|
| Total revenue | Orders placed $9,991,015; cancelled or returned $2,176,402; net $7,814,613 | 1.1 |
| Revenue by channel | Website $5,231,238; Mobile App $2,583,375 | 1.2 |
| Average order value | Website $186.49; Mobile App $119.75; overall $157.48 | 1.1, 1.2 |
| Order status by channel | Cancelled: website 16.64%, app 10.09%. Returned: website 5.47%, app 10.01% | 2.4 |
| Monthly trend | December is the highest month in both years: $503,608 in 2023 and $514,122 in 2024 | 1.3, 1.4 |

Query 2.4 leaves out negative-price lines and query 6.2 does not, so the website cancellation rate is 16.64% in one and 16.65% in the other.

## 2. Customer segmentation

| Question | Answer | Query |
|---|---|---|
| High-value customers | 1,412 Champions, average spend $906.09 | Deliverable 1, step 5 |
| At-risk customers | 2,268 customers, average 350 days since last order, $966,041 total | Deliverable 1, step 5 |
| One-time buyers | 8,138 customers (39.43%), 16.66% of revenue | Deliverable 1, step 8 |
| Customers on both channels | 9,435 of 22,221 identified customers (42.46%) | 3.2 |
| Value by channel use | Both $506.57, website only $306.60, app only $173.40 per customer | 4.5 |

| Segment | Customers | Average days since last order | Average orders | Average spend | Share of revenue |
|---|---|---|---|---|---|
| Loyal | 2,943 | 65 | 3.8 | $591.00 | 22.84% |
| Champion | 1,412 | 20 | 5.4 | $906.09 | 16.80% |
| At Risk | 2,268 | 350 | 2.7 | $425.94 | 12.69% |
| Recent Buyer | 3,900 | 57 | 1.5 | $245.55 | 12.58% |
| Potential Loyalist | 1,468 | 198 | 3.9 | $624.24 | 12.04% |
| Win Back | 1,800 | 501 | 1.3 | $376.41 | 8.90% |
| Needs Attention | 2,655 | 204 | 1.5 | $228.24 | 7.96% |
| Hibernating | 1,876 | 398 | 1.4 | $145.52 | 3.59% |
| Lost | 2,317 | 579 | 1.0 | $85.88 | 2.61% |

Segments cover 20,639 customers: those with an email and at least one net sale.

## 3. Market basket

Based on 28,051 website orders, which average 1.36 lines each.

| Pair | Orders together | Expected by chance | Support | Confidence A → B | Lift |
|---|---|---|---|---|---|
| Storage Bins Set of 6 + Basketball Official Size | 14 | 8.0 | 0.0499% | 3.07% | 1.75 |
| Women's Yoga Pants + Cookbook Healthy Recipes | 12 | 7.7 | 0.0428% | 2.33% | 1.55 |
| Jump Rope Speed + Bike Lock Heavy Duty | 13 | 8.6 | 0.0463% | 2.61% | 1.52 |
| Throw Pillow Set of 4 + Tennis Racket Beginner | 12 | 8.1 | 0.0428% | 2.60% | 1.49 |
| Men's Cotton T-Shirt Classic + Towel Set 8-Piece | 11 | 7.6 | 0.0392% | 2.23% | 1.45 |

These are ideas to test. The counts are too small to treat as proven demand.

## 4. Promo codes

App transactions only. The website file has no promo code column.

| | No promo | Promo applied | Query |
|---|---|---|---|
| Orders | 17,472 (80.99%) | 4,101 (19.01%) | 3.1 |
| Average order value | $119.58 | $120.49 | 3.1 |
| Average units | 1.60 | 1.61 | 3.1 |
| Average order value if the named percentage was taken off | $119.58 | $101.39 | 3.5 |

The last row is an estimate. The source does not record any discount, and two codes (DEAL99 and PROMO2024) don't name a percentage, so they count as zero.

## Other questions in the brief

| Question | Answer | Query |
|---|---|---|
| Are pricing errors hiding lost revenue? | 1,014 negative-price lines (1.32%) and 1,572 lines with a wrong total (2.04%), out of 77,000 | 6.3 |
| Which categories earn the most profit? | Can't be answered: there is no cost data. By revenue: Home & Kitchen 21.74%, Fashion 21.63%, Sports 20.26%, Electronics 19.24%, Beauty 10.63%, Books 6.50% | 4.3 |

## Independent check

The main totals were also rebuilt from the two CSV files in Python, without using the warehouse, by applying the same cleaning and revenue rules.

| Measure | SQL Server | Python | Difference |
|---|---|---|---|
| Duplicate rows removed | 500 | 500 | 0 |
| Net order lines | 59,730 | 59,730 | 0 |
| Website orders with a net sale | 28,051 | 28,051 | 0 |
| Customers with a net sale | 20,639 | 20,639 | 0 |
| One-time buyers | 8,138 | 8,138 | 0 |
| Customers on both channels | 9,435 | 9,435 | 0 |
| Orders placed | $9,991,015.30 | $9,991,013.82 | $1.48 |
| Net revenue | $7,814,612.90 | $7,814,611.76 | $1.14 |

The small dollar differences come from rounding the euro rate: SQL Server keeps six decimal places of 1 / 0.85.

## Where the build differs from the brief

| Brief | This project | Why |
|---|---|---|
| `fact_sales` | `fact_orders` | Different name, same role. It also holds cancelled and returned lines |
| `dim_country` | `dim_geography` | Holds region as well as country |
| 7 dimensions | 8 dimensions | `dim_promo` added for the promo code analysis |

# SQL Medallion Data Warehouse (SQL Server) ShopSphere: 

> [!NOTE]
> ShopSphere is a fictional company and its data is synthetic, generated for a training programme. Any resemblance to a real business is coincidental. The business isn't real, but the work is: every business figure here comes from the SQL in this repository, run against the supplied files.

![ShopSphere medallion data flow](visuals/shopsphere_gold_erd.png)

> *I combined 77,500 messy rows from a website and a mobile app into one SQL Server star schema, then used it to answer a $500,000 question: who should ShopSphere advertise to, on which channel, and with which products? The answer is 8,091 customers, 39.2% of buyers, who bring in 64.4% of identified customer revenue.*

**Project type:** End-to-end SQL project: raw ingestion, data cleaning, dimensional modelling, data quality scoring and SQL analysis.

---

## Table of Contents
1. [Project Overview](#1-project-overview)
2. [Objectives](#2-objectives)
3. [Project Scope & Tools](#3-project-scope--tools)
4. [Repository Structure](#4-repository-structure)
5. [Data Workflow](#5-data-workflow)
6. [Data Model & Schema](#6-data-model--schema)
7. [Entity Relationship Diagram (ERD)](#7-entity-relationship-diagram-erd)
8. [Analysis & Metrics](#8-analysis--metrics)
9. [Key Insights](#9-key-insights)
10. [Recommendations](#10-recommendations)
11. [Assumptions & Limitations](#11-assumptions--limitations)
12. [Future Enhancements](#12-future-enhancements)
13. [Deliverables](#13-deliverables)
14. [Author](#14-author)

---

## 1. Project Overview

**Context:** ShopSphere is an online retailer selling 80 products in six categories to customers in the United States, the United Kingdom, Germany and France. Its website and mobile app were built separately and never integrated, so each has its own product codes, status labels, date formats and currency symbols. *(Culled Analytics Engineering Programme.)*

**Problem Statement:** Marketing and Finance worked from two disconnected CSV exports. They could not say who their best customers were, whether promo codes worked, or which products to bundle. Leadership's question was: *if ShopSphere invests $500,000 in targeted digital advertising next quarter, who should it target, on which channel, and with which product bundles?*

**Approach:** I built a three-layer medallion warehouse in T-SQL. Bronze keeps both files exactly as received, Silver cleans and flags them, and Gold joins them in one star schema. A scorecard compares the data before and after cleaning, and the analysis runs only on Gold.

**Outcome:** One warehouse holds 77,000 clean order lines from both channels, and it matches 9,435 customers who appear in both systems. Net revenue is **$7.81 million** across 49,624 orders. The recommendation is to spend on four repeat-buyer segments, about **69% through the website and 31% through the app**, and to treat bundles and promo codes as tests, because the data does not prove either one works.

---

## 2. Objectives

- **Primary Objective:** Unify website and mobile app sales in one SQL Server warehouse that supports a defensible answer to the $500,000 advertising question.
- **Secondary Objective 1:** Clean and standardise both sources without hiding problems: fix what can be fixed, flag what cannot, and measure the result in a scorecard.
- **Secondary Objective 2:** Build one customer and product view across channels, so buyers can be segmented by recency, frequency and spend (RFM).
- **Secondary Objective 3:** Test whether product bundles and promo codes show evidence strong enough to spend money on.

> 💡 *Every analysis decision in this project traces back to one of these objectives.*

---

## 3. Project Scope & Tools

### Scope

| Dimension | Details |
|-----------|---------|
| **In Scope** | Website order lines (50,500 rows, 17 columns) and mobile app transactions (27,000 rows, 18 columns). Covers ingestion, cleaning, a star schema, a data quality scorecard, channel performance, RFM segments, market basket analysis, promo codes and the budget recommendation. |
| **Out of Scope** | **Profit and margin:** the files hold no product cost. **Return on ad spend:** they hold no advertising cost or campaign data. **Bundles in the app:** each app transaction holds one product, so basket analysis uses website orders only. |
| **Time Period** | 1 January 2023 to 31 December 2024 |
| **Granularity** | One row = one order line. A website order can have several lines; an app transaction has one. |

### Tools & Technologies

| Category | Tool(s) Used |
|----------|-------------|
| Data Storage | Microsoft SQL Server (`ShopSphereDW`, with `bronze`, `silver` and `gold` schemas) |
| Data Processing | T-SQL: `BULK INSERT`, stored procedures, `TRY_CAST`, CTEs, `ROW_NUMBER` |
| Analysis | T-SQL: views, window functions (`NTILE`, `SUM() OVER`), self-joins, `GROUPING SETS` |
| Diagrams | Drawn via draw.io. Check here: [`visuals/`](visuals/shopsphere_gold_erd)) |
| Version Control | Git / GitHub |
| Documentation | Markdown |

---

## 4. Repository Structure

```
ShopSphere-SQL-Medallion-Data-Warehouse/
│
├── data/
│   └── raw/
│       ├── website_orders.csv                # 50,500 rows, never edited
│       └── mobile_app_transactions.csv       # 27,000 rows, never edited
│
├── sql/
│   ├── 00_Create_Database.sql                # Database and three schemas
│   ├── 01_Bronze_Layer.sql                   # Raw tables and BULK INSERT
│   ├── 02_Silver_Layer.sql                   # Cleaning, standardising, flagging
│   ├── 03_Gold_Layer.sql                     # Star schema and load
│   ├── 04_Quality_Checks.sql                 # Checks for all three layers
│   └── 05_Analysis.sql                       # KPIs and the four deliverables
│
│
├── visuals/                                  # ERD
│
├── docs/
│   ├── data_dictionary.md                    # Every column in every layer
│   ├── data_cleaning_log.md                  # Every issue, its count and its treatment
│   └── evidence_log.md                       # Each question, its query and its answer
│
└── README.md
```

**How to run:**
1. Change the two file paths in `01_Bronze_Layer.sql` to where your copies of the CSV files are. SQL Server itself must be able to read that folder.
2. Run scripts **00 to 05 in order** in SQL Server Management Studio.

> ⚠ `00_Create_Database.sql` drops and recreates `ShopSphereDB` if it already exists. To reload without dropping the database, run `EXEC bronze.load_bronze`, then the two Silver procedures, then `EXEC gold.load_gold`.

---

## 5. Data Workflow

```
website_orders.csv  +  mobile_app_transactions.csv
      ↓
BRONZE   BULK INSERT, every column stored as text, nothing corrected
      ↓
SILVER   Dates, codes, statuses and currencies standardised; duplicates removed; errors flagged
      ↓
GOLD     8 dimensions + fact_orders, amounts recalculated and converted to USD
      ↓
Scorecard  →  KPIs  →  RFM, basket, promo codes  →  $500,000 recommendation
```

1. **Source:** Two CSV exports with different column names, codes and formats for the same kinds of facts.
2. **Ingestion:** `BULK INSERT` into two Bronze tables. Every column is text, so no value is rejected or changed during the load.
3. **Cleaning:** The main issues and how each one was handled. The full list is in the [data cleaning log](docs/data_cleaning_log.md).

   | Issue | Count | Handling |
   |---|---|---|
   | Exact duplicate website rows | 500 | Removed, one copy kept |
   | Date formats | 5 website, 3 app | Converted to real dates |
   | Status labels | 24 website, 10 app | Mapped to 6 and 5 standard values |
   | Blank currency | 3.03% website, 3.04% app | Filled from the customer's country |
   | Negative website prices | 1,014 lines after deduplication | Kept, flagged, left out of revenue |
   | Stated total does not match its parts | 1,023 website, 549 app | Kept, flagged, total recalculated |
   | App checkouts with no email | 7.90% | Grouped as `Guest`, left out of customer analysis |
   | Missing name / address (website) | 5.21% / 5.08% | Labelled `Unknown` / `Not Provided` |

4. **Transformation:** Customers are matched across channels by lowercased email, and products by a common `PROD-NNN` code. Each line total is rebuilt from quantity, price, discount and delivery fee, then converted to US dollars. One flag, `is_net_sale`, marks cancelled and returned lines, so every query uses the same revenue rule.
5. **Analysis:** KPIs by channel, month, product and country, then RFM segments, product pairs, promo code comparison and a budget split.
6. **Output:** A rerunnable pipeline, a scorecard, saved query results and a recommendation that can be traced back to queries.

---

## 6. Data Model & Schema

Gold is a star schema: one fact table, eight dimensions and two views. Every column is described in the [data dictionary](docs/data_dictionary.md).

| Table | One row per | Rows |
|---|---|---|
| `gold.fact_orders` | Order line, from either channel | 77,000 |
| `gold.dim_date` | Calendar day, 2023 to 2024 | 731 |
| `gold.dim_customer` | Customer email, plus one shared `Guest` row | 22,222 |
| `gold.dim_product` | Product | 80 |
| `gold.dim_geography` | Country, plus `N/A` | 5 |
| `gold.dim_payment` | Payment method, plus `N/A` | 8 |
| `gold.dim_promo` | Promo code, plus `NO PROMO` | 11 |
| `gold.dim_device` | Device type and app version, plus `N/A` | 11 |
| `gold.dim_channel` | Sales channel | 2 |

| View | One row per | Used for |
|---|---|---|
| `gold.vw_rfm_segments` | Customer with at least one net sale | Segments and target group |
| `gold.vw_basket_pairs` | Pair of products bought in the same website order | Bundle ideas |

### Key table: `gold.fact_orders`

| Field Name | Data Type | Description | Example Value |
|------------|-----------|-------------|---------------|
| `order_key` | INT IDENTITY | Surrogate primary key | *(generated)* |
| `date_key` | INT | FK → `dim_date`, as YYYYMMDD | 20230115 |
| `customer_key`, `product_key`, … | INT | FKs → the other seven dimensions | *(generated)* |
| `order_id` | NVARCHAR(50) | Order number from the source | WEB04137 |
| `quantity` | INT | Units on the line | 1 |
| `unit_price` | DECIMAL(10,2) | Price in the original currency | 21.44 |
| `shipping_cost` | DECIMAL(10,2) | Delivery fee in the original currency | 13.50 |
| `total_amount` | DECIMAL(10,2) | Total stated by the source | 34.94 |
| `total_amount_recalc_usd` | DECIMAL(10,2) | Total rebuilt from its parts, in USD. **Used for all revenue** | 47.17 |
| `is_negative_price` | BIT | 1 = negative price, left out of revenue | 0 |
| `is_total_mismatch` | BIT | 1 = stated total differs from its parts | 0 |
| `is_net_sale` | BIT | 0 = cancelled or returned, left out of revenue | 1 |

**Key design decisions**
- **Errors are flagged, not deleted.** Only exact duplicates are removed. Negative prices stay in the table, so they can still be counted and investigated.
- **Revenue is rebuilt, not trusted.** The two sources define "total" differently: the website includes delivery and the app does not. Recalculating puts both on the same basis.
- **The net sales rule lives in one place.** It is set during the Gold load, not repeated as a status list in each query.
- **Missing values get a real row.** `Guest`, `NO PROMO` and `N/A` rows mean joins don't silently drop sales.

---

## 7. Entity Relationship Diagram (ERD)

![ShopSphere Gold layer ERD](visuals/shopsphere_gold_erd.png)

> ***Star schema: one fact table, eight dimensions and two reporting views***

**Table Relationships Summary** (8 foreign keys)

| Relationship | Join Key | Type |
|-------------|----------|------|
| `fact_orders` → `dim_date` | `date_key` | Many-to-One |
| `fact_orders` → `dim_customer` | `customer_key` | Many-to-One |
| `fact_orders` → `dim_product` | `product_key` | Many-to-One |
| `fact_orders` → `dim_geography` | `geography_key` | Many-to-One |
| `fact_orders` → `dim_payment` | `payment_key` | Many-to-One |
| `fact_orders` → `dim_promo` | `promo_key` | Many-to-One |
| `fact_orders` → `dim_device` | `device_key` | Many-to-One |
| `fact_orders` → `dim_channel` | `channel_key` | Many-to-One |

---

## 8. Analysis & Metrics

### Analytical Approach

The work had two stages. First, **make the data trustworthy**: profile it, clean it, flag what could not be fixed, and measure the change in a scorecard. Second, **answer the business question**: describe where revenue comes from, group customers by behaviour, and test bundles and promo codes against a baseline. The analysis is descriptive. It shows what customers did, not what advertising would cause them to do.

### Key Metrics Defined

| Metric | Plain-Language Definition | Why It Matters |
|--------|--------------------------|----------------|
| `Net revenue` | Recalculated USD value of order lines, without cancelled, returned or negative-price lines | The base for every revenue figure |
| `Average order value` | Net revenue divided by the number of distinct orders | Compares channels fairly when one order has several lines |
| `Recency, frequency, monetary (RFM)` | Days since last order, number of orders and total spend, each scored 1 to 5 | Groups customers by behaviour |
| `Return / cancellation rate` | Returned or cancelled lines as a share of all lines | Shows how much value is lost after the order |
| `Support` | Share of website orders that contain both products | Shows how common a pair is |
| `Confidence` | Share of orders with product A that also contain product B | Shows how often one product leads to the other |
| `Lift` | How many times more often a pair occurs than chance would predict | Separates a real pattern from two popular products |

### Methods Used

- Profiling and before/after comparison of duplicates, blanks, formats and errors
- Deduplication with `ROW_NUMBER()` across every business column
- RFM scoring: `NTILE(5)` for recency and spend, order count (1 to 5+) for frequency
- Market basket analysis with a self-join, compared with the frequency expected by chance
- Group comparison of app orders with and without a promo code
- Budget allocation in proportion to the target group's past revenue

---

## 9. Key Insights

### **Insight 1: Four customer segments bring in 64.4% of identified revenue**<br>
Champion, Loyal, Potential Loyalist and At Risk customers number 8,091, or 39.2% of buyers. Champions average $906.09 each, against $85.88 for Lost customers. The At Risk group matters most for timing: 2,268 customers worth $966,041 have not ordered for about 350 days on average.

| segment | customers | buys_on_both_channels | avg_orders | avg_recency_days | avg_spend_usd | total_revenue_usd | pct_of_customer_revenue |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Loyal | **2943** | **2241** | 3.8 | 65 | **591**.**000000** | **1739303**.27 | 22.**840000** |
| Champion | **1412** | **1228** | 5.4 | 20 | **906**.**090000** | **1279404**.05 | 16.**800000** |
| At Risk | **2268** | **1407** | 2.7 | **350** | **425**.**940000** | **966040**.98 | 12.**690000** |
| Potential Loyalist | **1468** | **1146** | 3.9 | **198** | **624**.**240000** | **916383**.54 | 12.**040000** |


### **Insight 2: Customers who use both channels spend the most**<br>
They average $506.57 each, against $306.60 for website-only customers and $173.40 for app-only customers, and they generate 62.0% of identified customer revenue. Neither source file could show this alone. *(People who buy more often have more chances to use both channels, so this does not prove that adding a channel raises spend.)*

### **Insight 3: The website earns twice as much as the app**<br>
The website brings in $5.23 million (66.9%) and the app $2.58 million (33.1%). Average order value is $186.49 on the website and $119.75 in the app. Part of the gap is structural: a website order can hold several products, and an app transaction holds one.

| channel | order_lines | total_revenue_usd | aov_usd |
| --- | --- | --- | --- |
| Website | **38157** | **5231238**.03 | **186**.**490000** |
| Mobile App | **21573** | **2583374**.87 | **119**.**750000** |

### **Insight 4: Over a fifth of order value is cancelled or returned**<br>
Customers placed $9.99 million of orders, but $2.18 million (21.8%) was cancelled or returned. The two channels fail differently. The website has the higher cancellation rate (16.65% against 10.09%), and the app has the higher return rate (10.01% against 5.47%).

### **Insight 5: Revenue was flat, with a strong year-end peak**<br>
Net revenue was $3.93 million in 2023 and $3.89 million in 2024, down 1.1%. The brief describes growing revenue, and this data does not show it. November and December brought in about 24% of revenue in each year.

| year_number | order_lines | monthly_revenue_usd | monthly_aov_usd |
| --- | --- | --- | --- |
| **2023** | **29898** | **3929377**.52 | **158**.**110000** |
| **2024** | **29832** | **3885235**.38 | **156**.**840000** |

| year_number | month_number | month_name | order_lines | monthly_revenue_usd | monthly_aov_usd |
| --- | --- | --- | --- | --- | --- |
| **2023** | 1 | January | **2667** | **353323**.07 | **157**.**310000** |
| **2023** | 2 | February | **2301** | **295486**.15 | **155**.**600000** |
| **2023** | 3 | March | **1931** | **260002**.91 | **160**.**690000** |
| **2023** | 4 | April | **2016** | **270476**.32 | **162**.**250000** |
| **2023** | 5 | May | **2056** | **267257**.35 | **156**.**290000** |
| **2023** | 6 | June | **2311** | **315897**.07 | **165**.**650000** |
| **2023** | 7 | July | **2407** | **321986**.61 | **160**.**110000** |
| **2023** | 8 | August | **2411** | **296721**.33 | **147**.**920000** |
| **2023** | 9 | September | **2147** | **284728**.73 | **158**.**450000** |
| **2023** | 10 | October | **2374** | **315573**.26 | **163**.**930000** |
| **2023** | 11 | November | **3325** | **444316**.58 | **159**.**250000** |
| **2023** | 12 | December | **3952** | **503608**.14 | **153**.**730000** |
| **2024** | 1 | January | **2652** | **348177**.76 | **157**.**900000** |
| **2024** | 2 | February | **2476** | **310243**.40 | **150**.**970000** |
| **2024** | 3 | March | **1967** | **267934**.30 | **164**.**280000** |
| **2024** | 4 | April | **1913** | **249487**.13 | **154**.**770000** |
| **2024** | 5 | May | **2102** | **268546**.08 | **152**.**670000** |
| **2024** | 6 | June | **2135** | **279550**.15 | **155**.**220000** |
| **2024** | 7 | July | **2278** | **294169**.44 | **156**.**390000** |
| **2024** | 8 | August | **2470** | **314755**.89 | **153**.**990000** |
| **2024** | 9 | September | **2166** | **291038**.25 | **161**.**330000** |
| **2024** | 10 | October | **2266** | **304758**.50 | **162**.**540000** |
| **2024** | 11 | November | **3341** | **442452**.37 | **160**.**950000** |
| **2024** | 12 | December | **4066** | **514122**.11 | **153**.**190000** |


### **Insight 6: Promo codes show no visible effect on order value**<br>
App orders average $120.49 with a code and $119.58 without, and basket size is almost the same (1.61 units against 1.60). The files do not record any discount given. 

| promo_applied | order_lines | pct_of_orders | total_revenue_usd | aov_usd | avg_quantity |
| --- | --- | --- | --- | --- | --- |
| No Promo | **17472** | 80.**990000000000** | **2089236**.84 | **119**.**580000** | 1.6 |
| Promo Applied | **4101** | 19.**010000000000** | **494138**.03 | **120**.**490000** | 1.61 |

### **Insight 7: No bundle is strong enough to call proven**<br>
The top pair, Storage Bins and Basketball, appears in only 14 of 28,051 website orders. Its lift is 1.75, but about 8 orders would be expected by chance. With 80 products there are 3,160 possible pairs, so a few will look strong by luck.

| product_a_name | product_b_name | pair_frequency | expected_frequency | support_pct | confidence_a_to_b_pct | confidence_b_to_a_pct | lift |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Storage Bins Set of 6 | Basketball Official Size | 14 | 8.**000000000000** | 0.**049900000000** | 3.**070000000000** | 2.**840000000000** | 1.**7469000000000** |
| Women's Yoga Pants | Cookbook Healthy Recipes | 12 | 7.**700000000000** | 0.**042800000000** | 2.**330000000000** | 2.**860000000000** | 1.**5532000000000** |
| Jump Rope Speed | Bike Lock Heavy Duty | 13 | 8.**600000000000** | 0.**046300000000** | 2.**610000000000** | 2.**700000000000** | 1.**5193000000000** |
| Throw Pillow Set of 4 | Tennis Racket Beginner | 12 | 8.**100000000000** | 0.**042800000000** | 2.**600000000000** | 2.**450000000000** | 1.**4900000000000** |
| Men's Cotton T-Shirt Classic | Towel Set 8-Piece | 11 | 7.**600000000000** | 0.**039200000000** | 2.**230000000000** | 2.**540000000000** | 1.**4455000000000** |

---

## 10. Recommendations

**Decision: put the $500,000 behind the four high-value segments, on both channels, and test bundles and promo codes before scaling them.**

| Segment | Website | Mobile App | Total |
|---|---|---|---|
| Loyal | $121,883 | $55,556 | $177,439 |
| Champion | $91,925 | $38,596 | $130,521 |
| At Risk | $66,886 | $31,667 | $98,553 |
| Potential Loyalist | $64,018 | $29,469 | $93,487 |
| **Total** | **$344,712** | **$155,288** | **$500,000** |

| Priority | Recommendation | Based On | Suggested Owner |
|----------|---------------|----------|-----------------|
| High | Target Champion, Loyal, Potential Loyalist and At Risk customers, using the split above as a starting point | Insights 1 and 2 | Marketing |
| High | Record ad cost, clicks and orders per segment from day one, and move budget to what works | Limitation: no ad data | Marketing with Data team |
| High | Investigate website cancellations and app returns before paying to bring in more orders | Insight 4 | Operations |
| Medium | Run the top 5 product pairs as small A/B tests, not as the main campaign offer | Insight 7 | Marketing |
| Medium | Stop blanket promo codes. Test codes on a small group and store the discount given | Insight 6 | Marketing / Finance |
| Medium | Block negative prices at entry and find the cause of the mismatched totals | Cleaning log | IT / Finance |
| Low | Encourage app-only customers to try the website, with a control group to test for a real effect | Insight 2 | Marketing |

---

## 11. Assumptions & Limitations

### Assumptions
- **Exchange rates are fixed and chosen by the project:** 1 GBP = 1.35 USD, and 1 USD = 0.85 EUR. They are not 2023 to 2024 averages.
- **Cancelled and returned lines earn no revenue**, whatever was refunded in practice. Pending and Shipped lines count as sales, and Pending alone is about $2.10 million of net revenue, so the final figure could be lower.
- **The same email means the same person.** The app stores no customer names, so this could not be checked further.
- **A blank currency follows the country.** Every filled-in currency in the source matches its country.
- **Numeric app timestamps are one hour behind.** They all fall at 23:00 the day before, while every other timestamp falls at 00:00, so one hour is added.
- **Recency is measured from 31 December 2024**, the last day in the data.

### Limitations
- **Country comparisons depend on the exchange rate.** Typical prices are the same number in dollars, pounds and euros, so orders in the UK, Germany and France look larger mainly because of conversion. Don't read this as stronger demand.
- **No profit and no ad return.** Without costs, the budget split follows past revenue. It is not a forecast.
- **Mixed status within orders.** Different lines of one website order often carry different statuses. Revenue is therefore decided line by line, not by order.
- **Bundles are weak evidence**, for the reasons in Insight 7.
- **Guest checkouts are not in the segments.** They add about $200,000 of net revenue that can't be linked to a customer.
- **Synthetic data.** Patterns reflect how the data was generated and shouldn't be used as retail benchmarks.
- **Test environment.** The saved results were produced on SQL Server 2022 for Linux, which doesn't support the `CODEPAGE` option in `01_Bronze_Layer.sql`. That option is for Windows and was not covered by that run.

> *The goal here is pre-emptive Q&A. What would a thoughtful skeptic push back on? Document the answer here, before they ask.*

---

## 12. Future Enhancements

- [ ] Add product cost, so the analysis can move from revenue to profit
- [ ] Load campaign cost and response data, to measure ad return by segment
- [ ] Replace the fixed exchange rates with a dated rate table
- [ ] Store the discount amount for each promo code used in the app
- [ ] Load only new or changed rows, instead of a full reload each time
- [ ] Build a Power BI dashboard on the Gold layer

---

## 13. Deliverables

| Deliverable | Description | Location |
|-------------|-------------|----------|
| SQL pipeline | 7 numbered scripts, from database setup to final analysis | [`sql/`](sql) |
| Data quality scorecard | Bronze compared with Silver, for both sources | [`results/data_quality_scorecard.txt`](results/data_quality_scorecard.txt) |
| Analysis results | Saved output of the analysis queries | [`results/analysis_results.txt`](results/analysis_results.txt) |
| Evidence log | Every business question, with its query and answer | [`docs/evidence_log.md`](docs/evidence_log.md) |
| Data cleaning log | Every issue found, its count and its treatment | [`docs/data_cleaning_log.md`](docs/data_cleaning_log.md) |
| Data dictionary | Every column in Bronze, Silver and Gold | [`docs/data_dictionary.md`](docs/data_dictionary.md) |
| Diagrams and charts | ERD and data flow, with editable draw.io files, plus three result charts | [`visuals/`](visuals) |

---

## 14. Author

**Sir Mustee**<br>
Data Analyst • Logistics Analyst • Supply Chain Analyst

- 🔗 [LinkedIn](https://www.linkedin.com/in/anuhi-mustapha/)
- 💼 [Portfolio](https://anuhimustee.netlify.app)
- ✍ [Medium](https://medium.com/@helloanuhi)

---

> ***Last updated: December 2026***

/********************************************************************************************
 SCRIPT NAME : GOLD LAYER — OVERVIEW SUMMARY KPIs
 DESCRIPTION :
     EXECUTIVE DASHBOARD — KPIs ACROSS 6 CATEGORIES
     ALL FIGURES IN USD, FROM total_amount_recalc_usd (INCLUDES DELIVERY FEES).
     EXCLUDES NEGATIVE PRICE ROWS FROM REVENUE.
     EXCLUDES CANCELLED AND RETURNED LINES (is_net_sale = 0) FROM REVENUE AND RFM.
     THE RULE IS SET ONCE PER CHANNEL IN gold.load_gold.
     AOV = REVENUE / DISTINCT ORDERS, NOT AN AVERAGE OF ORDER LINES.
********************************************************************************************/

USE ShopSphereDB;
GO

------------------------------------------------------------
-- CATEGORY 1: REVENUE KPIs
------------------------------------------------------------

-- 1.1 Total Revenue USD (all channels, clean rows only)
-- Orders placed is shown once for reference; every other figure uses net revenue
SELECT
    ROUND(SUM(total_amount_recalc_usd), 2)  AS orders_placed_usd,
    ROUND(SUM(CASE WHEN is_net_sale = 0
        THEN total_amount_recalc_usd ELSE 0 END), 2)
                                           AS cancelled_returned_usd,
    ROUND(SUM(CASE WHEN is_net_sale = 1
        THEN total_amount_recalc_usd ELSE 0 END), 2)
                                           AS net_revenue_usd,
    ROUND(SUM(CASE WHEN is_net_sale = 1
        THEN total_amount_recalc_usd ELSE 0 END)
        / COUNT(DISTINCT CASE WHEN is_net_sale = 1
            THEN order_id END), 2)         AS overall_aov_usd,
    SUM(CAST(is_net_sale AS INT))          AS net_order_lines
FROM gold.fact_orders
WHERE is_negative_price = 0;

-- 1.2 Revenue and AOV by Channel
SELECT
    channel,
    COUNT(*)                               AS order_lines,
    ROUND(SUM(total_amount_recalc_usd), 2)        AS total_revenue_usd,
    ROUND(SUM(total_amount_recalc_usd)
        / COUNT(DISTINCT order_id), 2) AS aov_usd
FROM gold.fact_orders
WHERE is_negative_price = 0
  AND is_net_sale = 1
GROUP BY channel
ORDER BY total_revenue_usd DESC;

-- 1.3 Monthly Revenue Trend (both channels combined)
SELECT
    d.year_number,
    d.month_number,
    d.month_name,
    d.quarter_name,
    COUNT(*)                               AS order_lines,
    ROUND(SUM(f.total_amount_recalc_usd), 2)      AS monthly_revenue_usd,
    ROUND(SUM(f.total_amount_recalc_usd)
        / COUNT(DISTINCT f.order_id), 2) AS monthly_aov_usd
FROM gold.fact_orders f
JOIN gold.dim_date d ON f.date_key = d.date_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY
    d.year_number,
    d.month_number,
    d.month_name,
    d.quarter_name
ORDER BY
    d.year_number,
    d.month_number;

-- 1.4 Monthly Revenue Trend by Channel
SELECT
    d.year_number,
    d.month_number,
    d.month_name,
    f.channel,
    ROUND(SUM(f.total_amount_recalc_usd), 2)      AS monthly_revenue_usd
FROM gold.fact_orders f
JOIN gold.dim_date d ON f.date_key = d.date_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY
    d.year_number,
    d.month_number,
    d.month_name,
    f.channel
ORDER BY
    d.year_number,
    d.month_number,
    f.channel;

------------------------------------------------------------
-- CATEGORY 2: VOLUME KPIs
------------------------------------------------------------

-- 2.1 Total Orders and Units Sold
SELECT
    COUNT(*)                               AS total_order_lines,
    COUNT(DISTINCT order_id)               AS total_distinct_orders,
    SUM(quantity)                          AS total_units_sold
FROM gold.fact_orders
WHERE is_negative_price = 0
  AND is_net_sale = 1;

-- 2.2 Orders by Channel
SELECT
    channel,
    COUNT(DISTINCT order_id)               AS total_orders,
    SUM(quantity)                          AS total_units_sold
FROM gold.fact_orders
WHERE is_negative_price = 0
  AND is_net_sale = 1
GROUP BY channel
ORDER BY total_orders DESC;

-- 2.3 Orders by Status (order lines, every status)
SELECT
    order_status,
    COUNT(*)                               AS order_count,
    ROUND(COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER(), 2)         AS pct_of_total
FROM gold.fact_orders
WHERE is_negative_price = 0
GROUP BY order_status
ORDER BY order_count DESC;

-- 2.4 Order Status Breakdown by Channel (order lines, every status)
SELECT
    channel,
    order_status,
    COUNT(*)                               AS order_count,
    ROUND(COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER(PARTITION BY channel), 2)
                                           AS pct_of_channel,
    ROUND(SUM(total_amount_recalc_usd), 2) AS order_value_usd
FROM gold.fact_orders
WHERE is_negative_price = 0
GROUP BY channel, order_status
ORDER BY channel, order_count DESC;

------------------------------------------------------------
-- CATEGORY 3: CUSTOMER KPIs
------------------------------------------------------------

-- 3.1 Total Unique Customers
SELECT
    COUNT(*)                               AS total_customers,
    SUM(CASE WHEN is_guest = 1 THEN 1 ELSE 0 END) AS guest_customers,
    SUM(CASE WHEN is_guest = 0 THEN 1 ELSE 0 END) AS registered_customers
FROM gold.dim_customer;

-- 3.2 Channel Overlap Breakdown
SELECT
    preferred_channel,
    COUNT(*)                               AS customer_count,
    ROUND(COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER(), 2)         AS pct_of_total
FROM gold.dim_customer
WHERE is_guest = 0
GROUP BY preferred_channel
ORDER BY customer_count DESC;

-- 3.3 Average Orders Per Customer (guest checkouts excluded)
SELECT
    f.channel,
    COUNT(DISTINCT f.order_id)             AS total_orders,
    COUNT(DISTINCT f.customer_key)         AS total_customers,
    ROUND(
        CAST(COUNT(DISTINCT f.order_id) AS FLOAT)
        / NULLIF(COUNT(DISTINCT f.customer_key), 0)
    , 2)                                   AS avg_orders_per_customer
FROM gold.fact_orders f
JOIN gold.dim_customer c ON f.customer_key = c.customer_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND c.is_guest = 0
GROUP BY f.channel
ORDER BY avg_orders_per_customer DESC;

------------------------------------------------------------
-- CATEGORY 4: PRODUCT KPIs
------------------------------------------------------------

-- 4.1 Top 10 Products by Revenue
SELECT TOP 10
    p.product_id,
    p.product_name,
    p.category,
    COUNT(*)                               AS order_lines,
    SUM(f.quantity)                        AS units_sold,
    ROUND(SUM(f.total_amount_recalc_usd), 2)      AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)      AS avg_line_value_usd
FROM gold.fact_orders f
JOIN gold.dim_product p ON f.product_key = p.product_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY p.product_id, p.product_name, p.category
ORDER BY total_revenue_usd DESC;

-- 4.2 Top 10 Products by Volume
SELECT TOP 10
    p.product_id,
    p.product_name,
    p.category,
    SUM(f.quantity)                        AS units_sold,
    ROUND(SUM(f.total_amount_recalc_usd), 2)      AS total_revenue_usd
FROM gold.fact_orders f
JOIN gold.dim_product p ON f.product_key = p.product_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY p.product_id, p.product_name, p.category
ORDER BY units_sold DESC;

-- 4.3 Revenue by Category
SELECT
    p.category,
    COUNT(*)                               AS order_lines,
    SUM(f.quantity)                        AS units_sold,
    ROUND(SUM(f.total_amount_recalc_usd), 2)      AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)      AS avg_line_value_usd,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER(), 2) AS pct_of_revenue
FROM gold.fact_orders f
JOIN gold.dim_product p ON f.product_key = p.product_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY p.category
ORDER BY total_revenue_usd DESC;

------------------------------------------------------------
-- CATEGORY 5: GEOGRAPHY KPIs
------------------------------------------------------------

-- 5.1 Revenue by Country
SELECT
    g.country,
    f.channel,
    COUNT(*)                               AS order_lines,
    ROUND(SUM(f.total_amount_recalc_usd), 2)      AS total_revenue_usd,
    ROUND(SUM(f.total_amount_recalc_usd)
        / COUNT(DISTINCT f.order_id), 2) AS aov_usd,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER(), 2) AS pct_of_total_revenue
FROM gold.fact_orders f
JOIN gold.dim_geography g ON f.geography_key = g.geography_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND g.country != 'N/A'
GROUP BY g.country, f.channel
ORDER BY total_revenue_usd DESC;

-- 5.2 Orders by Country (combined channels)
SELECT
    g.country,
    COUNT(DISTINCT f.order_id)             AS total_orders,
    SUM(f.quantity)                        AS total_units,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd
FROM gold.fact_orders f
JOIN gold.dim_geography g ON f.geography_key = g.geography_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND g.country != 'N/A'
GROUP BY g.country
ORDER BY total_revenue_usd DESC;

------------------------------------------------------------
-- CATEGORY 6: OPERATIONAL HEALTH KPIs
------------------------------------------------------------

-- 6.1 Return Rate and Cancellation Rate
SELECT
    COUNT(*)                                AS total_order_lines,

    SUM(CASE WHEN order_status = 'Returned'
        THEN 1 ELSE 0 END)                  AS returned_lines,
    ROUND(SUM(CASE WHEN order_status = 'Returned'
        THEN 1 ELSE 0 END) * 100.0
        / COUNT(*), 2)                      AS return_rate_pct,

    SUM(CASE WHEN order_status = 'Cancelled'
        THEN 1 ELSE 0 END)                  AS cancelled_lines,
    ROUND(SUM(CASE WHEN order_status = 'Cancelled'
        THEN 1 ELSE 0 END) * 100.0
        / COUNT(*), 2)                      AS cancellation_rate_pct
FROM gold.fact_orders;

-- 6.2 Return and Cancellation Rate by Channel
SELECT
    channel,
    COUNT(*)                                AS total_order_lines,
    ROUND(SUM(CASE WHEN order_status = 'Returned'
        THEN 1 ELSE 0 END) * 100.0
        / COUNT(*), 2)                      AS return_rate_pct,
    ROUND(SUM(CASE WHEN order_status = 'Cancelled'
        THEN 1 ELSE 0 END) * 100.0
        / COUNT(*), 2)                      AS cancellation_rate_pct
FROM gold.fact_orders
GROUP BY channel
ORDER BY channel;

-- 6.3 Data Quality Flag Summary
SELECT
    COUNT(*) AS total_rows,

    SUM(CAST(is_negative_price AS INT)) AS negative_price_rows,
    ROUND(
        SUM(CAST(is_negative_price AS INT)) * 100.0 / COUNT(*),
    2) AS negative_price_pct,

    SUM(CAST(is_total_mismatch AS INT)) AS mismatch_rows,
    ROUND(
        SUM(CAST(is_total_mismatch AS INT)) * 100.0 / COUNT(*),
    2) AS mismatch_pct,

    COUNT(*) - SUM(CAST(is_negative_price AS INT)) AS clean_rows,
    ROUND(
        (COUNT(*) - SUM(CAST(is_negative_price AS INT))) * 100.0 / COUNT(*),
    2) AS clean_row_pct
FROM gold.fact_orders;

-- 6.4 Data Quality by Channel
SELECT
    channel,
    COUNT(*) AS total_rows,

    ROUND(
        SUM(CAST(is_negative_price AS INT)) * 100.0
        / COUNT(*), 2
    ) AS negative_price_pct,

    ROUND(
        SUM(CAST(is_total_mismatch AS INT)) * 100.0
        / COUNT(*), 2
    ) AS mismatch_pct

FROM gold.fact_orders
GROUP BY channel
ORDER BY channel;


/********************************************************************************************
 SCRIPT NAME : GOLD LAYER — ANALYTICAL DELIVERABLES
 DESCRIPTION :
     FOUR ANALYTICAL DELIVERABLES FOR SHOPSPHERE
     1. RFM CUSTOMER SEGMENTATION
     2. MARKET BASKET ANALYSIS
     3. PROMO CODE EFFECTIVENESS
     4. $500K AD SPEND RECOMMENDATION
 NOTE        : ALL REVENUE FIGURES USE total_amount_recalc_usd
               NEGATIVE PRICE ROWS EXCLUDED THROUGHOUT
               CANCELLED AND RETURNED LINES EXCLUDED THROUGHOUT
********************************************************************************************/

/********************************************************************************************
 DELIVERABLE 1 — RFM CUSTOMER SEGMENTATION
 LOGIC:
     R (Recency)  : Days since last order — lower is better
     F (Frequency): Total number of orders — higher is better
     M (Monetary) : Total spend in USD — higher is better
     Recency and Monetary scored 1–5 using NTILE(5)
     Frequency scored by order count: 1, 2, 3, 4, 5 or more. NTILE would give
     customers with the same number of orders different scores
     Combined into RFM segment labels
********************************************************************************************/
GO

-- ── STEP 1 to 3: Raw values, scores and segment labels ────────────────
-- Saved as a view so every RFM query uses the same segments
CREATE OR ALTER VIEW gold.vw_rfm_segments AS

WITH rfm_base AS (
    SELECT
        f.customer_key,
        c.customer_email,
        c.preferred_channel,
        MAX(d.full_date)                        AS last_order_date,
        DATEDIFF(DAY, MAX(d.full_date),
            CAST('2024-12-31' AS DATE))         AS recency_days,
        COUNT(DISTINCT f.order_id)              AS frequency,
        ROUND(SUM(f.total_amount_recalc_usd), 2) AS monetary_usd
    FROM gold.fact_orders f
    JOIN gold.dim_customer c ON f.customer_key  = c.customer_key
    JOIN gold.dim_date d     ON f.date_key       = d.date_key
    WHERE f.is_negative_price = 0
      AND f.is_net_sale       = 1
      AND c.is_guest          = 0
    GROUP BY f.customer_key, c.customer_email, c.preferred_channel
),
rfm_scores AS (
    SELECT
        customer_key,
        customer_email,
        preferred_channel,
        last_order_date,
        recency_days,
        frequency,
        monetary_usd,

        -- Recency: lower days = higher score (email keeps ties repeatable)
        NTILE(5) OVER (ORDER BY recency_days DESC, customer_email) AS r_score,

        -- Frequency: one point per order, up to 5
        CASE WHEN frequency >= 5 THEN 5 ELSE frequency END       AS f_score,

        -- Monetary: higher spend = higher score
        NTILE(5) OVER (ORDER BY monetary_usd ASC, customer_email)  AS m_score
    FROM rfm_base
)
SELECT
    customer_key,
    customer_email,
    preferred_channel,
    last_order_date,
    recency_days,
    frequency,
    monetary_usd,
    r_score,
    f_score,
    m_score,
    CAST(r_score AS NVARCHAR)
        + CAST(f_score AS NVARCHAR)
        + CAST(m_score AS NVARCHAR)             AS rfm_score,

    -- Segment assignment based on RFM pattern
    CASE
        WHEN r_score = 5 AND f_score >= 4 AND m_score >= 4
            THEN 'Champion'
        WHEN r_score >= 4 AND f_score >= 3
            THEN 'Loyal'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3
            THEN 'Potential Loyalist'
        WHEN r_score >= 4 AND f_score <= 2
            THEN 'Recent Buyer'
        WHEN r_score = 3 AND f_score <= 3
            THEN 'Needs Attention'
        WHEN r_score = 2 AND f_score >= 2
            THEN 'At Risk'
        WHEN r_score <= 2 AND f_score <= 2 AND m_score >= 3
            THEN 'Win Back'
        WHEN r_score = 1 AND f_score = 1
            THEN 'Lost'
        ELSE 'Hibernating'
    END                                         AS segment,

    -- One-time buyers are a separate cut: they appear in several segments
    CASE WHEN frequency = 1 THEN 'One-Time' ELSE 'Repeat' END
                                                AS buyer_type
FROM rfm_scores;
GO

-- ── STEP 4: Full customer-level RFM output ────────────────────────────
SELECT
    customer_key,
    customer_email,
    preferred_channel,
    last_order_date,
    recency_days,
    frequency,
    monetary_usd,
    r_score,
    f_score,
    m_score,
    rfm_score,
    segment,
    buyer_type
FROM gold.vw_rfm_segments
ORDER BY monetary_usd DESC;

-- ── STEP 5: Segment summary ───────────────────────────────────────────
SELECT
    segment,
    COUNT(*)                                    AS customer_count,
    ROUND(COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER(), 2)              AS pct_of_customers,
    ROUND(AVG(recency_days), 0)                 AS avg_recency_days,
    ROUND(AVG(CAST(frequency AS FLOAT)), 1)     AS avg_frequency,
    ROUND(AVG(monetary_usd), 2)                 AS avg_monetary_usd,
    ROUND(SUM(monetary_usd), 2)                 AS total_revenue_usd,
    ROUND(SUM(monetary_usd) * 100.0
        / SUM(SUM(monetary_usd)) OVER(), 2)     AS pct_of_revenue
FROM gold.vw_rfm_segments
GROUP BY segment
ORDER BY total_revenue_usd DESC;

-- ── STEP 6: Segment breakdown by preferred channel ────────────────────
SELECT
    preferred_channel,
    segment,
    COUNT(*)                                    AS customer_count,
    ROUND(SUM(monetary_usd), 2)                 AS total_revenue_usd
FROM gold.vw_rfm_segments
GROUP BY preferred_channel, segment
ORDER BY preferred_channel, customer_count DESC;

-- ── STEP 7: Segment breakdown by country ──────────────────────────────
-- A customer with orders in two countries is counted in each
SELECT
    g.country,
    s.segment,
    COUNT(DISTINCT s.customer_key)              AS customer_count,
    ROUND(SUM(f.total_amount_recalc_usd), 2)    AS total_revenue_usd
FROM gold.vw_rfm_segments s
JOIN gold.fact_orders f   ON s.customer_key  = f.customer_key
JOIN gold.dim_geography g ON f.geography_key = g.geography_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale       = 1
GROUP BY g.country, s.segment
ORDER BY g.country, total_revenue_usd DESC;

-- ── STEP 8: One-time vs repeat buyers ─────────────────────────────────
SELECT
    buyer_type,
    COUNT(*)                                    AS customer_count,
    ROUND(COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER(), 2)              AS pct_of_customers,
    ROUND(AVG(monetary_usd), 2)                 AS avg_monetary_usd,
    ROUND(SUM(monetary_usd), 2)                 AS total_revenue_usd,
    ROUND(SUM(monetary_usd) * 100.0
        / SUM(SUM(monetary_usd)) OVER(), 2)     AS pct_of_revenue
FROM gold.vw_rfm_segments
GROUP BY buyer_type
ORDER BY customer_count DESC;


/********************************************************************************************
 DELIVERABLE 2 — MARKET BASKET ANALYSIS
 LOGIC:
     Find products most frequently purchased together
     within the same website order.
     Uses self-join on order_id to generate product pairs.
     Calculates support, confidence, and lift.

     Support    : How often the pair appears together
     Confidence : Given product A, how often is B also bought
     Lift       : How much more likely vs random chance
                  Lift > 1 = positive association
********************************************************************************************/

-- ── STEP 1: Product pair frequency ───────────────────────────────────
-- Saved as a view so the bundle recommendation reuses the same figures
GO
CREATE OR ALTER VIEW gold.vw_basket_pairs AS

WITH website_baskets AS (
    -- Only website orders have multi-item baskets
    SELECT
        f.order_id,
        p.product_id,
        p.product_name,
        p.category
    FROM gold.fact_orders f
    JOIN gold.dim_product p ON f.product_key = p.product_key
    WHERE f.channel           = 'Website'
      AND f.is_negative_price = 0
      AND f.is_net_sale = 1
),

-- Self join to get all product pairs within same order
product_pairs AS (
    SELECT
        a.order_id,
        a.product_id    AS product_a_id,
        a.product_name  AS product_a_name,
        a.category      AS category_a,
        b.product_id    AS product_b_id,
        b.product_name  AS product_b_name,
        b.category      AS category_b
    FROM website_baskets a
    JOIN website_baskets b
        ON  a.order_id   = b.order_id
        AND a.product_id < b.product_id  -- avoid duplicates and self-pairs
),

-- Count how often each pair appears
pair_counts AS (
    SELECT
        product_a_id,
        product_a_name,
        category_a,
        product_b_id,
        product_b_name,
        category_b,
        COUNT(DISTINCT order_id)            AS pair_frequency
    FROM product_pairs
    GROUP BY
        product_a_id, product_a_name, category_a,
        product_b_id, product_b_name, category_b
),

-- Total orders on website for support calculation
total_orders AS (
    SELECT COUNT(DISTINCT order_id) AS n
    FROM gold.fact_orders
    WHERE channel           = 'Website'
      AND is_negative_price = 0
      AND is_net_sale = 1
),

-- Individual product frequencies for confidence + lift
product_freq AS (
    SELECT
        p.product_id,
        COUNT(DISTINCT f.order_id)          AS product_frequency
    FROM gold.fact_orders f
    JOIN gold.dim_product p ON f.product_key = p.product_key
    WHERE f.channel           = 'Website'
      AND f.is_negative_price = 0
      AND f.is_net_sale = 1
    GROUP BY p.product_id
)

-- ── STEP 2: Final output with support, confidence, lift ───────────────
SELECT
    pc.product_a_id,
    pc.product_a_name,
    pc.category_a,
    pc.product_b_id,
    pc.product_b_name,
    pc.category_b,
    pc.pair_frequency,

    -- Expected orders if the two products were unrelated
    ROUND(pfa.product_frequency * 1.0
        * pfb.product_frequency / t.n, 1)   AS expected_frequency,

    -- Support: % of orders containing both products
    ROUND(pc.pair_frequency * 100.0
        / t.n, 4)                           AS support_pct,

    -- Confidence A→B: given A, how often B appears
    ROUND(pc.pair_frequency * 100.0
        / pfa.product_frequency, 2)         AS confidence_a_to_b_pct,

    -- Confidence B→A: given B, how often A appears
    ROUND(pc.pair_frequency * 100.0
        / pfb.product_frequency, 2)         AS confidence_b_to_a_pct,

    -- Lift: > 1 means positive association
    ROUND(
        (pc.pair_frequency * 1.0 / t.n)
        /
        (
            (pfa.product_frequency * 1.0 / t.n)
            * (pfb.product_frequency * 1.0 / t.n)
        )
    , 4)                                    AS lift

FROM pair_counts pc
CROSS JOIN total_orders t
JOIN product_freq pfa ON pc.product_a_id = pfa.product_id
JOIN product_freq pfb ON pc.product_b_id = pfb.product_id;
GO

SELECT TOP 50 *
FROM gold.vw_basket_pairs
ORDER BY lift DESC, pair_frequency DESC;

-- Top 5 product combinations for campaign bundling
SELECT TOP 5
    product_a_name,
    product_b_name,
    pair_frequency,
    expected_frequency,
    support_pct,
    confidence_a_to_b_pct,
    confidence_b_to_a_pct,
    lift
FROM gold.vw_basket_pairs
ORDER BY lift DESC, pair_frequency DESC;

-- ── STEP 3: Cross-category pair analysis ─────────────────────────────
-- Which category combinations appear most together
WITH website_baskets AS (
    SELECT
        f.order_id,
        p.category
    FROM gold.fact_orders f
    JOIN gold.dim_product p ON f.product_key = p.product_key
    WHERE f.channel           = 'Website'
      AND f.is_negative_price = 0
      AND f.is_net_sale = 1
),
category_pairs AS (
    SELECT
        a.order_id,
        a.category AS category_a,
        b.category AS category_b
    FROM website_baskets a
    JOIN website_baskets b
        ON  a.order_id  = b.order_id
        AND a.category  < b.category
)
SELECT
    category_a,
    category_b,
    COUNT(DISTINCT order_id)                AS pair_frequency,
    ROUND(COUNT(DISTINCT order_id) * 100.0
        / (SELECT COUNT(DISTINCT order_id)
           FROM gold.fact_orders
           WHERE channel = 'Website'
             AND is_negative_price = 0
             AND is_net_sale = 1)
    , 2)                                    AS support_pct
FROM category_pairs
GROUP BY category_a, category_b
ORDER BY pair_frequency DESC;

-- ── STEP 4: Average basket size and value on website ─────────────────
SELECT
    COUNT(DISTINCT f.order_id)              AS total_orders,
    ROUND(
        CAST(COUNT(*) AS FLOAT)
        / COUNT(DISTINCT f.order_id)
    , 2)                                    AS avg_lines_per_basket,
    ROUND(
        SUM(f.total_amount_recalc_usd)
        / COUNT(DISTINCT f.order_id)
    , 2)                                    AS avg_basket_value_usd,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd
FROM gold.fact_orders f
WHERE f.channel           = 'Website'
  AND f.is_negative_price = 0
  AND f.is_net_sale = 1;


/********************************************************************************************
 DELIVERABLE 3 — PROMO CODE EFFECTIVENESS
 LOGIC:
     Compare orders with vs without promo codes on the app.
     Measure: redemption rate, AOV impact, revenue contribution,
     revenue per promo type, and whether promos drive
     incremental value or just discount existing buyers.
********************************************************************************************/

-- ── 3.1 Overall promo vs non-promo comparison ─────────────────────────
SELECT
    CASE
        WHEN pr.promo_code = 'NO PROMO' THEN 'No Promo'
        ELSE 'Promo Applied'
    END                                     AS promo_applied,
    COUNT(*)                                AS order_lines,
    ROUND(COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER(), 2)          AS pct_of_orders,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)       AS aov_usd,
    ROUND(AVG(CAST(f.quantity AS FLOAT)),2) AS avg_quantity
FROM gold.fact_orders f
JOIN gold.dim_promo pr ON f.promo_key = pr.promo_key
WHERE f.channel           = 'Mobile App'
  AND f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY
    CASE
        WHEN pr.promo_code = 'NO PROMO' THEN 'No Promo'
        ELSE 'Promo Applied'
    END;

-- ── 3.2 Revenue and AOV by promo code ────────────────────────────────
SELECT
    pr.promo_code,
    pr.promo_type,
    pr.discount_pct,
    COUNT(*)                                AS redemptions,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)       AS aov_usd,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd))
            OVER(), 2)                      AS pct_of_promo_revenue
FROM gold.fact_orders f
JOIN gold.dim_promo pr ON f.promo_key = pr.promo_key
WHERE f.channel           = 'Mobile App'
  AND f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND pr.promo_code       != 'NO PROMO'
GROUP BY pr.promo_code, pr.promo_type, pr.discount_pct
ORDER BY total_revenue_usd DESC;

-- ── 3.3 Revenue and AOV by promo type ────────────────────────────────
SELECT
    pr.promo_type,
    COUNT(*)                                AS redemptions,
    COUNT(DISTINCT f.customer_key)          AS unique_customers,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)       AS aov_usd,
    -- estimate only: the source records no discount, so this applies the
    -- percentage in the code name to goods value (codes without one count as 0)
    ROUND(SUM(
        f.total_amount_recalc_usd
            * (f.quantity * f.unit_price)
            / NULLIF(f.quantity * f.unit_price + f.shipping_cost, 0)
            * ISNULL(pr.discount_pct, 0) / 100
    ), 2)                                   AS estimated_face_value_usd
FROM gold.fact_orders f
JOIN gold.dim_promo pr ON f.promo_key = pr.promo_key
WHERE f.channel           = 'Mobile App'
  AND f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND pr.promo_code       != 'NO PROMO'
GROUP BY pr.promo_type
ORDER BY total_revenue_usd DESC;

-- ── 3.4 Promo effectiveness by product category ───────────────────────
SELECT
    p.category,
    pr.promo_type,
    COUNT(*)                                AS redemptions,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)       AS aov_usd
FROM gold.fact_orders f
JOIN gold.dim_promo   pr ON f.promo_key   = pr.promo_key
JOIN gold.dim_product p  ON f.product_key = p.product_key
WHERE f.channel           = 'Mobile App'
  AND f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND pr.promo_code       != 'NO PROMO'
GROUP BY p.category, pr.promo_type
ORDER BY p.category, total_revenue_usd DESC;

-- ── 3.5 Margin impact: does a promo code reduce net revenue per order? ─
-- Recorded: what the source shows. After face value: what an order would be
-- worth if the percentage in the code name had been taken off the goods value
WITH promo_orders AS (
    SELECT
        CASE
            WHEN pr.promo_code = 'NO PROMO' THEN 'No Promo'
            ELSE 'Promo Applied'
        END                                 AS promo_applied,
        f.order_id,
        f.total_amount_recalc_usd           AS net_revenue_usd,
        f.total_amount_recalc_usd
            * (f.quantity * f.unit_price)
            / NULLIF(f.quantity * f.unit_price + f.shipping_cost, 0)
            * ISNULL(pr.discount_pct, 0) / 100
                                            AS face_value_usd
    FROM gold.fact_orders f
    JOIN gold.dim_promo pr ON f.promo_key = pr.promo_key
    WHERE f.channel           = 'Mobile App'
      AND f.is_negative_price = 0
      AND f.is_net_sale       = 1
)
SELECT
    promo_applied,
    COUNT(DISTINCT order_id)                AS total_orders,
    ROUND(SUM(net_revenue_usd)
        / COUNT(DISTINCT order_id), 2) AS recorded_revenue_per_order_usd,
    ROUND(SUM(face_value_usd), 2)           AS estimated_face_value_usd,
    ROUND(SUM(net_revenue_usd - face_value_usd)
        / COUNT(DISTINCT order_id), 2) AS revenue_per_order_after_face_value_usd
FROM promo_orders
GROUP BY promo_applied;

-- ── 3.6 Promo usage by customer spend tier (guest checkouts excluded) ──
-- High value customers (top 20% spend) vs everyone else
WITH customer_spend AS (
    SELECT
        f.customer_key,
        ROUND(SUM(f.total_amount_recalc_usd), 2)   AS total_spend,
        NTILE(5) OVER (
            ORDER BY SUM(f.total_amount_recalc_usd) ASC, MIN(c.customer_email)
        )                                   AS spend_tier
    FROM gold.fact_orders f
    JOIN gold.dim_customer c ON f.customer_key = c.customer_key
    WHERE f.channel           = 'Mobile App'
      AND f.is_negative_price = 0
      AND f.is_net_sale = 1
      AND c.is_guest          = 0
    GROUP BY f.customer_key
)
SELECT
    CASE
        WHEN cs.spend_tier = 5 THEN 'High Value (Top 20%)'
        WHEN cs.spend_tier = 4 THEN 'Mid-High Value'
        WHEN cs.spend_tier = 3 THEN 'Mid Value'
        ELSE 'Low Value (Bottom 40%)'
    END                                     AS customer_tier,
    CASE
        WHEN pr.promo_code = 'NO PROMO' THEN 'No Promo'
        ELSE 'Promo Applied'
    END                                     AS promo_applied,
    COUNT(*)                                AS order_lines,
    ROUND(AVG(f.total_amount_recalc_usd), 2)       AS aov_usd,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd
FROM gold.fact_orders f
JOIN gold.dim_promo pr    ON f.promo_key    = pr.promo_key
JOIN customer_spend cs    ON f.customer_key = cs.customer_key
WHERE f.channel           = 'Mobile App'
  AND f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY
    CASE
        WHEN cs.spend_tier = 5 THEN 'High Value (Top 20%)'
        WHEN cs.spend_tier = 4 THEN 'Mid-High Value'
        WHEN cs.spend_tier = 3 THEN 'Mid Value'
        ELSE 'Low Value (Bottom 40%)'
    END,
    CASE
        WHEN pr.promo_code = 'NO PROMO' THEN 'No Promo'
        ELSE 'Promo Applied'
    END
ORDER BY customer_tier, promo_applied;


/********************************************************************************************
 DELIVERABLE 4 — $500K AD SPEND RECOMMENDATION
 LOGIC:
     Build a data-driven allocation across:
     - Channel (Website vs Mobile App)
     - Geography (US / UK / Germany / France)
     - Device (iOS vs Android)
     - Category (which products to push)
     - Customer segment (who to target)
     Sections 4.1 to 4.4 and 4.7 are separate views of the same $500,000.
     Section 4.9 is the recommended allocation of the $500,000.
     Section 4.11 answers the executive question in one table.
********************************************************************************************/

-- ── 4.1 Revenue share by channel → channel budget split ──────────────
SELECT
    channel,
    COUNT(DISTINCT order_id)                AS total_orders,
    ROUND(SUM(total_amount_recalc_usd), 2)         AS total_revenue_usd,
    ROUND(SUM(total_amount_recalc_usd) * 100.0
        / SUM(SUM(total_amount_recalc_usd)) OVER()
    , 2)                                    AS revenue_share_pct,
    ROUND(SUM(total_amount_recalc_usd) * 100.0
        / SUM(SUM(total_amount_recalc_usd)) OVER()
        * 500000 / 100
    , 0)                                    AS recommended_budget_usd
FROM gold.fact_orders
WHERE is_negative_price = 0
  AND is_net_sale = 1
GROUP BY channel
ORDER BY total_revenue_usd DESC;

-- ── 4.2 Revenue share by geography → market budget split ─────────────
SELECT
    g.country,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER()
    , 2)                                    AS revenue_share_pct,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER()
        * 500000 / 100
    , 0)                                    AS recommended_budget_usd
FROM gold.fact_orders f
JOIN gold.dim_geography g ON f.geography_key = g.geography_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND g.country != 'N/A'
GROUP BY g.country
ORDER BY total_revenue_usd DESC;

-- ── 4.3 Revenue and AOV by device type → iOS vs Android split ────────
SELECT
    dv.device_type,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    COUNT(DISTINCT f.customer_key)          AS unique_customers,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)       AS aov_usd,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER()
    , 2)                                    AS revenue_share_pct,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER()
        * 500000 / 100
    , 0)                                    AS recommended_budget_usd
FROM gold.fact_orders f
JOIN gold.dim_device dv ON f.device_key = dv.device_key
WHERE f.channel           = 'Mobile App'
  AND f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND dv.device_type      != 'N/A'
GROUP BY dv.device_type
ORDER BY total_revenue_usd DESC;

-- ── 4.4 Revenue by category → which products to push ─────────────────
SELECT
    p.category,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(AVG(f.total_amount_recalc_usd), 2)       AS avg_line_value_usd,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER()
    , 2)                                    AS revenue_share_pct,
    ROUND(SUM(f.total_amount_recalc_usd) * 100.0
        / SUM(SUM(f.total_amount_recalc_usd)) OVER()
        * 500000 / 100
    , 0)                                    AS category_budget_usd
FROM gold.fact_orders f
JOIN gold.dim_product p ON f.product_key = p.product_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
GROUP BY p.category
ORDER BY total_revenue_usd DESC;

-- ── 4.5 Cross-channel customer value ─────────────────────────────────
-- Cross-channel customers vs single-channel: are they worth more?
SELECT
    c.preferred_channel,
    COUNT(DISTINCT f.customer_key)          AS unique_customers,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    ROUND(SUM(f.total_amount_recalc_usd), 2)       AS total_revenue_usd,
    ROUND(SUM(f.total_amount_recalc_usd)
        / COUNT(DISTINCT f.order_id), 2) AS aov_usd,
    ROUND(
        SUM(f.total_amount_recalc_usd)
        / COUNT(DISTINCT f.customer_key)
    , 2)                                    AS revenue_per_customer_usd
FROM gold.fact_orders f
JOIN gold.dim_customer c ON f.customer_key = c.customer_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale = 1
  AND c.is_guest          = 0
GROUP BY c.preferred_channel
ORDER BY revenue_per_customer_usd DESC;

-- ── 4.6 High value customer geography ────────────────────────────────
-- Where do our best customers live?
WITH customer_value AS (
    SELECT
        f.customer_key,
        g.country,
        ROUND(SUM(f.total_amount_recalc_usd), 2)   AS total_spend,
        NTILE(5) OVER (
            ORDER BY SUM(f.total_amount_recalc_usd) ASC, MIN(c.customer_email)
        )                                   AS spend_tier
    FROM gold.fact_orders f
    JOIN gold.dim_geography g ON f.geography_key = g.geography_key
    JOIN gold.dim_customer c  ON f.customer_key  = c.customer_key
    WHERE f.is_negative_price = 0
      AND f.is_net_sale = 1
      AND c.is_guest = 0
      AND g.country != 'N/A'
    GROUP BY f.customer_key, g.country
)
SELECT
    country,
    COUNT(*)                                AS total_customers,
    SUM(CASE WHEN spend_tier = 5
        THEN 1 ELSE 0 END)                  AS high_value_customers,
    ROUND(SUM(CASE WHEN spend_tier = 5
        THEN 1 ELSE 0 END) * 100.0
        / COUNT(*), 2)                      AS high_value_pct,
    ROUND(AVG(total_spend), 2)              AS avg_customer_spend_usd
FROM customer_value
GROUP BY country
ORDER BY high_value_customers DESC;

-- ── 4.7 Budget view by channel, geography and category ────────────────
-- Three separate views of the same $500,000: do not add them together
SELECT
    allocation_dimension,
    segment,
    revenue_share_pct,
    recommended_spend_usd,
    rationale
FROM (

    -- Channel
    SELECT
        'Channel'               AS allocation_dimension,
        channel                 AS segment,
        ROUND(SUM(total_amount_recalc_usd) * 100.0
            / SUM(SUM(total_amount_recalc_usd)) OVER(), 2)
                                AS revenue_share_pct,
        ROUND(SUM(total_amount_recalc_usd) * 100.0
            / SUM(SUM(total_amount_recalc_usd)) OVER()
            * 500000 / 100, 0)  AS recommended_spend_usd,
        'Revenue-proportional channel split' AS rationale
    FROM gold.fact_orders
    WHERE is_negative_price = 0
      AND is_net_sale = 1
    GROUP BY channel

    UNION ALL

    -- Geography
    SELECT
        'Geography',
        g.country,
        ROUND(SUM(f.total_amount_recalc_usd) * 100.0
            / SUM(SUM(f.total_amount_recalc_usd)) OVER(), 2),
        ROUND(SUM(f.total_amount_recalc_usd) * 100.0
            / SUM(SUM(f.total_amount_recalc_usd)) OVER()
            * 500000 / 100, 0),
        'Revenue-proportional market allocation'
    FROM gold.fact_orders f
    JOIN gold.dim_geography g ON f.geography_key = g.geography_key
    WHERE f.is_negative_price = 0
      AND f.is_net_sale = 1
      AND g.country != 'N/A'
    GROUP BY g.country

    UNION ALL

    -- Category
    SELECT
        'Category',
        p.category,
        ROUND(SUM(f.total_amount_recalc_usd) * 100.0
            / SUM(SUM(f.total_amount_recalc_usd)) OVER(), 2),
        ROUND(SUM(f.total_amount_recalc_usd) * 100.0
            / SUM(SUM(f.total_amount_recalc_usd)) OVER()
            * 500000 / 100, 0),
        'Push highest revenue categories'
    FROM gold.fact_orders f
    JOIN gold.dim_product p ON f.product_key = p.product_key
    WHERE f.is_negative_price = 0
      AND f.is_net_sale = 1
    GROUP BY p.category

) recommendations
ORDER BY allocation_dimension, revenue_share_pct DESC;

-- ── 4.8 Who to target → repeat buyers worth keeping or winning back ───
-- Target group: Champion, Loyal, Potential Loyalist and At Risk
SELECT
    s.segment,
    COUNT(*)                                AS customers,
    SUM(CASE WHEN s.preferred_channel = 'Both'
        THEN 1 ELSE 0 END)                  AS buys_on_both_channels,
    ROUND(AVG(CAST(s.frequency AS FLOAT)), 1) AS avg_orders,
    ROUND(AVG(s.recency_days), 0)           AS avg_recency_days,
    ROUND(AVG(s.monetary_usd), 2)           AS avg_spend_usd,
    ROUND(SUM(s.monetary_usd), 2)           AS total_revenue_usd,
    ROUND(SUM(s.monetary_usd) * 100.0
        / (SELECT SUM(monetary_usd) FROM gold.vw_rfm_segments)
    , 2)                                    AS pct_of_customer_revenue
FROM gold.vw_rfm_segments s
WHERE s.segment IN ('Champion', 'Loyal', 'Potential Loyalist', 'At Risk')
GROUP BY s.segment
ORDER BY total_revenue_usd DESC;

-- ── 4.9 Recommended allocation → $500,000, rounded to the dollar ──────
-- Budget follows where the target group already spends, by segment and channel
-- Past revenue is not a forecast of ad return: the data holds no ad costs
SELECT
    CASE WHEN GROUPING(s.segment) = 1 THEN 'TOTAL'
         ELSE s.segment END                 AS segment,
    CASE WHEN GROUPING(f.channel) = 1 THEN 'All'
         ELSE f.channel END                 AS channel,
    COUNT(DISTINCT f.customer_key)          AS customers,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    ROUND(SUM(f.total_amount_recalc_usd), 2) AS total_revenue_usd,
    ROUND(SUM(f.total_amount_recalc_usd) * 500000.0
        / (SELECT SUM(x.total_amount_recalc_usd)
           FROM gold.fact_orders x
           JOIN gold.vw_rfm_segments y ON x.customer_key = y.customer_key
           WHERE x.is_negative_price = 0
             AND x.is_net_sale       = 1
             AND y.segment IN ('Champion', 'Loyal', 'Potential Loyalist', 'At Risk'))
    , 0)                                    AS recommended_spend_usd
FROM gold.fact_orders f
JOIN gold.vw_rfm_segments s ON f.customer_key = s.customer_key
WHERE f.is_negative_price = 0
  AND f.is_net_sale       = 1
  AND s.segment IN ('Champion', 'Loyal', 'Potential Loyalist', 'At Risk')
GROUP BY GROUPING SETS ((s.segment, f.channel), (f.channel), ())
ORDER BY GROUPING(s.segment), GROUPING(f.channel), s.segment, f.channel;

-- ── 4.10 Which bundles to test → top 5 pairs by lift ──────────────────
-- Each pair appears in very few orders: run these as tests, not as proven demand
SELECT TOP 5
    product_a_name + ' + ' + product_b_name AS bundle,
    pair_frequency,
    expected_frequency,
    support_pct,
    confidence_a_to_b_pct,
    lift
FROM gold.vw_basket_pairs
ORDER BY lift DESC, pair_frequency DESC;

-- ── 4.11 Final answer to the executive question ───────────────────────
WITH target AS (
    SELECT
        COUNT(*)                            AS customers,
        SUM(monetary_usd)                   AS revenue,
        SUM(CASE WHEN preferred_channel = 'Both'
            THEN 1 ELSE 0 END)              AS both_channels
    FROM gold.vw_rfm_segments
    WHERE segment IN ('Champion', 'Loyal', 'Potential Loyalist', 'At Risk')
),
all_customers AS (
    SELECT
        COUNT(*)                            AS customers,
        SUM(monetary_usd)                   AS revenue
    FROM gold.vw_rfm_segments
),
target_channel AS (
    SELECT
        SUM(CASE WHEN f.channel = 'Website'
            THEN f.total_amount_recalc_usd ELSE 0 END)
            / SUM(f.total_amount_recalc_usd) AS web_share
    FROM gold.fact_orders f
    JOIN gold.vw_rfm_segments s ON f.customer_key = s.customer_key
    WHERE f.is_negative_price = 0
      AND f.is_net_sale       = 1
      AND s.segment IN ('Champion', 'Loyal', 'Potential Loyalist', 'At Risk')
),
top_bundle AS (
    SELECT TOP 1
        product_a_name + ' + ' + product_b_name AS bundle,
        pair_frequency,
        lift
    FROM gold.vw_basket_pairs
    ORDER BY lift DESC, pair_frequency DESC
),
promo AS (
    SELECT
        AVG(CASE WHEN pr.promo_code != 'NO PROMO'
            THEN f.total_amount_recalc_usd END) AS with_promo,
        AVG(CASE WHEN pr.promo_code = 'NO PROMO'
            THEN f.total_amount_recalc_usd END) AS without_promo
    FROM gold.fact_orders f
    JOIN gold.dim_promo pr ON f.promo_key = pr.promo_key
    WHERE f.channel           = 'Mobile App'
      AND f.is_negative_price = 0
      AND f.is_net_sale       = 1
)
SELECT
    1                                       AS step,
    'Who to target'                         AS question,
    'Champion, Loyal, Potential Loyalist and At Risk customers' AS recommendation,
    CONCAT(t.customers, ' customers (',
        CAST(t.customers * 100.0 / a.customers AS DECIMAL(5,1)), '%) bring in ',
        CAST(t.revenue * 100.0 / a.revenue AS DECIMAL(5,1)),
        '% of identified customer revenue; ', t.both_channels,
        ' of them buy on both channels')    AS evidence
FROM target t
CROSS JOIN all_customers a

UNION ALL

SELECT
    2,
    'Which channel',
    CONCAT('Website $', CAST(ROUND(web_share * 500000, 0) AS INT),
        ', Mobile App $', 500000 - CAST(ROUND(web_share * 500000, 0) AS INT)),
    CONCAT('Website share of target group revenue: ',
        CAST(web_share * 100 AS DECIMAL(5,1)), '%')
FROM target_channel

UNION ALL

SELECT
    3,
    'Which bundles',
    CONCAT('Test the top 5 pairs, starting with ', bundle),
    CONCAT('Bought together in only ', pair_frequency, ' orders; lift ',
        CAST(lift AS DECIMAL(5,2)))
FROM top_bundle

UNION ALL

SELECT
    4,
    'Promo codes',
    'Do not use blanket codes; test them on a small group and record the discount',
    CONCAT('App orders average $', CAST(with_promo AS DECIMAL(10,2)),
        ' with a code and $', CAST(without_promo AS DECIMAL(10,2)), ' without')
FROM promo
ORDER BY step;

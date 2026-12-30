# Data Dictionary

Every column in the `ShopSphereDB` database, taken from the table definitions in the SQL scripts. The [cleaning log](data_cleaning_log.md) explains how values change between layers.

- [Bronze](#bronze-raw-data)
- [Silver](#silver-clean-data)
- [Gold](#gold-star-schema)
- [Views](#views)

## Bronze: raw data

Every column is stored as text and holds the source value unchanged, including errors.

### `bronze.website_orders`

50,500 rows, from `website_orders.csv`.

| Column | Type | Description |
|---|---|---|
| `order_id` | NVARCHAR(50) | Order number from the source. One website order can have several lines |
| `order_date` | NVARCHAR(50) | Order date in 5 formats |
| `customer_email` | NVARCHAR(100) | Email in mixed case |
| `customer_name` | NVARCHAR(100) | Customer name, blank in 5.21% of rows |
| `product_id` | NVARCHAR(50) | Product code in mixed formats |
| `product_name` | NVARCHAR(100) | Product name |
| `category` | NVARCHAR(50) | Product category |
| `quantity` | NVARCHAR(50) | Units on the line |
| `unit_price` | NVARCHAR(50) | Price per unit, sometimes negative |
| `total_amount` | NVARCHAR(50) | Line total stated by the source, original currency |
| `discount` | NVARCHAR(50) | Discount amount, website only |
| `shipping_cost` | NVARCHAR(50) | Delivery fee, original currency |
| `order_status` | NVARCHAR(50) | Status in 24 spellings |
| `payment_method` | NVARCHAR(50) | Payment method |
| `shipping_address` | NVARCHAR(255) | Street address, blank in 5.08% of rows |
| `country` | NVARCHAR(50) | Customer country |
| `currency` | NVARCHAR(10) | Code, symbol or blank |

### `bronze.mobile_app_transactions`

27,000 rows, from `mobile_app_transactions.csv`.

| Column | Type | Description |
|---|---|---|
| `transaction_id` | NVARCHAR(50) | App transaction number |
| `transaction_timestamp` | NVARCHAR(50) | Date and time in 3 formats |
| `user_id` | NVARCHAR(50) | User identifier from the app, present for guests too |
| `user_email` | NVARCHAR(100) | Email, blank for guests (7.90%) |
| `item_code` | NVARCHAR(50) | Product code in app formats |
| `item_description` | NVARCHAR(100) | Product name |
| `item_category` | NVARCHAR(50) | Category in app naming |
| `qty` | NVARCHAR(50) | Units on the line |
| `price` | NVARCHAR(50) | Price per unit, original currency |
| `gross_total` | NVARCHAR(50) | Quantity × price stated by the source, without the delivery fee |
| `promo_code` | NVARCHAR(50) | Promo code in mixed formats, blank in 80.95% of rows |
| `delivery_fee` | NVARCHAR(50) | Delivery fee, original currency |
| `delivery_status` | NVARCHAR(50) | Coded status in 10 spellings |
| `payment_type` | NVARCHAR(50) | Payment method |
| `device_type` | NVARCHAR(50) | Device in 7 spellings |
| `app_version` | NVARCHAR(20) | App version |
| `region` | NVARCHAR(50) | Customer country |
| `currency_code` | NVARCHAR(10) | Code, symbol or blank |

## Silver: clean data

### `silver.website_orders`

50,000 rows, one per website order line.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `silver_id` | INT IDENTITY | No | Surrogate primary key |
| `order_id` | NVARCHAR(20) | No | Order number from the source. One website order can have several lines |
| `order_date` | DATE | Yes | Order date |
| `order_date_raw` | NVARCHAR(50) | Yes | Order date exactly as received |
| `customer_email` | NVARCHAR(255) | Yes | Customer email. Matches customers across channels |
| `customer_name` | NVARCHAR(255) | Yes | Customer name, `Unknown` if blank |
| `product_id` | NVARCHAR(20) | Yes | Product code, `PROD-NNN` |
| `product_name` | NVARCHAR(255) | Yes | Product name |
| `category` | NVARCHAR(100) | Yes | Product category, one of 6 |
| `quantity` | INT | Yes | Units on the line |
| `unit_price` | DECIMAL(10,2) | Yes | Price per unit, original currency |
| `discount` | DECIMAL(10,2) | Yes | Discount amount, website only |
| `shipping_cost` | DECIMAL(10,2) | Yes | Delivery fee, original currency |
| `total_amount` | DECIMAL(10,2) | Yes | Line total stated by the source, original currency |
| `is_negative_price` | BIT | No | 1 = unit price is below zero |
| `is_total_mismatch` | BIT | No | 1 = stated total differs from its parts by more than 0.01 |
| `order_status` | NVARCHAR(50) | Yes | Standard status |
| `payment_method` | NVARCHAR(100) | Yes | Payment method |
| `shipping_address` | NVARCHAR(500) | Yes | Delivery street address, `Not Provided` if blank |
| `country` | NVARCHAR(100) | Yes | Customer country |
| `currency` | NVARCHAR(10) | Yes | `USD`, `GBP` or `EUR` |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `silver.mobile_app_transactions`

27,000 rows, one per app transaction.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `silver_id` | INT IDENTITY | No | Surrogate primary key |
| `transaction_id` | NVARCHAR(50) | No | App transaction number |
| `transaction_timestamp` | DATETIME | Yes | Transaction date and time |
| `transaction_timestamp_raw` | NVARCHAR(50) | Yes | Timestamp exactly as received |
| `user_id` | NVARCHAR(50) | Yes | User identifier from the app, present for guests too |
| `user_email` | NVARCHAR(255) | Yes | Customer email, or `Guest` |
| `item_code` | NVARCHAR(20) | Yes | Product code, `PROD-NNN` |
| `item_description` | NVARCHAR(255) | Yes | Product name |
| `item_category` | NVARCHAR(100) | Yes | Product category, one of 6 |
| `qty` | INT | Yes | Units on the line |
| `price` | DECIMAL(10,2) | Yes | Price per unit, original currency |
| `delivery_fee` | DECIMAL(10,2) | Yes | Delivery fee, original currency |
| `gross_total` | DECIMAL(10,2) | Yes | Quantity × price stated by the source, without the delivery fee |
| `is_total_mismatch` | BIT | No | 1 = stated total differs from its parts by more than 0.01 |
| `promo_code` | NVARCHAR(50) | Yes | Promo code, uppercase without symbols |
| `delivery_status` | NVARCHAR(50) | Yes | Standard status |
| `payment_type` | NVARCHAR(100) | Yes | Payment method |
| `device_type` | NVARCHAR(20) | Yes | `iOS` or `Android` |
| `app_version` | NVARCHAR(20) | Yes | App version |
| `region` | NVARCHAR(100) | Yes | Customer country |
| `currency_code` | NVARCHAR(10) | Yes | `USD`, `GBP` or `EUR` |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

## Gold: star schema

### `gold.fact_orders`

77,000 rows, one per order line from either channel.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `order_key` | INT IDENTITY | No | Order line key (primary key) |
| `date_key` | INT | Yes | Date as YYYYMMDD (foreign key to `dim_date`) |
| `customer_key` | INT | Yes | Customer key (foreign key to `dim_customer`) |
| `product_key` | INT | Yes | Product key (foreign key to `dim_product`) |
| `geography_key` | INT | Yes | Geography key (foreign key to `dim_geography`) |
| `payment_key` | INT | Yes | Payment key (foreign key to `dim_payment`) |
| `promo_key` | INT | Yes | Promo key (foreign key to `dim_promo`) |
| `device_key` | INT | Yes | Device key (foreign key to `dim_device`) |
| `channel_key` | INT | Yes | Channel key (foreign key to `dim_channel`) |
| `order_id` | NVARCHAR(50) | No | Order number from the source. One website order can have several lines |
| `channel` | NVARCHAR(20) | No | Channel name, repeated on the fact for simpler queries |
| `quantity` | INT | Yes | Units on the line |
| `unit_price` | DECIMAL(10,2) | Yes | Price per unit, original currency |
| `discount` | DECIMAL(10,2) | Yes | Discount amount, website only |
| `shipping_cost` | DECIMAL(10,2) | Yes | Delivery fee, original currency |
| `total_amount` | DECIMAL(10,2) | Yes | Line total stated by the source, original currency |
| `total_amount_usd` | DECIMAL(10,2) | Yes | Stated total converted to USD |
| `total_amount_recalc_usd` | DECIMAL(10,2) | Yes | Total rebuilt from quantity, price, discount and delivery fee, in USD. Used for all revenue |
| `order_status` | NVARCHAR(50) | Yes | Standard status |
| `currency` | NVARCHAR(10) | Yes | `USD`, `GBP` or `EUR` |
| `is_negative_price` | BIT | No | 1 = unit price is below zero |
| `is_total_mismatch` | BIT | No | 1 = stated total differs from its parts by more than 0.01 |
| `is_net_sale` | BIT | No | 0 = Cancelled or Returned, left out of revenue |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `gold.dim_date`

731 rows, one per day from 1 January 2023 to 31 December 2024.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `date_key` | INT | No | Date as YYYYMMDD (primary key) |
| `full_date` | DATE | No | Calendar date |
| `day_of_week` | NVARCHAR(10) | No | Day name |
| `day_number` | INT | No | Day of the month |
| `week_number` | INT | No | Week of the year |
| `month_number` | INT | No | Month, 1 to 12 |
| `month_name` | NVARCHAR(10) | No | Month name |
| `quarter_number` | INT | No | Quarter, 1 to 4 |
| `quarter_name` | NVARCHAR(10) | No | `Q1` to `Q4` |
| `year_number` | INT | No | Year |
| `season` | NVARCHAR(10) | No | Winter (Dec to Feb), Spring, Summer or Autumn |
| `is_weekend` | BIT | No | 1 = Saturday or Sunday |

### `gold.dim_customer`

22,222 rows, one per customer email plus one shared guest row.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `customer_key` | INT IDENTITY | No | Customer key (primary key) |
| `customer_email` | NVARCHAR(255) | No | Customer email, lowercase. `Guest` for the shared guest row |
| `customer_name` | NVARCHAR(255) | Yes | Name from the website. `Unknown` when none is recorded, because the app stores no names |
| `preferred_channel` | NVARCHAR(20) | Yes | `Website`, `Mobile App` or `Both`: where the customer has ordered |
| `is_guest` | BIT | No | 1 = the shared row for checkouts without an email |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `gold.dim_product`

80 rows, one per product.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `product_key` | INT IDENTITY | No | Product key (primary key) |
| `product_id` | NVARCHAR(20) | No | Product code, `PROD-NNN` |
| `product_name` | NVARCHAR(255) | Yes | Product name |
| `category` | NVARCHAR(100) | Yes | Product category, one of 6 |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `gold.dim_geography`

5 rows, four countries plus `N/A`.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `geography_key` | INT IDENTITY | No | Geography key (primary key) |
| `country` | NVARCHAR(100) | No | Country name, or `N/A` |
| `region` | NVARCHAR(100) | Yes | `North America`, `Europe` or `N/A` |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `gold.dim_payment`

8 rows, seven methods plus `N/A`.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `payment_key` | INT IDENTITY | No | Payment key (primary key) |
| `payment_method` | NVARCHAR(100) | No | Payment method, or `N/A` |
| `payment_category` | NVARCHAR(50) | Yes | `Card` or `Digital Wallet` |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `gold.dim_promo`

11 rows, ten codes plus `NO PROMO`.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `promo_key` | INT IDENTITY | No | Promo key (primary key) |
| `promo_code` | NVARCHAR(50) | No | Clean promo code, or `NO PROMO` |
| `discount_pct` | DECIMAL(5,2) | Yes | Percentage named in the code. NULL if the code names none |
| `promo_type` | NVARCHAR(50) | Yes | Seasonal, Welcome, Flash, VIP or Other |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `gold.dim_device`

11 rows, one per device type and app version plus `N/A`.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `device_key` | INT IDENTITY | No | Device key (primary key) |
| `device_type` | NVARCHAR(20) | No | `iOS`, `Android`, or `N/A` for website orders |
| `app_version` | NVARCHAR(20) | Yes | App version, or `N/A` for website orders |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

### `gold.dim_channel`

2 rows, one per sales channel.

| Column | Type | Nulls | Description |
|---|---|---|---|
| `channel_key` | INT IDENTITY | No | Channel key (primary key) |
| `channel_name` | NVARCHAR(20) | No | `Website` or `Mobile App` |
| `channel_type` | NVARCHAR(20) | No | `Web` or `Mobile` |
| `dwh_load_timestamp` | DATETIME | No | When the row was loaded |

## Views

### `gold.vw_rfm_segments`

One row per identified customer with at least one net sale (20,639 rows). Created in `06_Analysis.sql`.

| Column | Description |
|---|---|
| `customer_key`, `customer_email`, `preferred_channel` | From `dim_customer` |
| `last_order_date` | Date of the latest net sale |
| `recency_days` | Days from that date to 31 December 2024 |
| `frequency` | Number of distinct orders |
| `monetary_usd` | Total net revenue in USD |
| `r_score`, `m_score` | 1 to 5, five equal-sized groups. 5 is most recent or highest spend |
| `f_score` | 1 to 5, the number of orders, with 5 meaning five or more |
| `rfm_score` | The three scores side by side, for example `555` |
| `segment` | Segment name, from the rules below |
| `buyer_type` | `One-Time` or `Repeat` |

The first rule that matches decides the segment:

| Segment | R score | F score | M score |
|---|---|---|---|
| Champion | 5 | 4 or more | 4 or more |
| Loyal | 4 or more | 3 or more | any |
| Potential Loyalist | 3 or more | 3 or more | 3 or more |
| Recent Buyer | 4 or more | 2 or less | any |
| Needs Attention | 3 | 3 or less | any |
| At Risk | 2 | 2 or more | any |
| Win Back | 2 or less | 2 or less | 3 or more |
| Lost | 1 | 1 | any |
| Hibernating | everyone else | | |

### `gold.vw_basket_pairs`

One row per pair of products bought in the same website order. Created in `06_Analysis.sql`.

| Column | Description |
|---|---|
| `product_a_id`, `product_a_name`, `category_a` | First product |
| `product_b_id`, `product_b_name`, `category_b` | Second product |
| `pair_frequency` | Orders that contain both |
| `expected_frequency` | Orders expected if the two products were unrelated |
| `support_pct` | Share of all website orders that contain both |
| `confidence_a_to_b_pct` | Share of orders with A that also contain B |
| `confidence_b_to_a_pct` | Share of orders with B that also contain A |
| `lift` | Actual frequency divided by expected frequency. Above 1 means more often than chance |

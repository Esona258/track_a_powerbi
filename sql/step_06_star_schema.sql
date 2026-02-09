/*==============================================================
TRACK-A BI PROJECT — STEP 06 (DW STAR SCHEMA)
Database: TrackA_BI

What this script does:
1) Create dw schema (data warehouse layer)
2) Build dimension tables (dim_*)
3) Build fact tables (fact_*)
4) Load dims/facts from stg views
5) Run sanity checks (row counts)

Why this layer exists:
- Star schema = fast, reliable reporting in Power BI
- Dimensions = who/what/where/when
- Facts = measurable events (orders, line items, marketing spend)

SAVE THIS FILE:
- Name: step_06_star_schema.sql
==============================================================*/

USE TrackA_BI;
GO
SET NOCOUNT ON;
GO

--------------------------------------------------------------
-- 6.1 Create the dw schema if missing
--------------------------------------------------------------
IF SCHEMA_ID('dw') IS NULL
    EXEC('CREATE SCHEMA dw');
GO

--------------------------------------------------------------
-- 6.2 DIMENSIONS (drop + recreate = rerunnable safely)
--------------------------------------------------------------

/*==============================================================
dim_customer: 1 row per customer (business key = customer_id)
==============================================================*/
DROP TABLE IF EXISTS dw.dim_customer;
GO

CREATE TABLE dw.dim_customer (
    customer_key     INT IDENTITY(1,1) PRIMARY KEY,
    customer_id      VARCHAR(20)  NOT NULL,
    first_name       VARCHAR(50)  NULL,
    last_name        VARCHAR(50)  NULL,
    email            VARCHAR(100) NULL,
    province         VARCHAR(10)  NULL,
    customer_type    VARCHAR(20)  NULL,
    signup_date      DATE         NULL,

    CONSTRAINT UQ_dim_customer_customer_id UNIQUE (customer_id)
);
GO

/*==============================================================
dim_product: 1 row per product (business key = product_id)
==============================================================*/
DROP TABLE IF EXISTS dw.dim_product;
GO

CREATE TABLE dw.dim_product (
    product_key      INT IDENTITY(1,1) PRIMARY KEY,
    product_id       VARCHAR(20)   NOT NULL,
    product_name     VARCHAR(100)  NULL,
    category         VARCHAR(50)   NULL,
    list_price       DECIMAL(10,2) NULL,

    CONSTRAINT UQ_dim_product_product_id UNIQUE (product_id)
);
GO

/*==============================================================
dim_campaign: 1 row per campaign (business key = campaign_id)
==============================================================*/
DROP TABLE IF EXISTS dw.dim_campaign;
GO

CREATE TABLE dw.dim_campaign (
    campaign_key     INT IDENTITY(1,1) PRIMARY KEY,
    campaign_id      VARCHAR(20)   NOT NULL,
    channel          VARCHAR(50)   NULL,
    campaign_name    VARCHAR(100)  NULL,
    start_date       DATE          NULL,
    end_date         DATE          NULL,

    CONSTRAINT UQ_dim_campaign_campaign_id UNIQUE (campaign_id)
);
GO

/*==============================================================
dim_date: 1 row per date (key = YYYYMMDD)
Note:
- This version builds dates from the data you have.
- (Optional improvement later: generate full continuous date range)
==============================================================*/
DROP TABLE IF EXISTS dw.dim_date;
GO

CREATE TABLE dw.dim_date (
    date_key     INT  NOT NULL PRIMARY KEY,  -- YYYYMMDD
    [date]       DATE NOT NULL,
    [year]       INT  NOT NULL,
    [month]      INT  NOT NULL,
    [day]        INT  NOT NULL,

    CONSTRAINT UQ_dim_date_date UNIQUE ([date])
);
GO

--------------------------------------------------------------
-- 6.3 Load DIMENSIONS from stg (clean layer)
--------------------------------------------------------------

INSERT INTO dw.dim_customer (customer_id, first_name, last_name, email, province, customer_type, signup_date)
SELECT DISTINCT
    customer_id, first_name, last_name, email, province, customer_type, signup_date
FROM stg.customers
WHERE customer_id IS NOT NULL;
GO

INSERT INTO dw.dim_product (product_id, product_name, category, list_price)
SELECT DISTINCT
    product_id, product_name, category, list_price
FROM stg.products
WHERE product_id IS NOT NULL;
GO

INSERT INTO dw.dim_campaign (campaign_id, channel, campaign_name, start_date, end_date)
SELECT DISTINCT
    campaign_id, channel, campaign_name, start_date, end_date
FROM stg.campaigns
WHERE campaign_id IS NOT NULL;
GO

;WITH all_dates AS (
    SELECT DISTINCT order_date AS d FROM stg.orders WHERE order_date IS NOT NULL
    UNION
    SELECT DISTINCT [date]     AS d FROM stg.marketing_spend WHERE [date] IS NOT NULL
    UNION
    SELECT DISTINCT start_date AS d FROM stg.campaigns WHERE start_date IS NOT NULL
    UNION
    SELECT DISTINCT end_date   AS d FROM stg.campaigns WHERE end_date IS NOT NULL
)
INSERT INTO dw.dim_date (date_key, [date], [year], [month], [day])
SELECT
    (YEAR(d)*10000 + MONTH(d)*100 + DAY(d)) AS date_key,
    d                                       AS [date],
    YEAR(d)                                 AS [year],
    MONTH(d)                                AS [month],
    DAY(d)                                  AS [day]
FROM all_dates;
GO

--------------------------------------------------------------
-- 6.4 FACT TABLES (drop + recreate = rerunnable safely)
--------------------------------------------------------------

/*==============================================================
fact_orders: intended grain = 1 row per order
IMPORTANT:
- You later deduped this in Step 06B (best practice).
- This table definition stays the same so Step 06B can rebuild it.
==============================================================*/
DROP TABLE IF EXISTS dw.fact_orders;
GO

CREATE TABLE dw.fact_orders (
    order_id          VARCHAR(20) NOT NULL,
    date_key          INT NOT NULL,
    customer_key      INT NOT NULL,
    campaign_key      INT NULL,
    order_channel     VARCHAR(20) NULL,
    order_status      VARCHAR(20) NULL,
    currency          VARCHAR(10) NULL,
    order_gross_zar   DECIMAL(12,2) NULL,
    refund_amount_zar DECIMAL(12,2) NULL,
    order_net_zar     DECIMAL(12,2) NULL
);
GO

/*==============================================================
fact_order_items: grain = 1 row per order line item (order_id + product)
==============================================================*/
DROP TABLE IF EXISTS dw.fact_order_items;
GO

CREATE TABLE dw.fact_order_items (
    order_id        VARCHAR(20) NOT NULL,
    product_key     INT NOT NULL,
    quantity        INT NULL,
    unit_price_zar  DECIMAL(10,2) NULL,
    discount_rate   DECIMAL(6,4) NULL
);
GO

/*==============================================================
fact_marketing_spend: grain = 1 row per day per campaign
==============================================================*/
DROP TABLE IF EXISTS dw.fact_marketing_spend;
GO

CREATE TABLE dw.fact_marketing_spend (
    date_key       INT NOT NULL,
    campaign_key   INT NOT NULL,
    spend_usd      DECIMAL(10,2) NULL,
    clicks         INT NULL,
    impressions    INT NULL
);
GO

--------------------------------------------------------------
-- 6.5 Load FACTS (join stg to dims to get surrogate keys)
--------------------------------------------------------------

/* Load fact_orders */
INSERT INTO dw.fact_orders (
    order_id, date_key, customer_key, campaign_key,
    order_channel, order_status, currency,
    order_gross_zar, refund_amount_zar, order_net_zar
)
SELECT
    o.order_id,
    d.date_key,
    c.customer_key,
    ca.campaign_key,
    o.order_channel,
    o.order_status,
    o.currency,
    o.order_gross_zar,
    o.refund_amount_zar,
    o.order_net_zar
FROM stg.orders o
JOIN dw.dim_date d
    ON d.[date] = o.order_date
JOIN dw.dim_customer c
    ON c.customer_id = o.customer_id
LEFT JOIN dw.dim_campaign ca
    ON ca.campaign_id = o.campaign_id
WHERE o.order_id IS NOT NULL;
GO

/* Load fact_order_items */
INSERT INTO dw.fact_order_items (order_id, product_key, quantity, unit_price_zar, discount_rate)
SELECT
    oi.order_id,
    p.product_key,
    oi.quantity,
    oi.unit_price_zar,
    oi.discount_rate
FROM stg.order_items oi
JOIN dw.dim_product p
    ON p.product_id = oi.product_id
WHERE oi.order_id IS NOT NULL;
GO

/* Load fact_marketing_spend */
INSERT INTO dw.fact_marketing_spend (date_key, campaign_key, spend_usd, clicks, impressions)
SELECT
    d.date_key,
    ca.campaign_key,
    ms.spend_usd,
    ms.clicks,
    ms.impressions
FROM stg.marketing_spend ms
JOIN dw.dim_date d
    ON d.[date] = ms.[date]
JOIN dw.dim_campaign ca
    ON ca.campaign_id = ms.campaign_id;
GO

--------------------------------------------------------------
-- 6.6 Sanity checks (row counts)
--------------------------------------------------------------
SELECT 'dim_customer' AS tbl, COUNT(*) AS rows_ FROM dw.dim_customer
UNION ALL SELECT 'dim_product', COUNT(*) FROM dw.dim_product
UNION ALL SELECT 'dim_campaign', COUNT(*) FROM dw.dim_campaign
UNION ALL SELECT 'dim_date', COUNT(*) FROM dw.dim_date
UNION ALL SELECT 'fact_orders', COUNT(*) FROM dw.fact_orders
UNION ALL SELECT 'fact_order_items', COUNT(*) FROM dw.fact_order_items
UNION ALL SELECT 'fact_marketing_spend', COUNT(*) FROM dw.fact_marketing_spend;
GO

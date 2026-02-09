/*==============================================================
TRACK-A BI PROJECT — STEP 01 to STEP 05
Database: TrackA_BI

What this script does:
1) Confirm database context
2) Create schemas: raw, stg
3) Create RAW tables (if missing)
4) Enable BULK INSERT support
5) BULK INSERT CSVs into RAW tables (optional TRUNCATE to avoid duplicates)
6) Create STAGING (stg) views for cleaned data
7) Run quick validation checks

SAVE THIS FILE:
- SSMS: File > Save As... (or Ctrl+S)
- Name: step_01_to_05_raw_load_staging.sql
==============================================================*/

USE TrackA_BI;
GO

SET NOCOUNT ON;
GO

/*==============================================================
STEP 1 — Confirm we are working in the correct database
==============================================================*/
SELECT DB_NAME() AS current_database;
GO

/*==============================================================
STEP 2 — Create schemas (raw and stg) if missing
==============================================================*/
IF SCHEMA_ID('raw') IS NULL
    EXEC('CREATE SCHEMA raw');
GO

IF SCHEMA_ID('stg') IS NULL
    EXEC('CREATE SCHEMA stg');
GO

/*==============================================================
STEP 3 — Create RAW tables (only if they don't exist)
==============================================================*/

-- 3.1 Customers
IF OBJECT_ID('raw.customers', 'U') IS NULL
BEGIN
    CREATE TABLE raw.customers (
        customer_id      VARCHAR(20),
        first_name       VARCHAR(50),
        last_name        VARCHAR(50),
        email            VARCHAR(100),
        province         VARCHAR(10),
        customer_type    VARCHAR(20),
        signup_date      DATE
    );
END
GO

-- 3.2 Products
IF OBJECT_ID('raw.products', 'U') IS NULL
BEGIN
    CREATE TABLE raw.products (
        product_id       VARCHAR(20),
        product_name     VARCHAR(100),
        category         VARCHAR(50),
        list_price       DECIMAL(10,2)
    );
END
GO

-- 3.3 Campaigns
IF OBJECT_ID('raw.campaigns', 'U') IS NULL
BEGIN
    CREATE TABLE raw.campaigns (
        campaign_id      VARCHAR(20),
        channel          VARCHAR(50),
        campaign_name    VARCHAR(100),
        start_date       DATE,
        end_date         DATE
    );
END
GO

-- 3.4 Marketing spend (daily)
IF OBJECT_ID('raw.marketing_spend', 'U') IS NULL
BEGIN
    CREATE TABLE raw.marketing_spend (
        [date]           DATE,
        campaign_id      VARCHAR(20),
        channel          VARCHAR(50),
        spend_usd        DECIMAL(10,2),
        clicks           INT,
        impressions      INT
    );
END
GO

-- 3.5 CRM leads
IF OBJECT_ID('raw.crm_leads', 'U') IS NULL
BEGIN
    CREATE TABLE raw.crm_leads (
        lead_id              VARCHAR(20),
        created_date         DATE,
        campaign_id          VARCHAR(20),
        lead_source          VARCHAR(50),
        status               VARCHAR(20),
        estimated_value_usd  DECIMAL(10,2),
        customer_id          VARCHAR(20)
    );
END
GO

-- 3.6 Orders
IF OBJECT_ID('raw.orders', 'U') IS NULL
BEGIN
    CREATE TABLE raw.orders (
        order_id          VARCHAR(20),
        order_date        DATE,
        customer_id       VARCHAR(20),
        order_channel     VARCHAR(20),
        campaign_id       VARCHAR(20),
        order_status      VARCHAR(20),
        currency          VARCHAR(10),
        order_gross_zar   DECIMAL(12,2),
        refund_amount_zar DECIMAL(12,2),
        order_net_zar     DECIMAL(12,2)
    );
END
GO

-- 3.7 Order items
IF OBJECT_ID('raw.order_items', 'U') IS NULL
BEGIN
    CREATE TABLE raw.order_items (
        order_id          VARCHAR(20),
        product_id        VARCHAR(20),
        quantity          INT,
        unit_price_zar    DECIMAL(10,2),
        discount_rate     DECIMAL(6,4)
    );
END
GO

/*==============================================================
STEP 3.8 — Confirm RAW tables exist
==============================================================*/
SELECT 
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables t
JOIN sys.schemas s ON t.schema_id = s.schema_id
WHERE s.name = 'raw'
ORDER BY t.name;
GO

/*==============================================================
STEP 4 — Enable BULK INSERT support (usually one-time setup)
==============================================================*/
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;

EXEC sp_configure 'Ad Hoc Distributed Queries', 1;
RECONFIGURE;
GO

/*==============================================================
STEP 4.1 (OPTIONAL) — Clear RAW tables before re-loading
Why:
- If you rerun BULK INSERT, you will duplicate rows.
How to use:
- Uncomment this block to force a clean reload.
==============================================================*/
-- TRUNCATE TABLE raw.order_items;
-- TRUNCATE TABLE raw.orders;
-- TRUNCATE TABLE raw.crm_leads;
-- TRUNCATE TABLE raw.marketing_spend;
-- TRUNCATE TABLE raw.campaigns;
-- TRUNCATE TABLE raw.products;
-- TRUNCATE TABLE raw.customers;
-- GO

/*==============================================================
STEP 4.2 — BULK INSERT CSVs into RAW
==============================================================*/

BULK INSERT raw.customers
FROM 'C:\Users\sonas\OneDrive\Documents\track-a-bi-project\data\raw\customers.csv'
WITH ( FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK );
GO

BULK INSERT raw.products
FROM 'C:\Users\sonas\OneDrive\Documents\track-a-bi-project\data\raw\products.csv'
WITH ( FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK );
GO

BULK INSERT raw.campaigns
FROM 'C:\Users\sonas\OneDrive\Documents\track-a-bi-project\data\raw\campaigns.csv'
WITH ( FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK );
GO

BULK INSERT raw.marketing_spend
FROM 'C:\Users\sonas\OneDrive\Documents\track-a-bi-project\data\raw\marketing_spend.csv'
WITH ( FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK );
GO

BULK INSERT raw.crm_leads
FROM 'C:\Users\sonas\OneDrive\Documents\track-a-bi-project\data\raw\crm_leads.csv'
WITH ( FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK );
GO

BULK INSERT raw.orders
FROM 'C:\Users\sonas\OneDrive\Documents\track-a-bi-project\data\raw\orders.csv'
WITH ( FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK );
GO

BULK INSERT raw.order_items
FROM 'C:\Users\sonas\OneDrive\Documents\track-a-bi-project\data\raw\order_items.csv'
WITH ( FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK );
GO

/*==============================================================
STEP 4.3 — Row count validation (did each file load?)
==============================================================*/
SELECT 'customers' AS table_name, COUNT(*) AS rows_loaded FROM raw.customers
UNION ALL SELECT 'products', COUNT(*) FROM raw.products
UNION ALL SELECT 'campaigns', COUNT(*) FROM raw.campaigns
UNION ALL SELECT 'marketing_spend', COUNT(*) FROM raw.marketing_spend
UNION ALL SELECT 'crm_leads', COUNT(*) FROM raw.crm_leads
UNION ALL SELECT 'orders', COUNT(*) FROM raw.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM raw.order_items;
GO

/*==============================================================
STEP 5 — Create STAGING (stg) views (cleaned versions of RAW)
==============================================================*/

CREATE OR ALTER VIEW stg.customers AS
SELECT
    LTRIM(RTRIM(customer_id))                AS customer_id,
    NULLIF(LTRIM(RTRIM(first_name)), '')     AS first_name,
    NULLIF(LTRIM(RTRIM(last_name)), '')      AS last_name,
    NULLIF(LOWER(LTRIM(RTRIM(email))), '')   AS email,
    NULLIF(LTRIM(RTRIM(province)), '')       AS province,
    NULLIF(LTRIM(RTRIM(customer_type)), '')  AS customer_type,
    signup_date
FROM raw.customers;
GO

CREATE OR ALTER VIEW stg.products AS
SELECT
    LTRIM(RTRIM(product_id))                 AS product_id,
    NULLIF(LTRIM(RTRIM(product_name)), '')   AS product_name,
    NULLIF(LTRIM(RTRIM(category)), '')       AS category,
    list_price
FROM raw.products;
GO

CREATE OR ALTER VIEW stg.campaigns AS
SELECT
    LTRIM(RTRIM(campaign_id))                AS campaign_id,
    NULLIF(LTRIM(RTRIM(channel)), '')        AS channel,
    NULLIF(LTRIM(RTRIM(campaign_name)), '')  AS campaign_name,
    start_date,
    end_date
FROM raw.campaigns;
GO

CREATE OR ALTER VIEW stg.marketing_spend AS
SELECT
    [date],
    LTRIM(RTRIM(campaign_id))                AS campaign_id,
    NULLIF(LTRIM(RTRIM(channel)), '')        AS channel,
    spend_usd,
    clicks,
    impressions
FROM raw.marketing_spend;
GO

CREATE OR ALTER VIEW stg.crm_leads AS
SELECT
    LTRIM(RTRIM(lead_id))                    AS lead_id,
    created_date,
    NULLIF(LTRIM(RTRIM(campaign_id)), '')    AS campaign_id,
    NULLIF(LTRIM(RTRIM(lead_source)), '')    AS lead_source,
    NULLIF(LTRIM(RTRIM(status)), '')         AS status,
    estimated_value_usd,
    NULLIF(LTRIM(RTRIM(customer_id)), '')    AS customer_id
FROM raw.crm_leads;
GO

CREATE OR ALTER VIEW stg.orders AS
SELECT
    LTRIM(RTRIM(order_id))                   AS order_id,
    order_date,
    NULLIF(LTRIM(RTRIM(customer_id)), '')    AS customer_id,
    NULLIF(LTRIM(RTRIM(order_channel)), '')  AS order_channel,
    NULLIF(LTRIM(RTRIM(campaign_id)), '')    AS campaign_id,
    NULLIF(LTRIM(RTRIM(order_status)), '')   AS order_status,
    NULLIF(LTRIM(RTRIM(currency)), '')       AS currency,
    order_gross_zar,
    refund_amount_zar,
    order_net_zar
FROM raw.orders;
GO

CREATE OR ALTER VIEW stg.order_items AS
SELECT
    LTRIM(RTRIM(order_id))                   AS order_id,
    LTRIM(RTRIM(product_id))                 AS product_id,
    quantity,
    unit_price_zar,
    discount_rate
FROM raw.order_items;
GO

/*==============================================================
STEP 5.8 — Verify STG views exist
==============================================================*/
SELECT 
    s.name AS schema_name,
    v.name AS view_name
FROM sys.views v
JOIN sys.schemas s ON v.schema_id = s.schema_id
WHERE s.name = 'stg'
ORDER BY v.name;
GO

/* Quick previews */
SELECT TOP 5 * FROM stg.customers;
SELECT TOP 5 * FROM stg.orders;
GO

/*==============================================================
STEP 5.9 — Data quality check: Orphan orders (should be 0)
==============================================================*/
SELECT COUNT(*) AS bad_customer_refs
FROM stg.orders o
LEFT JOIN stg.customers c
    ON o.customer_id = c.customer_id
WHERE o.customer_id IS NOT NULL
  AND c.customer_id IS NULL;
GO

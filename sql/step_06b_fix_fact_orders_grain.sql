/*==============================================================
TRACK-A BI PROJECT — STEP 06B (FIX FACT_ORDERS GRAIN)
Database: TrackA_BI

Problem we are solving:
- fact_orders must have EXACTLY 1 row per order_id (correct grain)
- If stg.orders contains duplicates, a naive load can create multiple rows per order

What this script does:
1) Shows whether stg.orders has duplicates (total vs distinct)
2) Rebuilds dw.fact_orders with a deduplicated input (ROW_NUMBER)
3) Confirms the final fact table has 1 row per order_id

SAVE THIS FILE:
- Name: step_06b_fix_fact_orders_grain.sql
==============================================================*/

USE TrackA_BI;
GO
SET NOCOUNT ON;
GO

/*==============================================================
STEP 06B.1 — Check duplicates in stg.orders
Interpretation:
- duplicate_rows = 0  => stg.orders already clean (great)
- duplicate_rows > 0  => we must deduplicate before loading facts
==============================================================*/
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT order_id) AS distinct_orders,
  COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_rows
FROM stg.orders;
GO

/*==============================================================
STEP 06B.2 — Rebuild fact_orders with correct grain (1 row per order_id)
Approach:
- Use ROW_NUMBER() partitioned by order_id
- Keep rn = 1 (the "best" row for each order)
Ranking logic (ORDER BY):
- Prefer the latest order_date
- Then stabilize ties with customer_id and campaign_id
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

;WITH dedup_orders AS (
    SELECT
        o.*,
        ROW_NUMBER() OVER (
            PARTITION BY o.order_id
            ORDER BY o.order_date DESC, o.customer_id, o.campaign_id
        ) AS rn
    FROM stg.orders o
    WHERE o.order_id IS NOT NULL
)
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
FROM dedup_orders o
JOIN dw.dim_date d
    ON d.[date] = o.order_date
JOIN dw.dim_customer c
    ON c.customer_id = o.customer_id
LEFT JOIN dw.dim_campaign ca
    ON ca.campaign_id = o.campaign_id
WHERE o.rn = 1;
GO

/*==============================================================
STEP 06B.3 — Confirm grain is correct
Expected:
- fact_rows = distinct_orders
==============================================================*/
SELECT
  COUNT(*) AS fact_rows,
  COUNT(DISTINCT order_id) AS distinct_orders
FROM dw.fact_orders;
GO

/*==============================================================
STEP 06B.4 — Extra quality checks (helpful for debugging)

1) Orders missing customer mapping (should be 0)
2) Orders missing date mapping (should be 0)
==============================================================*/

-- 1) Missing customer mapping
SELECT COUNT(*) AS orders_missing_customer
FROM dw.fact_orders fo
LEFT JOIN dw.dim_customer dc
    ON fo.customer_key = dc.customer_key
WHERE dc.customer_key IS NULL;
GO

-- 2) Missing date mapping
SELECT COUNT(*) AS orders_missing_date
FROM dw.fact_orders fo
LEFT JOIN dw.dim_date dd
    ON fo.date_key = dd.date_key
WHERE dd.date_key IS NULL;
GO


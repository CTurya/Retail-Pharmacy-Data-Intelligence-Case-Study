-- views.sql : Retail Pharmacy Data Intelligence
-- Databricks SQL. Run top to bottom on a fresh load of the 10 source tables.
-- Change the schema name below (find/replace) if your tables live elsewhere.
-- Source tables: dim_date, dim_product, dim_customer, dim_store, fact_sales_line,
--   fact_campaign_audience, legacy_reports, legacy_report_figures, product_cost_greg, mkt_category_month
-- Layer 1 (agent_*): one clean view per business area. Layer 2 (dash_*): what the dashboard reads.

-- One row per sales line with fiscal calendar, product, store, tier at purchase and estimated cost.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.agent_sales AS
WITH latest_cost AS (
    SELECT product_key, cost_price FROM (
        SELECT product_key, cost_price,
               ROW_NUMBER() OVER (PARTITION BY product_key ORDER BY as_of DESC NULLS LAST) AS rn
        FROM workspace.pharmacy_intelligence.product_cost_greg) AS ranked
    WHERE rn = 1
),
calendar AS (
    SELECT date_key, fiscal_year, fiscal_period, fiscal_period_label,
           DATEDIFF(date_key, MIN(date_key) OVER (PARTITION BY fiscal_year)) + 1 AS fiscal_day_number
    FROM workspace.pharmacy_intelligence.dim_date
)
SELECT f.sales_line_key, f.transaction_id, f.date_key, TRUNC(f.date_key, 'MM') AS month,
       d.fiscal_year, d.fiscal_period, d.fiscal_period_label, d.fiscal_day_number,
       f.store_key, st.store_name, st.province, st.store_format,
       f.product_key, p.product_name, p.category, p.subcategory, p.is_script,
       f.customer_key, c.tier AS tier_at_purchase,
       f.quantity, f.gross_amount, f.discount_amount, f.discount_funder, f.dispensing_fee, f.net_amount,
       k.cost_price,
       f.quantity * k.cost_price AS estimated_cost,
       f.gross_amount - f.discount_amount - f.quantity * k.cost_price AS estimated_margin,
       CASE WHEN k.cost_price IS NOT NULL THEN f.gross_amount - f.discount_amount END AS costed_sales
FROM workspace.pharmacy_intelligence.fact_sales_line AS f
JOIN calendar AS d ON f.date_key = d.date_key
JOIN workspace.pharmacy_intelligence.dim_product AS p ON f.product_key = p.product_key
JOIN workspace.pharmacy_intelligence.dim_store AS st ON f.store_key = st.store_key
LEFT JOIN latest_cost AS k ON f.product_key = k.product_key
LEFT JOIN workspace.pharmacy_intelligence.dim_customer AS c
       ON f.customer_key = c.customer_key
      AND f.date_key >= c.tier_valid_from
      AND (c.tier_valid_to IS NULL OR f.date_key <= c.tier_valid_to);

-- Wellness Club members, one row per customer (current record).
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.agent_members AS
SELECT customer_key, tier, province, age_band, join_date, is_active
FROM workspace.pharmacy_intelligence.dim_customer
WHERE is_current_tier;

-- Campaign audience with spend for 12 weeks before and after the send date.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.agent_campaign_members AS
WITH audience AS (
    SELECT campaign_name, customer_key, audience_group,
           MIN(sent_date) OVER (PARTITION BY campaign_id) AS send_date
    FROM workspace.pharmacy_intelligence.fact_campaign_audience
)
SELECT a.campaign_name, a.customer_key, a.audience_group, a.send_date,
       COALESCE(SUM(CASE WHEN f.date_key <  a.send_date THEN f.net_amount END), 0) AS pre_spend,
       COALESCE(SUM(CASE WHEN f.date_key >= a.send_date THEN f.net_amount END), 0) AS post_spend,
       MAX(CASE WHEN f.date_key >= a.send_date THEN 1 ELSE 0 END) AS bought_after
FROM audience AS a
LEFT JOIN workspace.pharmacy_intelligence.fact_sales_line AS f
       ON a.customer_key = f.customer_key
      AND f.date_key >= DATE_SUB(a.send_date, 84)
      AND f.date_key <  DATE_ADD(a.send_date, 84)
GROUP BY a.campaign_name, a.customer_key, a.audience_group, a.send_date;

-- Marketing's monthly category sales beside gold-layer values under several definitions.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.agent_marketing_recon AS
WITH gold AS (
    SELECT TRUNC(f.date_key, 'MM') AS month, p.category,
           SUM(f.net_amount) AS gold_net_sales,
           SUM(f.gross_amount) AS gold_gross_sales,
           SUM(f.gross_amount - f.discount_amount) AS gold_gross_less_discount
    FROM workspace.pharmacy_intelligence.fact_sales_line AS f
    JOIN workspace.pharmacy_intelligence.dim_product AS p ON f.product_key = p.product_key
    GROUP BY TRUNC(f.date_key, 'MM'), p.category
)
SELECT m.month, m.category, m.sales_value AS marketing_sales, g.gold_net_sales,
       g.gold_gross_sales, g.gold_gross_less_discount,
       m.sales_value - g.gold_net_sales AS marketing_minus_net
FROM workspace.pharmacy_intelligence.mkt_category_month AS m
LEFT JOIN gold AS g ON m.month = g.month AND m.category = g.category;

-- Legacy reports with their definitions, usage and a low-use flag.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.agent_legacy_reports AS
SELECT report_id, report_name, tool, owner_team, refresh, definition, views_90d, last_viewed,
       views_90d < 5 AS is_low_use
FROM workspace.pharmacy_intelligence.legacy_reports;

-- Holdout sample size (5% uplift, 80% power) is computed in the notebook (section 5.5) and stored as a table.
-- It is not a view because it depends on the holdout's variance; see SUBMISSION.md.

-- ===== Dashboard layer =====
-- Anchor dates: the latest sale, and the first day AFTER the last complete month.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_anchor AS
SELECT MAX(date_key) AS data_through,
       TRUNC(DATE_ADD(MAX(date_key), 1), 'MM') AS next_month_start,
       MAX(fiscal_year) AS current_fy,
       MAX(fiscal_year) - 1 AS prior_fy
FROM workspace.pharmacy_intelligence.agent_sales;

-- Monthly KPIs. is_complete is false for a partial month.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_monthly AS
SELECT s.month, SUM(s.net_amount) AS net_sales, COUNT(DISTINCT s.transaction_id) AS transactions,
       SUM(s.net_amount) / COUNT(DISTINCT s.transaction_id) AS basket_value,
       s.month < a.next_month_start AS is_complete
FROM workspace.pharmacy_intelligence.agent_sales s CROSS JOIN workspace.pharmacy_intelligence.dash_anchor a
GROUP BY s.month, a.next_month_start;

CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_category_month AS
SELECT s.month, s.category, SUM(s.net_amount) AS net_sales
FROM workspace.pharmacy_intelligence.agent_sales s CROSS JOIN workspace.pharmacy_intelligence.dash_anchor a
WHERE s.month < a.next_month_start
GROUP BY s.month, s.category;

-- Fiscal year-to-date, same number of fiscal days in both years.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_category_ytd AS
WITH cutoff AS (
    SELECT MAX(s.fiscal_day_number) AS d, a.current_fy, a.prior_fy
    FROM workspace.pharmacy_intelligence.agent_sales s CROSS JOIN workspace.pharmacy_intelligence.dash_anchor a
    WHERE s.fiscal_year = a.current_fy GROUP BY a.current_fy, a.prior_fy)
SELECT s.category,
       SUM(CASE WHEN s.fiscal_year = c.prior_fy THEN s.net_amount END) AS prior_ytd,
       SUM(CASE WHEN s.fiscal_year = c.current_fy THEN s.net_amount END) AS current_ytd,
       SUM(CASE WHEN s.fiscal_year = c.current_fy THEN s.net_amount END)
         / SUM(CASE WHEN s.fiscal_year = c.prior_fy THEN s.net_amount END) - 1 AS growth
FROM workspace.pharmacy_intelligence.agent_sales s CROSS JOIN cutoff c
WHERE s.fiscal_day_number <= c.d
GROUP BY s.category;

-- Latest 6 complete months against the same 6 months a year earlier.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_store_growth AS
SELECT s.store_name, s.province, s.store_format,
       SUM(CASE WHEN s.date_key >= ADD_MONTHS(a.next_month_start, -18) AND s.date_key < ADD_MONTHS(a.next_month_start, -12) THEN s.net_amount END) AS year_earlier,
       SUM(CASE WHEN s.date_key >= ADD_MONTHS(a.next_month_start, -6) AND s.date_key < a.next_month_start THEN s.net_amount END) AS latest,
       SUM(CASE WHEN s.date_key >= ADD_MONTHS(a.next_month_start, -6) AND s.date_key < a.next_month_start THEN s.net_amount END)
         / SUM(CASE WHEN s.date_key >= ADD_MONTHS(a.next_month_start, -18) AND s.date_key < ADD_MONTHS(a.next_month_start, -12) THEN s.net_amount END) - 1 AS growth
FROM workspace.pharmacy_intelligence.agent_sales s CROSS JOIN workspace.pharmacy_intelligence.dash_anchor a
GROUP BY s.store_name, s.province, s.store_format;

-- Spend per purchasing member by tier held at purchase, last 12 complete months.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_member_spend AS
SELECT COALESCE(s.tier_at_purchase, 'No valid tier') AS tier,
       COUNT(DISTINCT s.customer_key) AS purchasing_members,
       SUM(s.net_amount) / COUNT(DISTINCT s.customer_key) AS spend_per_member
FROM workspace.pharmacy_intelligence.agent_sales s CROSS JOIN workspace.pharmacy_intelligence.dash_anchor a
WHERE s.customer_key IS NOT NULL
  AND s.date_key >= ADD_MONTHS(a.next_month_start, -12) AND s.date_key < a.next_month_start
GROUP BY COALESCE(s.tier_at_purchase, 'No valid tier');

-- Estimated margin, costed lines only, with coverage.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_margin AS
SELECT s.category,
       SUM(s.estimated_margin) / SUM(s.costed_sales) AS margin_pct,
       SUM(s.costed_sales) / SUM(s.gross_amount - s.discount_amount) AS cost_coverage,
       SUM(s.estimated_margin) AS estimated_margin
FROM workspace.pharmacy_intelligence.agent_sales s CROSS JOIN workspace.pharmacy_intelligence.dash_anchor a
WHERE s.date_key >= ADD_MONTHS(a.next_month_start, -12) AND s.date_key < a.next_month_start
GROUP BY s.category;

CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_marketing_recon AS
SELECT month, category, marketing_sales, gold_net_sales, marketing_minus_net,
       marketing_minus_net / gold_net_sales AS difference_pct
FROM workspace.pharmacy_intelligence.agent_marketing_recon;

-- Campaign: change in spend (after minus before) per member, by group.
CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_campaign AS
SELECT audience_group, COUNT(*) AS members, AVG(pre_spend) AS avg_pre_spend,
       AVG(post_spend) AS avg_post_spend, AVG(post_spend - pre_spend) AS avg_change
FROM workspace.pharmacy_intelligence.agent_campaign_members GROUP BY audience_group;

CREATE OR REPLACE VIEW workspace.pharmacy_intelligence.dash_legacy AS
SELECT report_id, report_name, owner_team, views_90d, last_viewed, is_low_use, definition
FROM workspace.pharmacy_intelligence.agent_legacy_reports;

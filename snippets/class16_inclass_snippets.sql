-- =====================================================================
--  SQL CLASS 16  |  Every query from the class, in order, with explanations
--  RetailMart project, part 3 of 3: the dashboard. Turn the report
--  queries of class 15 into saved views (one per chart tile), speed the
--  heavy one up with a materialized view, keep it fresh with a
--  procedure, shape and export the data for a chart, and deploy it
--  safely with a release record and a read-only login. This is the
--  last class: it ties classes 10 (views), 12 (procedures) and 13
--  (roles) onto the project data.
-- =====================================================================
--  HOW TO USE THIS FILE
--  1. Run setup/class16_setup.sql first. It rebuilds RetailMart with the
--     store_targets table and the sales view, and clears away any
--     dashboard objects so you build them fresh here.
--  2. Open this file in the Query Tool (folder icon -> Open File).
--  3. Highlight ONE statement and press F5. A CREATE VIEW or a WITH query
--     is one statement: highlight from the first word to the semicolon.
--     A CREATE PROCEDURE is one statement from CREATE to $$ LANGUAGE ...;
--  4. Compare your result with the "Expect" line written above it.
--
--  The views and the materialized view stay in the database once made;
--  a later statement reads a view an earlier one made, so run them in
--  order. One statement in Part P is meant to fail (the reader role
--  test); run it on its own. Re-running the whole file is fine: the
--  views use CREATE OR REPLACE. To start clean, run the setup again.
--
--  SHORT ON TIME? The core is 0, D1, D4, D5, D6, D7, B1, B2, B3, B4,
--  P1, P3 and Z1. The statements marked OPTIONAL (D2, D3, D8, P2, P4)
--  can be skipped; nothing later needs them except that P3 grants the
--  reader all six tile views, so if you skip D2 or D3, also drop them
--  from the GRANT in P3.
--
--  TRY IT YOURSELF  = write it before looking at the answer below it.
--  EXTRA CHALLENGE  = optional, a little harder.
--  [null]           = how pgAdmin shows an empty box.
-- =====================================================================


-- =====================================================================
--  PART 0  |  Check that the setup worked
-- =====================================================================

-- 0.1  The project data is here: the sales view (5,445 completed lines) and the
--      75 monthly targets from class 15.
--      Expect: 1 row (5445, 75)
SELECT (SELECT COUNT(*) FROM sales)         AS sales_lines,
       (SELECT COUNT(*) FROM store_targets) AS targets;

-- 0.2  No dashboard views yet: you build them today. (Names starting v_.)
--      Expect: 1 row (0)
SELECT COUNT(*) AS dashboard_views
FROM information_schema.views
WHERE table_name LIKE 'v\_%';


-- =====================================================================
--  PART D  |  The dashboard layer: one saved view per chart tile
--  A dashboard is a page of charts. Each chart needs its own small,
--  tidy table of numbers. Instead of pasting a long query into a chart
--  tool, you save each query as a VIEW (class 10) with a clear name,
--  and the tool just reads the view. Change the business rule once, in
--  the view, and every chart that uses it updates. Every view below
--  reads the sales view, so the "completed only" rule is already built
--  in (class 15).
-- =====================================================================

-- D1  The headline tile: the four numbers the owner wants at the top of the page.
--     CREATE OR REPLACE VIEW saves the query under a name; selecting the name runs it.
--     Expect: CREATE VIEW
CREATE OR REPLACE VIEW v_kpi_summary AS
SELECT SUM(line_value)                                      AS revenue,
       COUNT(DISTINCT order_id)                             AS orders,
       ROUND(SUM(line_value) / COUNT(DISTINCT order_id), 2) AS avg_order_value,
       SUM(quantity)                                        AS units
FROM sales;
--     Read the tile like a table.
--     Expect: 1 row (3913418.00, 2538, 1541.93, 10691)
SELECT * FROM v_kpi_summary;

-- D2  OPTIONAL. The members tile: class 15's segments, saved. The whole RFM query lives inside
--     the view now; the chart tool sees four tidy rows.
--     Expect: CREATE VIEW
CREATE OR REPLACE VIEW v_member_segments AS
WITH rfm AS (
    SELECT customer_id,
           COUNT(DISTINCT order_id)            AS receipts,
           DATE '2026-11-30' - MAX(order_date) AS days_since_last,
           SUM(line_value)                     AS spent
    FROM sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT CASE WHEN receipts >= 20        THEN 'Loyal'
            WHEN days_since_last > 180 THEN 'Lapsed'
            WHEN receipts >= 5         THEN 'Regular'
            ELSE                            'Occasional' END AS segment,
       COUNT(*)   AS members,
       SUM(spent) AS total_spent
FROM rfm
GROUP BY 1
ORDER BY total_spent DESC;
--     Expect: 4 rows (Regular 75 845240.00; Loyal 10 551096.00; Occasional 131
--             451039.00; Lapsed 103 307845.00)
SELECT * FROM v_member_segments;

-- D3  OPTIONAL. The top-products tile: class 15's ranking, saved, with the rank built in.
--     Expect: CREATE VIEW
CREATE OR REPLACE VIEW v_top_products AS
SELECT RANK() OVER (ORDER BY SUM(s.line_value) DESC) AS rank,
       p.product_name,
       SUM(s.quantity)   AS units,
       SUM(s.line_value) AS revenue
FROM sales s
JOIN products p ON p.product_id = s.product_id
GROUP BY p.product_name
ORDER BY revenue DESC
LIMIT 10;
--     Expect: 10 rows (1 Pressure Cooker 5 L 156 343044.00 ... 10 Smart Watch 48
--             191952.00)
SELECT * FROM v_top_products;

-- D4  Upgrade: a MATERIALIZED view for the heavy one. Revenue per shop per month is
--     the figure most tiles are built from, and it is the slowest to compute. A
--     MATERIALIZED view (class 10) runs the query ONCE and stores the answer, so the
--     tiles that read it are instant. The cost: it does not follow new data until you
--     REFRESH it (Part P).
--     Expect: SELECT 147   (147 shop-months stored)
CREATE MATERIALIZED VIEW mv_store_month AS
SELECT store_id, sale_month,
       SUM(line_value)          AS revenue,
       COUNT(DISTINCT order_id) AS orders
FROM sales
GROUP BY store_id, sale_month;

-- D5  The monthly-trend tile (a line chart) reads the materialized view, not sales.
--     It carries a real DATE column (month_start) as well as a label, because a chart
--     tool draws a time axis from a date, not from text.
--     Expect: CREATE VIEW
CREATE OR REPLACE VIEW v_revenue_by_month AS
SELECT sale_month                    AS month_start,
       TO_CHAR(sale_month, 'YYYY-MM') AS month,
       SUM(revenue)                  AS revenue
FROM mv_store_month
GROUP BY sale_month
ORDER BY sale_month;
--     Expect: 23 rows (2025-01 ... 2026-11)
SELECT month, revenue FROM v_revenue_by_month ORDER BY month_start;

-- D6  The revenue-by-shop tile (a bar chart). Starts FROM stores so every shop is a
--     bar, with 0 for Kochi (class 15's spine idea, here just a LEFT JOIN because the
--     materialized view already has one row per shop-month).
--     Expect: CREATE VIEW
CREATE OR REPLACE VIEW v_revenue_by_store AS
SELECT s.city,
       COALESCE(SUM(sm.revenue), 0) AS revenue,
       COALESCE(SUM(sm.orders), 0)  AS orders
FROM stores s
LEFT JOIN mv_store_month sm ON sm.store_id = s.store_id
GROUP BY s.city
ORDER BY revenue DESC;
--     Expect: 8 rows (Mumbai 967534.00 608 ... Pune 147761.00 97; Kochi 0 0 last)
SELECT * FROM v_revenue_by_store;

-- D7  The target tile: each shop's 2026 target against actual. Targets LEFT JOIN the
--     materialized view on shop and month (class 15's two-column join).
--     Expect: CREATE VIEW
CREATE OR REPLACE VIEW v_target_vs_actual AS
SELECT s.city,
       SUM(t.target_revenue)       AS target,
       SUM(COALESCE(a.revenue, 0)) AS actual,
       ROUND(100.0 * SUM(COALESCE(a.revenue, 0)) / SUM(t.target_revenue), 1)
           AS pct_of_target
FROM store_targets t
JOIN stores s ON s.store_id = t.store_id
LEFT JOIN mv_store_month a ON a.store_id = t.store_id AND a.sale_month = t.target_month
GROUP BY s.city
ORDER BY pct_of_target DESC;
--     Expect: 7 rows (Hyderabad 118.0 first ... Kolkata 63.6 last)
SELECT * FROM v_target_vs_actual;

-- D8  OPTIONAL. The dashboard layer, listed: six tile views plus the materialized view. This is
--     what the chart tool connects to; it never touches the raw tables.
--     Expect: 6 rows (v_kpi_summary, v_member_segments, v_revenue_by_month,
--             v_revenue_by_store, v_target_vs_actual, v_top_products)
SELECT table_name
FROM information_schema.views
WHERE table_name LIKE 'v\_%'
ORDER BY table_name;


-- =====================================================================
--  PART B  |  SQL for a BI tool: shape it, then extract it
--  A chart tool (Excel, Google Sheets, Power BI, Metabase) wants its
--  data already shaped: one tidy table per chart, already totalled,
--  with clear column names and a real date column for any time axis.
--  The views in Part D are exactly that. All that is left is to hand
--  the tool a slice, and to get the numbers out as a file.
-- =====================================================================

-- B1  A chart tool draws a time axis from a DATE column, not from text. v_revenue_by_month
--     has both: month_start (the date, for the axis) and month (the label, for people).
--     Expect: 3 rows (2026-09-01 2026-09 190041.00; 2026-10-01 ...; 2026-11-01 ...)
SELECT month_start, month, revenue
FROM v_revenue_by_month
ORDER BY month_start DESC
LIMIT 3;

-- B2  A tile usually shows one period. "This year's monthly revenue" is a WHERE on the
--     date column; the chart tool passes the date range, the view stays unchanged.
--     Expect: 11 rows (2026-01 139263.00 ... 2026-11 274934.00)
SELECT month, revenue
FROM v_revenue_by_month
WHERE month_start >= '2026-01-01'
ORDER BY month_start;

-- B3  EXTRACT THE DATA (no SQL to run here; do it in pgAdmin):
--     1. Run  SELECT * FROM v_revenue_by_store;
--     2. In the Data Output panel, click the "Save results to file" (download) button.
--     3. Save as revenue_by_store.csv. Open it in Excel or Google Sheets.
--     That CSV is what you hand to a chart tool that cannot reach the database.
--     (psql users can instead run, in a terminal, not here:
--        \copy (SELECT * FROM v_revenue_by_store) TO 'revenue_by_store.csv' CSV HEADER )

-- B4  DRAW A CHART IN pgAdmin (no SQL to run here; do it in pgAdmin):
--     1. Run  SELECT city, revenue FROM v_revenue_by_store;
--     2. Above the Data Output grid, open the "Graph Visualiser" tab.
--     3. Chart type: Bar Chart. X axis: city. Y axis: revenue. Generate.
--     4. For the trend, run  SELECT month_start, revenue FROM v_revenue_by_month;
--        and draw a Line Chart with month_start on X. That is the dashboard, in pgAdmin.


-- =====================================================================
--  PART P  |  Deploy it: keep it fresh, record it, lock it down
--  A dashboard that only you can run on your laptop is not deployed.
--  Three things make it real: a way to refresh the stored numbers, a
--  record of what was released, and a login that can read the tiles
--  and nothing else.
-- =====================================================================

-- P1  Keep it fresh. The materialized view is a snapshot; new sales do not show until
--     it is rebuilt. Wrap the REFRESH in a PROCEDURE (class 12) so a scheduler can CALL
--     it every night with one line.
--     Expect: CREATE PROCEDURE
CREATE OR REPLACE PROCEDURE refresh_dashboard()
LANGUAGE plpgsql AS $$
BEGIN
    REFRESH MATERIALIZED VIEW mv_store_month;
    RAISE NOTICE 'Dashboard refreshed at %', now();
END;
$$;
--     Run it now. Messages shows the NOTICE, then CALL. A scheduler (pg_cron, cron,
--     any job runner) would CALL this nightly.
--     Expect: CALL   (Messages: NOTICE: Dashboard refreshed at ...)
CALL refresh_dashboard();

-- P2  OPTIONAL. Record the release. A tiny table says which version is live and when it went
--     the first thing you check when a number looks wrong.
--     Expect: CREATE TABLE
CREATE TABLE IF NOT EXISTS dashboard_release (
    version     TEXT PRIMARY KEY,
    deployed_on TIMESTAMP NOT NULL DEFAULT now(),
    note        TEXT
);
--     Expect: INSERT 0 1
INSERT INTO dashboard_release (version, note)
VALUES ('v1.0', 'first dashboard: 6 views, 1 materialized view, nightly refresh');
--     Expect: 1 row (v1.0, first dashboard: 6 views, 1 materialized view, nightly refresh)
SELECT version, note FROM dashboard_release ORDER BY deployed_on DESC;

-- P3  Lock it down. The owner should read the tiles and nothing else. A role with no
--     login yet (class 13), granted SELECT on the six views only, not on the tables.
--     Expect: CREATE ROLE
CREATE ROLE dashboard_reader;
--     Expect: GRANT
GRANT SELECT ON v_kpi_summary, v_revenue_by_store, v_revenue_by_month,
                v_top_products, v_target_vs_actual, v_member_segments
      TO dashboard_reader;
--     Become the reader and read a tile: it works, because a view runs with its
--     owner's rights (class 13).
--     Expect: SET
SET ROLE dashboard_reader;
--     Expect: 8 rows (Mumbai 967534.00 608 ... Kochi 0 0)
SELECT * FROM v_revenue_by_store;
--     FAILS ON PURPOSE. The reader was given the tiles, not the data behind them.
--     Expect: ERROR: permission denied for view sales
SELECT * FROM sales LIMIT 1;
--     Back to yourself.
--     Expect: RESET
RESET ROLE;

-- P4  OPTIONAL. Smoke test after a deploy: does a tile still agree with the raw data? If these
--     two numbers differ, the materialized view is stale and needs a refresh.
--     Expect: 1 row (3913418.00, 3913418.00)
SELECT (SELECT revenue FROM v_kpi_summary)  AS tile_revenue,
       (SELECT SUM(line_value) FROM sales)  AS live_revenue;


-- =====================================================================
--  PART Z  |  Capstone
-- =====================================================================

-- Z1  Pick ONE of the owner's ten questions (class 14) and show its finished tile.
--     Here: "which shops are below target this year?" -- already a view, ready to chart.
--     Your turn: choose a different tile, SELECT it, then export it (B3) or chart it
--     (B4) and post the picture.
--     Expect: 4 rows below 100 (Chennai 96.8, Pune 96.6, Mumbai 87.1, Kolkata 63.6)
SELECT city, target, actual, pct_of_target
FROM v_target_vs_actual
WHERE pct_of_target < 100
ORDER BY pct_of_target DESC;


-- =====================================================================
--  PRACTICE SET  |  8 questions with answers
--  Run the setup first if you want a clean start. Cover the answer,
--  write your own, then compare.
--
--  Level 1 - build a tile
--    Q1  A view v_revenue_by_category: category_name and revenue, biggest first.
--                                                                        (6 rows)
--    Q2  A view v_payment_mix: payment_method, orders, and share of all orders as a
--        percentage. (This one needs the orders table, not sales: it counts every
--        order, not just completed lines.)                              (3 rows)
--  Level 2 - read and extract
--    Q3  From v_revenue_by_month, just the three months of 2026 with the highest
--        revenue.                                                        (3 rows)
--    Q4  From v_top_products, the products that sold more than 200 units.
--    Q5  List every dashboard view and materialized view in the database.
--  Level 3 - deploy
--    Q6  Add a v1.1 row to dashboard_release with a note of your choice, then show
--        the full release history newest first.
--    Q7  Grant the reader an extra tile (v_revenue_by_category from Q1), become the
--        reader, read it, then reset.
--  Level 4 - no query needed
--    Q8  When should a tile be a plain VIEW and when a MATERIALIZED VIEW? What is the
--        one extra job a materialized view brings, and how did we handle it?
-- =====================================================================

-- Q1  Expect: CREATE VIEW, then 6 rows (Grocery 1093859.00; Home & Kitchen 933511.00;
--             Electronics 825271.00; Clothing 546899.00; Beverages 306475.00;
--             Personal Care 207403.00)
CREATE OR REPLACE VIEW v_revenue_by_category AS
SELECT c.category_name, SUM(s.line_value) AS revenue
FROM sales s
JOIN products p ON p.product_id = s.product_id
JOIN categories c ON c.category_id = p.category_id
GROUP BY c.category_name
ORDER BY revenue DESC;
SELECT * FROM v_revenue_by_category;

-- Q2  Expect: CREATE VIEW, then 3 rows (UPI 1303 44.9; Card 869 30.0; Cash 728 25.1)
CREATE OR REPLACE VIEW v_payment_mix AS
SELECT payment_method,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS share_pct
FROM orders
GROUP BY payment_method
ORDER BY orders DESC;
SELECT * FROM v_payment_mix;

-- Q3  Expect: 3 rows (2026-11 274934.00; 2026-10 232931.00; 2026-09 190041.00)
SELECT month, revenue
FROM v_revenue_by_month
WHERE month_start >= '2026-01-01'
ORDER BY revenue DESC
LIMIT 3;

-- Q4  Expect: 6 rows (Basmati Rice 5 kg 638; Wheat Atta 10 kg 719; Women's Kurti 253;
--             Bedsheet Double 241; Non-stick Pan 24 cm 239; Tea Powder 500 g 690)
SELECT product_name, units
FROM v_top_products
WHERE units > 200
ORDER BY rank;

-- Q5  Expect: v_ views (6) plus mv_store_month; use two catalogs.
--             Views: 7 rows if you count v_revenue_by_category from Q1.
SELECT table_name AS object_name, 'view' AS kind
FROM information_schema.views
WHERE table_name LIKE 'v\_%'
UNION ALL
SELECT matviewname, 'materialized view'
FROM pg_matviews
WHERE matviewname = 'mv_store_month'
ORDER BY kind, object_name;

-- Q6  Expect: INSERT 0 1, then 2 rows (v1.1 newest, then v1.0)
INSERT INTO dashboard_release (version, note)
VALUES ('v1.1', 'added category and payment tiles');
SELECT version, note FROM dashboard_release ORDER BY deployed_on DESC;

-- Q7  Run one statement at a time.
--     Expect: GRANT
GRANT SELECT ON v_revenue_by_category TO dashboard_reader;
--     Expect: SET
SET ROLE dashboard_reader;
--     Expect: 6 rows (Grocery 1093859.00 first)
SELECT * FROM v_revenue_by_category;
--     Expect: RESET
RESET ROLE;

-- Q8  A plain VIEW re-runs its query every time it is read: always current, but as slow
--     as the query. A MATERIALIZED VIEW stores the answer once: instant to read, but
--     frozen until you REFRESH it. Use a plain view for light queries and anything that
--     must be up to the second; use a materialized view for a heavy aggregation behind
--     a dashboard, where "a few minutes old" is fine. The extra job is the refresh: we
--     wrapped REFRESH MATERIALIZED VIEW in the refresh_dashboard() procedure and have a
--     scheduler CALL it each night.

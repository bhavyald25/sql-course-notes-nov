-- =====================================================================
--  SQL CLASS 15  |  Every query from the class, in order, with explanations
--  RetailMart project, part 2 of 3: the report queries. One reusable
--  view (sales), then window functions on real data (LAG, running
--  totals, share of total, top N per shop, rank within a month), then
--  the joins a report needs (a month spine so empty months show 0,
--  actual against target, member segments). 12 report queries to take
--  home (the sql_mini_1 assignment) at the end.
-- =====================================================================
--  HOW TO USE THIS FILE
--  1. Run setup/class15_setup.sql first. It rebuilds RetailMart and adds
--     two things: the store_targets table and the sales view.
--  2. Open this file in the Query Tool (folder icon -> Open File).
--  3. Highlight ONE statement and press F5. A WITH query is one statement:
--     highlight from WITH down to the final semicolon.
--  4. Compare your result with the "Expect" line written above it.
--
--  Every statement today is a SELECT: nothing changes the data, nothing
--  fails on purpose, and the practice set needs no setup re-run. The
--  data is built by a formula, so your numbers match these comments
--  exactly.
--
--  Almost every query starts FROM sales. sales is a view (class 10): one
--  row per line of a COMPLETED receipt, with the receipt's date, month
--  (sale_month), shop and member already on it, and line_value worked
--  out. It replaces the three-table join and the status filter you
--  typed all day yesterday. Cancelled and returned receipts are NOT in
--  it; questions about them still use the orders table.
--
--  TRY IT YOURSELF  = write it before looking at the answer below it.
--  EXTRA CHALLENGE  = optional, a little harder.
--  [null]           = how pgAdmin shows an empty box.
-- =====================================================================


-- =====================================================================
--  PART 0  |  Check that the setup worked
-- =====================================================================

-- 0.1  The same 2,900 receipts as yesterday; 75 monthly targets; the sales view
--      holds the 5,445 completed lines, worth the revenue you know.
--      Expect: 1 row (2900, 75, 5445, 3913418.00)
SELECT (SELECT COUNT(*) FROM orders)        AS orders,
       (SELECT COUNT(*) FROM store_targets) AS targets,
       (SELECT COUNT(*) FROM sales)         AS sales_lines,
       (SELECT SUM(line_value) FROM sales)  AS revenue;

-- 0.2  What a row of sales looks like. Receipt 1002 is missing: it was returned.
--      Expect: 5 rows (1001 lines for products 3 and 10, 1003 for 2 and 19, 1004 for 6;
--              sale_month 2025-01-01 on all)
SELECT * FROM sales ORDER BY order_id, product_id LIMIT 5;


-- =====================================================================
--  PART R  |  Yesterday's last question, and why a CTE makes it short
--  Question 1 of the owner's list: which shops grew and which shrank?
--  Yesterday's version repeated a 100-character SUM ... FILTER four
--  times. With the sales view and a CTE it becomes two short steps.
-- =====================================================================

-- R1  Basic version: revenue per shop, Jan-Nov 2025 and Jan-Nov 2026 side by side.
--     FROM sales means no join to orders, no status filter, and line_value is ready.
--     Expect: 7 rows (Mumbai 468168.00 447577.00 first ... Pune [null] 147761.00,
--             Kolkata 163186.00 114461.00 last)
SELECT s.city,
       SUM(line_value) FILTER (WHERE order_date BETWEEN '2025-01-01' AND '2025-11-30')
           AS jan_nov_2025,
       SUM(line_value) FILTER (WHERE order_date BETWEEN '2026-01-01' AND '2026-11-30')
           AS jan_nov_2026
FROM sales
JOIN stores s ON s.store_id = sales.store_id
GROUP BY s.city
ORDER BY jan_nov_2026 DESC;

-- R2  Upgrade: name that result by_year in a CTE (class 5), then the growth column is
--     ordinary arithmetic on two short names. Pune's growth is [null] (nothing to
--     divide by); NULLS LAST keeps it at the bottom.
--     Expect: 7 rows (Hyderabad 30.2, Bangalore 16.9, Delhi 13.0, Chennai 6.6,
--             Mumbai -4.4, Kolkata -29.9, Pune [null])
WITH by_year AS (
    SELECT s.city,
           SUM(line_value) FILTER (WHERE order_date BETWEEN '2025-01-01' AND '2025-11-30')
               AS y2025,
           SUM(line_value) FILTER (WHERE order_date BETWEEN '2026-01-01' AND '2026-11-30')
               AS y2026
    FROM sales
    JOIN stores s ON s.store_id = sales.store_id
    GROUP BY s.city
)
SELECT city, y2025, y2026,
       ROUND(100.0 * (y2026 - y2025) / y2025, 1) AS growth_pct
FROM by_year
ORDER BY growth_pct DESC NULLS LAST;

-- R3  Which shops shrank? Yesterday this needed HAVING; on a CTE it is a plain WHERE,
--     because by_year's columns are ordinary columns by then.
--     Expect: 2 rows (Mumbai 468168.00 447577.00; Kolkata 163186.00 114461.00)
WITH by_year AS (
    SELECT s.city,
           SUM(line_value) FILTER (WHERE order_date BETWEEN '2025-01-01' AND '2025-11-30')
               AS y2025,
           SUM(line_value) FILTER (WHERE order_date BETWEEN '2026-01-01' AND '2026-11-30')
               AS y2026
    FROM sales
    JOIN stores s ON s.store_id = sales.store_id
    GROUP BY s.city
)
SELECT city, y2025, y2026
FROM by_year
WHERE y2026 < y2025
ORDER BY y2025 DESC;

-- R4  EXTRA CHALLENGE: question 7, why Delhi? Cancellation rate by shop AND payment
--     method, groups of at least 30 receipts, worst five. Cancelled receipts are not
--     in sales, so this one reads the orders table.
--     Expect: 5 rows (Kolkata Cash 18.3, Delhi Cash 15.5, Hyderabad Cash 15.0,
--             Delhi UPI 14.2, Delhi Card 12.9)
SELECT s.city, o.payment_method, COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) FILTER (WHERE o.status = 'Cancelled') / COUNT(*), 1)
           AS cancel_pct
FROM orders o
JOIN stores s ON s.store_id = o.store_id
GROUP BY s.city, o.payment_method
HAVING COUNT(*) >= 30
ORDER BY cancel_pct DESC
LIMIT 5;


-- =====================================================================
--  PART N  |  Window functions on real data
--  Classes 6 and 7 taught ROW_NUMBER, RANK, DENSE_RANK, PARTITION BY,
--  running SUM and LAG on a 12-row table. Today the same words answer
--  the owner's questions 9, 2 and 5. The pattern is always the same:
--  a CTE does the GROUP BY first, the window function runs on top.
-- =====================================================================

-- N1  Basic version: revenue per month of 2026. Just a GROUP BY on the view.
--     Expect: 11 rows (2026-01 139263.00 ... 2026-10 232931.00, 2026-11 274934.00)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month,
       SUM(line_value) AS revenue
FROM sales
WHERE sale_month >= '2026-01-01'
GROUP BY sale_month
ORDER BY sale_month;

-- N2  Upgrade: question 9, month-on-month. Put N1 in a CTE called monthly, then
--     LAG(revenue) OVER (ORDER BY sale_month) copies the previous row's revenue onto
--     this row (class 7). January has no previous month: [null].
--     Expect: 11 rows (2026-01 139263.00 [null]; 2026-02 130853.00 139263.00; ...
--             2026-11 274934.00 232931.00)
WITH monthly AS (
    SELECT sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY sale_month
)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month,
       revenue,
       LAG(revenue) OVER (ORDER BY sale_month) AS previous_month
FROM monthly
ORDER BY sale_month;

-- N3  The change and the growth %: this month minus the previous one, then divided by
--     the previous one. Festival months October (+22.6 %) and November (+18.0 %).
--     Expect: 11 rows (2026-01 [null] [null]; 2026-02 -8410.00 -6.0;
--             2026-03 42819.00 32.7; ... 2026-10 42890.00 22.6; 2026-11 42003.00 18.0)
WITH monthly AS (
    SELECT sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY sale_month
)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month,
       revenue,
       revenue - LAG(revenue) OVER (ORDER BY sale_month) AS change,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY sale_month))
                   / LAG(revenue) OVER (ORDER BY sale_month), 1) AS growth_pct
FROM monthly
ORDER BY sale_month;

-- N4  The running total: SUM(revenue) OVER (ORDER BY sale_month) adds up everything
--     so far (class 7). The last row is the year to date, 1992107.00, the same figure
--     as R1's 2026 column.
--     Expect: 11 rows (2026-01 139263.00 139263.00; 2026-02 130853.00 270116.00; ...
--             2026-11 274934.00 1992107.00)
WITH monthly AS (
    SELECT sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY sale_month
)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month,
       revenue,
       SUM(revenue) OVER (ORDER BY sale_month) AS running_total
FROM monthly
ORDER BY sale_month;

-- N5  EXTRA CHALLENGE: a 3-month moving average smooths the ups and downs. The frame
--     ROWS BETWEEN 2 PRECEDING AND CURRENT ROW means "this row and the two before it".
--     Expect: 11 rows (2026-01 139263; 2026-02 135058; 2026-03 147929; ...
--             2026-11 232635)
WITH monthly AS (
    SELECT sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY sale_month
)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month,
       revenue,
       ROUND(AVG(revenue) OVER (ORDER BY sale_month
                                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)) AS avg_3_months
FROM monthly
ORDER BY sale_month;

-- N6  Share of total, the short way. Yesterday K7 needed a four-line subquery for the
--     grand total. SUM(revenue) OVER () with EMPTY brackets is the total of all rows,
--     written next to each row (class 6's very first OVER). Same six shares as K7.
--     Expect: 6 rows (Grocery 1093859.00 28.0, Home & Kitchen 933511.00 23.9,
--             Electronics 825271.00 21.1, Clothing 546899.00 14.0,
--             Beverages 306475.00 7.8, Personal Care 207403.00 5.3)
WITH by_category AS (
    SELECT c.category_name, SUM(line_value) AS revenue
    FROM sales
    JOIN products p ON p.product_id = sales.product_id
    JOIN categories c ON c.category_id = p.category_id
    GROUP BY c.category_name
)
SELECT category_name, revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS share_pct
FROM by_category
ORDER BY revenue DESC;
--     The same idea with a rank beside it: the top products, each with its share.
--     Expect: 6 rows (Pressure Cooker 5 L 343044.00 1 8.8; Basmati Rice 5 kg 318362.00
--             2 8.1; Wheat Atta 10 kg 301980.00 3 7.7; ... Women's Kurti 227447.00 6 5.8)
WITH by_product AS (
    SELECT p.product_name, SUM(line_value) AS revenue
    FROM sales
    JOIN products p ON p.product_id = sales.product_id
    GROUP BY p.product_name
)
SELECT product_name, revenue,
       RANK() OVER (ORDER BY revenue DESC) AS rnk,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS share_pct
FROM by_product
ORDER BY revenue DESC
LIMIT 6;

-- N7  Question 2: the five products each shop must never run out of. Basic version:
--     ONE shop (Chennai), products by units, with ROW_NUMBER and RANK side by side.
--     Toor Dal and Cola tie on 148: RANK gives both 3 and skips 4; ROW_NUMBER breaks
--     the tie (by product_id) so every row gets its own number. For "top 5" you want
--     ROW_NUMBER: exactly five rows, always.
--     Expect: 8 rows (Filter Coffee 200 g 166 1 1; Tea Powder 500 g 152 2 2;
--             Toor Dal 1 kg 148 3 3; Cola 2 L 148 4 3; Wheat Atta 10 kg 136 5 5; ...)
WITH chennai AS (
    SELECT product_id, SUM(quantity) AS units
    FROM sales
    WHERE store_id = 1
    GROUP BY product_id
)
SELECT p.product_name, units,
       ROW_NUMBER() OVER (ORDER BY units DESC, p.product_id) AS row_num,
       RANK()       OVER (ORDER BY units DESC)               AS rnk
FROM chennai
JOIN products p ON p.product_id = chennai.product_id
ORDER BY units DESC, p.product_id
LIMIT 8;
--     Upgrade: every shop at once. GROUP BY store_id too, PARTITION BY store_id so the
--     numbering restarts for each shop (class 7), then keep row_num <= 5 in an outer
--     query (a window function cannot go in WHERE, so the CTE does the numbering).
--     Expect: 35 rows (Chennai 1 Filter Coffee 200 g 166 ... Chennai 5 Wheat Atta 10 kg
--             136; Mumbai 1 Toor Dal 1 kg 181; ... Pune 5 Sunflower Oil 1 L 27)
WITH per_store AS (
    SELECT store_id, product_id, SUM(quantity) AS units
    FROM sales
    GROUP BY store_id, product_id
),
numbered AS (
    SELECT store_id, product_id, units,
           ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY units DESC, product_id)
               AS row_num
    FROM per_store
)
SELECT s.city, n.row_num, p.product_name, n.units
FROM numbered n
JOIN stores s ON s.store_id = n.store_id
JOIN products p ON p.product_id = n.product_id
WHERE n.row_num <= 5
ORDER BY s.store_id, n.row_num;

-- N8  Rank the shops within each month: who was first in each month of 2026? Same
--     shape as N7 with the roles swapped: PARTITION BY the month, ORDER BY revenue.
--     Expect: 11 rows (2026-01 Mumbai 40888.00; 2026-02 Bangalore 32254.00;
--             2026-03 Chennai 39505.00; ... 2026-10 Mumbai 50670.00;
--             2026-11 Bangalore 54302.00)
WITH store_month AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY store_id, sale_month
),
ranked AS (
    SELECT store_id, sale_month, revenue,
           RANK() OVER (PARTITION BY sale_month ORDER BY revenue DESC) AS rnk
    FROM store_month
)
SELECT TO_CHAR(r.sale_month, 'YYYY-MM') AS month, s.city, r.revenue
FROM ranked r
JOIN stores s ON s.store_id = r.store_id
WHERE r.rnk = 1
ORDER BY r.sale_month;
--     How often each shop came first, and how often in the top three.
--     Expect: 7 rows (Mumbai 6 10; Bangalore 3 10; Chennai 2 8; Delhi 0 3;
--             Hyderabad 0 2; Kolkata 0 0; Pune 0 0)
WITH store_month AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY store_id, sale_month
),
ranked AS (
    SELECT store_id, sale_month, revenue,
           RANK() OVER (PARTITION BY sale_month ORDER BY revenue DESC) AS rnk
    FROM store_month
)
SELECT s.city,
       COUNT(*) FILTER (WHERE r.rnk = 1)  AS months_first,
       COUNT(*) FILTER (WHERE r.rnk <= 3) AS months_top3
FROM ranked r
JOIN stores s ON s.store_id = r.store_id
GROUP BY s.city
ORDER BY months_first DESC, months_top3 DESC;

-- N9  TRY IT YOURSELF: the top 3 CATEGORIES in each shop by revenue (N7's shape with
--     categories instead of products, RANK is fine here).
--     Expect: 21 rows (Chennai 1 Grocery 219512.00, 2 Home & Kitchen 183580.00,
--             3 Electronics 124234.00; Mumbai 1 Grocery 258995.00; ...
--             Pune 1 Grocery 42443.00, 2 Electronics 41978.00, 3 Clothing 27252.00)
WITH store_category AS (
    SELECT sales.store_id, c.category_name, SUM(line_value) AS revenue
    FROM sales
    JOIN products p ON p.product_id = sales.product_id
    JOIN categories c ON c.category_id = p.category_id
    GROUP BY sales.store_id, c.category_name
),
ranked AS (
    SELECT store_id, category_name, revenue,
           RANK() OVER (PARTITION BY store_id ORDER BY revenue DESC) AS rnk
    FROM store_category
)
SELECT s.city, r.rnk, r.category_name, r.revenue
FROM ranked r
JOIN stores s ON s.store_id = r.store_id
WHERE r.rnk <= 3
ORDER BY s.store_id, r.rnk;


-- =====================================================================
--  PART J  |  The joins a report needs
--  Three report shapes that come up in every business: a month-by-shop
--  grid with no holes, actual against target, and customer segments.
-- =====================================================================

-- J1  The hole problem. Revenue per shop per month for 2026 straight from sales gives
--     75 rows, not 88: Pune has no January or February, Kochi has nothing at all.
--     A report grid needs every shop in every month, with 0 where nothing sold.
--     Expect: 1 row (75)
SELECT COUNT(*) AS rows_from_sales
FROM (SELECT store_id, sale_month
      FROM sales
      WHERE sale_month >= '2026-01-01'
      GROUP BY store_id, sale_month) AS g;
--     The fix is a SPINE: every shop CROSS JOINed (class 3) with every month, 8 x 11 =
--     88 rows, then the sales LEFT JOINed onto it, then COALESCE for the zeros
--     (yesterday's rule 2, applied to two dimensions at once). Pune's eleven rows:
--     Expect: 11 rows (2026-01 0, 2026-02 0, 2026-03 7124.00, ... 2026-11 31922.00)
WITH months AS (
    SELECT DISTINCT sale_month
    FROM sales
    WHERE sale_month >= '2026-01-01'
),
store_month AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY store_id, sale_month
)
SELECT s.city, TO_CHAR(m.sale_month, 'YYYY-MM') AS month,
       COALESCE(sm.revenue, 0) AS revenue
FROM stores s
CROSS JOIN months m
LEFT JOIN store_month sm ON sm.store_id = s.store_id AND sm.sale_month = m.sale_month
WHERE s.city = 'Pune'
ORDER BY m.sale_month;
--     The whole grid summarised: every shop has 11 rows now; Kochi 0, Pune 9 of 11.
--     Expect: 8 rows (Mumbai 11 11 447577.00; ... Pune 11 9 147761.00;
--             Kolkata 11 11 114461.00; Kochi 11 0 0)
WITH months AS (
    SELECT DISTINCT sale_month
    FROM sales
    WHERE sale_month >= '2026-01-01'
),
store_month AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month >= '2026-01-01'
    GROUP BY store_id, sale_month
)
SELECT s.city,
       COUNT(*)                     AS months,
       COUNT(sm.revenue)            AS months_with_sales,
       COALESCE(SUM(sm.revenue), 0) AS total
FROM stores s
CROSS JOIN months m
LEFT JOIN store_month sm ON sm.store_id = s.store_id AND sm.sale_month = m.sale_month
GROUP BY s.city
ORDER BY total DESC;

-- J2  Actual against target. First the new table: one row per shop per month of 2026
--     with the revenue head office asked for (10 % above the same month of 2025; Pune
--     typed in as a ramp; Kochi has none).
--     Expect: 20 rows (store 1: 2026-01 38000.00 ... 2026-11 39000.00;
--             store 7: 2026-03 8000.00 ... 2026-11 30000.00)
SELECT * FROM store_targets WHERE store_id IN (1, 7) ORDER BY store_id, target_month;
--     Basic version: Chennai, month by month. A CTE for the actuals, LEFT JOIN from the
--     targets (so a month with a target and no sales would still show, as 0), and the
--     two columns a manager reads first: the variance and the % achieved.
--     Expect: 11 rows (2026-01 38000.00 32403.00 -5597.00 85.3; ...
--             2026-04 18000.00 33393.00 15393.00 185.5; ...
--             2026-11 39000.00 43938.00 4938.00 112.7)
WITH actual AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    GROUP BY store_id, sale_month
)
SELECT TO_CHAR(t.target_month, 'YYYY-MM') AS month,
       t.target_revenue,
       COALESCE(a.revenue, 0)                    AS actual,
       COALESCE(a.revenue, 0) - t.target_revenue AS variance,
       ROUND(100.0 * COALESCE(a.revenue, 0) / t.target_revenue, 1) AS pct_of_target
FROM store_targets t
LEFT JOIN actual a ON a.store_id = t.store_id AND a.sale_month = t.target_month
WHERE t.store_id = 1
ORDER BY t.target_month;
--     Upgrade: every shop in one row each: months missed, total target, total actual,
--     % achieved. Hyderabad beat its targets; Kolkata reached 64 %.
--     Expect: 7 rows (Hyderabad 11 4 214000.00 252555.00 118.0;
--             Bangalore 11 7 370000.00 392790.00 106.2; Delhi 11 5 ... 102.8;
--             Chennai 11 6 ... 96.8; Pune 9 4 ... 96.6; Mumbai 11 7 ... 87.1;
--             Kolkata 11 9 180000.00 114461.00 63.6)
WITH actual AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    GROUP BY store_id, sale_month
)
SELECT s.city,
       COUNT(*) AS months,
       COUNT(*) FILTER (WHERE COALESCE(a.revenue, 0) < t.target_revenue) AS months_missed,
       SUM(t.target_revenue)          AS target,
       SUM(COALESCE(a.revenue, 0))    AS actual,
       ROUND(100.0 * SUM(COALESCE(a.revenue, 0)) / SUM(t.target_revenue), 1) AS pct_of_target
FROM store_targets t
JOIN stores s ON s.store_id = t.store_id
LEFT JOIN actual a ON a.store_id = t.store_id AND a.sale_month = t.target_month
GROUP BY s.city
ORDER BY pct_of_target DESC;
--     Shops that missed their target in six months or more: a HAVING on the FILTERed
--     count. Bangalore is on the list although it beat its yearly total: two strong
--     festival months hid seven weak ones.
--     Expect: 4 rows (Kolkata 9, Bangalore 7, Mumbai 7, Chennai 6)
WITH actual AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    GROUP BY store_id, sale_month
)
SELECT s.city,
       COUNT(*) FILTER (WHERE COALESCE(a.revenue, 0) < t.target_revenue) AS months_missed
FROM store_targets t
JOIN stores s ON s.store_id = t.store_id
LEFT JOIN actual a ON a.store_id = t.store_id AND a.sale_month = t.target_month
GROUP BY s.city
HAVING COUNT(*) FILTER (WHERE COALESCE(a.revenue, 0) < t.target_revenue) >= 6
ORDER BY months_missed DESC;

-- J3  Question 5, deeper: who are our members, really? Three numbers per member, the
--     classic RFM: Recency (days since the last receipt, counted from 2026-11-30, the
--     last day in the data), Frequency (receipts), Monetary (spent). One GROUP BY on
--     sales; walk-ins are left out because they cannot be recognised.
--     Expect: 5 rows (Aarav Mehta 2 40 77851.00; Sneha Kulkarni 2 35 58129.00;
--             Rohan Iyer 0 30 56167.00; Meera Pillai 2 34 55527.00;
--             Divya Menon 26 27 54485.00)
WITH rfm AS (
    SELECT customer_id,
           DATE '2026-11-30' - MAX(order_date) AS days_since_last,
           COUNT(DISTINCT order_id)            AS receipts,
           SUM(line_value)                     AS spent
    FROM sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT c.customer_name, rfm.days_since_last, rfm.receipts, rfm.spent
FROM rfm
JOIN customers c ON c.customer_id = rfm.customer_id
ORDER BY rfm.spent DESC
LIMIT 5;
--     Upgrade: a SEGMENT for each member with CASE (class 1), tested top to bottom:
--     20+ receipts = Loyal; otherwise nothing for 180 days = Lapsed; otherwise 5+
--     receipts = Regular; otherwise Occasional. Then GROUP BY the segment.
--     Expect: 4 rows (Regular 75 7.7 11270 845240.00; Loyal 10 33.0 55110 551096.00;
--             Occasional 131 2.1 3443 451039.00; Lapsed 103 1.8 2989 307845.00)
WITH rfm AS (
    SELECT customer_id,
           DATE '2026-11-30' - MAX(order_date) AS days_since_last,
           COUNT(DISTINCT order_id)            AS receipts,
           SUM(line_value)                     AS spent
    FROM sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
segmented AS (
    SELECT *,
           CASE WHEN receipts >= 20         THEN 'Loyal'
                WHEN days_since_last > 180  THEN 'Lapsed'
                WHEN receipts >= 5          THEN 'Regular'
                ELSE                             'Occasional'
           END AS segment
    FROM rfm
)
SELECT segment,
       COUNT(*)                AS members,
       ROUND(AVG(receipts), 1) AS avg_receipts,
       ROUND(AVG(spent))       AS avg_spent,
       SUM(spent)              AS total_spent
FROM segmented
GROUP BY segment
ORDER BY total_spent DESC;

-- J4  EXTRA CHALLENGE: NTILE(4) deals the members into four equal groups by spend
--     (quartiles). The top quarter of members brings 65 % of member revenue.
--     Expect: 4 rows (1 80 1406251.00 65.2; 2 80 452943.00 21.0;
--             3 80 228010.00 10.6; 4 79 68016.00 3.2)
WITH rfm AS (
    SELECT customer_id, SUM(line_value) AS spent
    FROM sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
quartiles AS (
    SELECT customer_id, spent,
           NTILE(4) OVER (ORDER BY spent DESC) AS quartile
    FROM rfm
)
SELECT quartile,
       COUNT(*)   AS members,
       SUM(spent) AS total_spent,
       ROUND(100.0 * SUM(spent) / SUM(SUM(spent)) OVER (), 1) AS share_pct
FROM quartiles
GROUP BY quartile
ORDER BY quartile;

-- J5  EXTRA CHALLENGE: products bought together. A self join (class 2) of order_items
--     with itself on the same receipt; x.product_id < y.product_id lists each pair once.
--     Expect: 5 rows (Sunflower Oil 1 L + Orange Juice 1 L 80; Basmati Rice 5 kg +
--             Mineral Water 1 L 69; Toor Dal 1 kg + Cola 2 L 67;
--             Wheat Atta 10 kg + Filter Coffee 200 g 65; Sugar 1 kg + Shampoo 340 ml 63)
SELECT pa.product_name AS product_a, pb.product_name AS product_b, COUNT(*) AS times_together
FROM order_items x
JOIN order_items y ON y.order_id = x.order_id AND x.product_id < y.product_id
JOIN orders o     ON o.order_id = x.order_id AND o.status = 'Completed'
JOIN products pa  ON pa.product_id = x.product_id
JOIN products pb  ON pb.product_id = y.product_id
GROUP BY pa.product_name, pb.product_name
ORDER BY times_together DESC, product_a, product_b
LIMIT 5;


-- =====================================================================
--  PART Z  |  Final question
-- =====================================================================

-- Z1  Each shop's best month ever. Revenue per shop per month in a CTE, RANK within
--     each shop, keep rank 1.
--     Expect: 7 rows (Mumbai 2025-10 71283.00; Bangalore 2026-11 54302.00;
--             Chennai 2025-10 44445.00; Hyderabad 2026-11 42631.00;
--             Delhi 2026-10 41543.00; Pune 2026-11 31922.00; Kolkata 2025-12 23981.00)
WITH store_month AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    GROUP BY store_id, sale_month
),
ranked AS (
    SELECT store_id, sale_month, revenue,
           RANK() OVER (PARTITION BY store_id ORDER BY revenue DESC) AS rnk
    FROM store_month
)
SELECT s.city, TO_CHAR(r.sale_month, 'YYYY-MM') AS best_month, r.revenue
FROM ranked r
JOIN stores s ON s.store_id = r.store_id
WHERE r.rnk = 1
ORDER BY r.revenue DESC;


-- =====================================================================
--  PRACTICE SET  |  sql_mini_1: 12 report queries with answers
--  No setup re-run needed. Start every query FROM sales unless the
--  question says otherwise. Cover the answer, write your own, compare.
--
--  Level 1 - one window function
--    P1  Revenue per month of 2025 with a running total.                  (12 rows)
--    P2  The three months of 2025 with the biggest rise over the month
--        before (LAG).                                                      (3 rows)
--    P3  Each shop's share of total revenue, as a percentage.               (7 rows)
--    P4  Rank the shops by average order value.                             (7 rows)
--  Level 2 - PARTITION BY
--    P5  The top 3 products by revenue in each category.                   (18 rows)
--    P6  The biggest-spending member in each city.                         (10 rows)
--    P7  Each shop's SECOND-best month.                                     (7 rows)
--  Level 3 - report joins
--    P8  A spine of every shop x every month of 2025: for each shop, how
--        many months had sales and the total.                               (8 rows)
--    P9  Pune, month by month: target, actual, % of target.                 (9 rows)
--    P10 Which shops beat their target in October 2026?                     (2 rows)
--    P11 Pune's running total since it opened.                              (9 rows)
--  Level 4 - no query needed
--    P12 In Chennai, Toor Dal and Cola both sold 148 units, third place. Write
--        the numbers ROW_NUMBER, RANK and DENSE_RANK give to Toor Dal, Cola and
--        the next product (Wheat Atta, 136). Which one would you use for a
--        "top 5" list, and why?
-- =====================================================================

-- P1  Expect: 12 rows (2025-01 123599.00 123599.00; ... 2025-12 177700.00 1921311.00)
WITH monthly AS (
    SELECT sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month < '2026-01-01'
    GROUP BY sale_month
)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month, revenue,
       SUM(revenue) OVER (ORDER BY sale_month) AS running_total
FROM monthly
ORDER BY sale_month;

-- P2  Expect: 3 rows (2025-10 234984.00 58676.00; 2025-08 176938.00 40880.00;
--             2025-03 138598.00 22972.00)
WITH monthly AS (
    SELECT sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month < '2026-01-01'
    GROUP BY sale_month
)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month, revenue,
       revenue - LAG(revenue) OVER (ORDER BY sale_month) AS rise
FROM monthly
ORDER BY rise DESC NULLS LAST
LIMIT 3;

-- P3  Expect: 7 rows (Mumbai 967534.00 24.7; Bangalore 751718.00 19.2; Chennai 18.4;
--             Delhi 14.2; Hyderabad 11.9; Kolkata 7.7; Pune 147761.00 3.8)
WITH by_store AS (
    SELECT s.city, SUM(line_value) AS revenue
    FROM sales
    JOIN stores s ON s.store_id = sales.store_id
    GROUP BY s.city
)
SELECT city, revenue,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 1) AS share_pct
FROM by_store
ORDER BY revenue DESC;

-- P4  Expect: 7 rows (Hyderabad 1623.66 1; Kolkata 1604.40 2; Mumbai 1591.34 3;
--             Delhi 1546.96 4; Pune 1523.31 5; Bangalore 1500.44 6; Chennai 1452.33 7)
WITH by_store AS (
    SELECT s.city,
           ROUND(SUM(line_value) / COUNT(DISTINCT order_id), 2) AS avg_order_value
    FROM sales
    JOIN stores s ON s.store_id = sales.store_id
    GROUP BY s.city
)
SELECT city, avg_order_value,
       RANK() OVER (ORDER BY avg_order_value DESC) AS rnk
FROM by_store
ORDER BY rnk;

-- P5  Expect: 18 rows (Beverages 1 Filter Coffee 200 g 141330.00, 2 Orange Juice 1 L,
--             3 Cola 2 L; Clothing 1 Women's Kurti; ... Personal Care 3 Bath Soap 4-pack)
WITH by_product AS (
    SELECT c.category_name, p.product_name, SUM(line_value) AS revenue
    FROM sales
    JOIN products p ON p.product_id = sales.product_id
    JOIN categories c ON c.category_id = p.category_id
    GROUP BY c.category_name, p.product_name
),
ranked AS (
    SELECT category_name, product_name, revenue,
           RANK() OVER (PARTITION BY category_name ORDER BY revenue DESC) AS rnk
    FROM by_product
)
SELECT category_name, rnk, product_name, revenue
FROM ranked
WHERE rnk <= 3
ORDER BY category_name, rnk;

-- P6  Expect: 10 rows (Chennai Aarav Mehta 77851.00; Bangalore Sneha Kulkarni 58129.00;
--             Mumbai Divya Menon 54485.00; ... Coimbatore Kavya Krishnan 10498.00)
WITH by_member AS (
    SELECT c.city, c.customer_name, SUM(line_value) AS spent
    FROM sales
    JOIN customers c ON c.customer_id = sales.customer_id
    GROUP BY c.city, c.customer_name
),
numbered AS (
    SELECT city, customer_name, spent,
           ROW_NUMBER() OVER (PARTITION BY city ORDER BY spent DESC) AS row_num
    FROM by_member
)
SELECT city, customer_name, spent
FROM numbered
WHERE row_num = 1
ORDER BY spent DESC;

-- P7  Expect: 7 rows (Mumbai 2025-12 51789.00; Bangalore 2025-10 47829.00;
--             Chennai 2026-11 43938.00; Delhi 2025-11 40700.00; Hyderabad 2026-08
--             28898.00; Pune 2026-10 28516.00; Kolkata 2026-07 21204.00)
WITH store_month AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    GROUP BY store_id, sale_month
),
ranked AS (
    SELECT store_id, sale_month, revenue,
           RANK() OVER (PARTITION BY store_id ORDER BY revenue DESC) AS rnk
    FROM store_month
)
SELECT s.city, TO_CHAR(r.sale_month, 'YYYY-MM') AS second_best_month, r.revenue
FROM ranked r
JOIN stores s ON s.store_id = r.store_id
WHERE r.rnk = 2
ORDER BY r.revenue DESC;

-- P8  Expect: 8 rows (Mumbai 12 12 519957.00; Chennai 12 12 370527.00; Bangalore 12 12
--             358928.00; Delhi 12 12 269674.00; Hyderabad 12 12 215058.00;
--             Kolkata 12 12 187167.00; Kochi 12 0 0; Pune 12 0 0)
WITH months AS (
    SELECT DISTINCT sale_month
    FROM sales
    WHERE sale_month < '2026-01-01'
),
store_month AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE sale_month < '2026-01-01'
    GROUP BY store_id, sale_month
)
SELECT s.city,
       COUNT(*)                     AS months,
       COUNT(sm.revenue)            AS months_with_sales,
       COALESCE(SUM(sm.revenue), 0) AS total
FROM stores s
CROSS JOIN months m
LEFT JOIN store_month sm ON sm.store_id = s.store_id AND sm.sale_month = m.sale_month
GROUP BY s.city
ORDER BY total DESC;

-- P9  Expect: 9 rows (2026-03 8000.00 7124.00 89.1; 2026-04 10000.00 11083.00 110.8;
--             2026-05 12000.00 5224.00 43.5; ... 2026-11 30000.00 31922.00 106.4)
WITH actual AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    GROUP BY store_id, sale_month
)
SELECT TO_CHAR(t.target_month, 'YYYY-MM') AS month,
       t.target_revenue,
       COALESCE(a.revenue, 0) AS actual,
       ROUND(100.0 * COALESCE(a.revenue, 0) / t.target_revenue, 1) AS pct_of_target
FROM store_targets t
LEFT JOIN actual a ON a.store_id = t.store_id AND a.sale_month = t.target_month
WHERE t.store_id = 7
ORDER BY t.target_month;

-- P10 Expect: 2 rows (Delhi 31000.00 41543.00; Pune 25000.00 28516.00)
WITH actual AS (
    SELECT store_id, sale_month, SUM(line_value) AS revenue
    FROM sales
    GROUP BY store_id, sale_month
)
SELECT s.city, t.target_revenue, a.revenue AS actual
FROM store_targets t
JOIN stores s ON s.store_id = t.store_id
JOIN actual a ON a.store_id = t.store_id AND a.sale_month = t.target_month
WHERE t.target_month = '2026-10-01'
  AND a.revenue >= t.target_revenue
ORDER BY a.revenue DESC;

-- P11 Expect: 9 rows (2026-03 7124.00 7124.00; 2026-04 11083.00 18207.00; ...
--             2026-11 31922.00 147761.00)
WITH monthly AS (
    SELECT sale_month, SUM(line_value) AS revenue
    FROM sales
    WHERE store_id = 7
    GROUP BY sale_month
)
SELECT TO_CHAR(sale_month, 'YYYY-MM') AS month, revenue,
       SUM(revenue) OVER (ORDER BY sale_month) AS running_total
FROM monthly
ORDER BY sale_month;

-- P12 ROW_NUMBER: Toor Dal 3, Cola 4, Wheat Atta 5 (every row its own number; the tie
--     is broken by whatever comes second in the ORDER BY, here product_id).
--     RANK: 3, 3, 5 (tied rows share the number; the next number is skipped).
--     DENSE_RANK: 3, 3, 4 (tied rows share; nothing skipped).
--     For a "top 5" list use ROW_NUMBER <= 5: it gives exactly five rows every time.
--     RANK <= 5 can give six rows when there is a tie on fifth place, and DENSE_RANK
--     <= 5 can give even more. RANK is the honest choice when the question is "who
--     came third?" and two products really did.

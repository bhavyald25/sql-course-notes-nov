-- =====================================================================
--  SQL CLASS 14  |  Every query from the class, in order, with explanations
--  RetailMart project, part 1 of 3: meeting a new dataset (schema
--  walkthrough), the business KPIs and how each one is defined and
--  computed, and turning management's questions into SQL (problem
--  statements). 15-question practice set at the end.
-- =====================================================================
--  HOW TO USE THIS FILE
--  1. Run setup/class14_setup.sql first. It builds the six RetailMart
--     tables (and keeps everything from earlier classes).
--  2. Open this file in the Query Tool (folder icon -> Open File).
--  3. Highlight ONE statement and press F5.
--  4. Compare your result with the "Expect" line written above it.
--
--  Every statement today is a SELECT: nothing changes the data, nothing
--  fails on purpose, and the practice set needs no setup re-run. The
--  numbers are the same on every computer because the data is built by
--  a formula, not at random.
--
--  TRY IT YOURSELF  = write it before looking at the answer below it.
--  EXTRA CHALLENGE  = optional, a little harder.
--  [null]           = how pgAdmin shows an empty box.
-- =====================================================================


-- =====================================================================
--  PART 0  |  Check that the setup worked
-- =====================================================================

-- 0.1  Six tables, six counts.
--      Expect: 1 row (8, 6, 30, 400, 2900, 6239)
SELECT (SELECT COUNT(*) FROM stores)      AS stores,
       (SELECT COUNT(*) FROM categories)  AS categories,
       (SELECT COUNT(*) FROM products)    AS products,
       (SELECT COUNT(*) FROM customers)   AS customers,
       (SELECT COUNT(*) FROM orders)      AS orders,
       (SELECT COUNT(*) FROM order_items) AS order_items;

-- 0.2  Twenty-three months of sales, January 2025 to November 2026.
--      Expect: 1 row (2025-01-01, 2026-11-30, 23)
SELECT MIN(order_date) AS first_order,
       MAX(order_date) AS last_order,
       COUNT(DISTINCT DATE_TRUNC('month', order_date)) AS months
FROM orders;


-- =====================================================================
--  PART W  |  Schema walkthrough: meeting the RetailMart data
--  RetailMart is a chain of shops. Six tables hold its sales:
--
--      stores ----< orders >---- customers
--                     |
--                     ^
--                order_items >---- products >---- categories
--
--  Read "----<" as one-to-many: one store has many orders; one order
--  has many order_items; one product appears on many order_items; one
--  category has many products; one customer (loyalty member) has many
--  orders. The arrow points at the side that holds the primary key.
--  For every table we ask the same questions: what is one row? how
--  many rows? which columns, which key, which links? what values do
--  the columns take? and does the data keep its own rules?
-- =====================================================================

-- W1  stores: one row per shop. Eight shops; Pune opened in March 2026;
--     Kochi has no opening date yet, so opened_on is [null].
--     Expect: 8 rows (CHN01 Chennai ... KOC01 Kochi with opened_on [null])
SELECT * FROM stores ORDER BY store_id;

-- W2  categories: one row per product category, grouped into two departments.
--     Expect: 6 rows (Grocery, Beverages = Food; the other four = Non-food)
SELECT * FROM categories ORDER BY category_id;

-- W3  products: one row per product, with what RetailMart pays (unit_cost) and the
--     shelf price today (list_price). The join brings the category name in; the
--     arithmetic column shows the margin on one unit. One product is no longer sold
--     (is_active = f).
--     Expect: 30 rows (Basmati Rice ... Woollen Scarf with is_active f)
SELECT p.product_id, p.sku, p.product_name, c.category_name,
       p.unit_cost, p.list_price, p.list_price - p.unit_cost AS margin_per_unit, p.is_active
FROM products p
JOIN categories c ON c.category_id = p.category_id
ORDER BY p.product_id;
--     How many products per category, and the price range of each.
--     Expect: 6 rows (Electronics 6, Grocery 6, Clothing 5, Home & Kitchen 5,
--             Beverages 4, Personal Care 4)
SELECT c.category_name, COUNT(*) AS products,
       MIN(p.list_price) AS cheapest, MAX(p.list_price) AS dearest
FROM products p
JOIN categories c ON c.category_id = p.category_id
GROUP BY c.category_name
ORDER BY products DESC, c.category_name;

-- W4  customers: one row per loyalty-card member, with the day the card was issued.
--     Expect: 10 rows (Aarav Mehta ... Divya Menon)
SELECT * FROM customers ORDER BY customer_id LIMIT 10;
--     Where the members live. Two cities have members but no shop (yet).
--     Expect: 10 rows (Mumbai 80, Chennai 72, ... Coimbatore 8, Jaipur 8)
SELECT city, COUNT(*) AS members
FROM customers
GROUP BY city
ORDER BY members DESC, city;
--     Cards were issued from January 2023 to last week; 90 of them this year.
--     Expect: 1 row (2023-01-02, 2026-11-23, 90)
SELECT MIN(joined_on) AS first_card, MAX(joined_on) AS latest_card,
       COUNT(*) FILTER (WHERE joined_on >= '2026-01-01') AS joined_in_2026
FROM customers;

-- W5  orders: one row per till receipt. The header of the receipt: when, which shop,
--     which member (empty = a walk-in shopper with no card), what happened to it,
--     how it was paid.
--     Expect: 10 rows (1001 on 2025-01-01 ... 1010; several customer_id [null])
SELECT * FROM orders ORDER BY order_id LIMIT 10;
--     The three things that can happen to an order.
--     Expect: 3 rows (Completed 2538, Cancelled 226, Returned 136)
SELECT status, COUNT(*) AS orders
FROM orders
GROUP BY status
ORDER BY orders DESC;
--     The three ways to pay.
--     Expect: 3 rows (UPI 1303, Card 869, Cash 728)
SELECT payment_method, COUNT(*) AS orders
FROM orders
GROUP BY payment_method
ORDER BY orders DESC;
--     COUNT(*) counts rows; COUNT(customer_id) counts rows where the box is filled;
--     COUNT(DISTINCT customer_id) counts different members. Three different numbers
--     from one column.
--     Expect: 1 row (2900, 1567, 1333, 327)
SELECT COUNT(*) AS all_orders,
       COUNT(customer_id) AS member_orders,
       COUNT(*) - COUNT(customer_id) AS walk_in_orders,
       COUNT(DISTINCT customer_id) AS different_members
FROM orders;

-- W6  order_items: one row per line on a receipt. The key is the PAIR
--     (order_id, line_no), as in class 9. quantity and unit_price are what the till
--     printed that day.
--     Expect: 10 rows (order 1001 has 2 lines, 1002 has 4, 1003 has 2 ...)
SELECT * FROM order_items ORDER BY order_id, line_no LIMIT 10;
--     Expect: 1 row (1, 4, 1.96, 20.00, 3999.00)
SELECT MIN(quantity) AS min_qty, MAX(quantity) AS max_qty,
       ROUND(AVG(quantity), 2) AS avg_qty,
       MIN(unit_price) AS cheapest_line, MAX(unit_price) AS dearest_line
FROM order_items;
--     Why does a line carry its own unit_price when products has list_price? Because
--     prices change. Sunflower Oil was 185 through 2025 and is 199 now; the receipts
--     from 2025 must keep saying 185.
--     Expect: 2 rows (185.00 on 156 lines, 2025-01-01 to 2025-12-30;
--             199.00 on 166 lines, 2026-01-04 to 2026-11-29)
SELECT oi.unit_price, COUNT(*) AS lines,
       MIN(o.order_date) AS first_day, MAX(o.order_date) AS last_day
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE oi.product_id = 3
GROUP BY oi.unit_price
ORDER BY oi.unit_price;
--     Expect: 1 row (Sunflower Oil 1 L, 199.00)
SELECT product_name, list_price FROM products WHERE product_id = 3;

-- W7  One receipt in full: the join path stores -> orders -> order_items -> products,
--     plus the member. First attempt, with an ordinary JOIN to customers.
--     Expect: 0 rows
SELECT o.order_id, o.order_date, s.city, c.customer_name, o.status,
       oi.line_no, p.product_name, oi.quantity, oi.unit_price,
       oi.quantity * oi.unit_price AS line_total
FROM orders o
JOIN stores s ON s.store_id = o.store_id
JOIN customers c ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.order_id = 1001
ORDER BY oi.line_no;
--     Receipt 1001 is a walk-in: customer_id is empty, so the inner join to customers
--     threw the whole receipt away. LEFT JOIN keeps it, with an empty name.
--     Expect: 2 rows (Sunflower Oil 1 L 3 x 185.00 = 555.00; Filter Coffee 1 x 210.00;
--             customer_name [null] on both)
SELECT o.order_id, o.order_date, s.city, c.customer_name, o.status,
       oi.line_no, p.product_name, oi.quantity, oi.unit_price,
       oi.quantity * oi.unit_price AS line_total
FROM orders o
JOIN stores s ON s.store_id = o.store_id
LEFT JOIN customers c ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.order_id = 1001
ORDER BY oi.line_no;
--     A member's receipt: Aarav Mehta in Bangalore, three lines, 3969.00 in total.
--     Expect: 3 rows (Women's Kurti 2 x 899.00; Face Wash 1 x 175.00;
--             Basmati Rice 4 x 499.00)
SELECT o.order_id, o.order_date, s.city, c.customer_name, o.status,
       oi.line_no, p.product_name, oi.quantity, oi.unit_price,
       oi.quantity * oi.unit_price AS line_total
FROM orders o
JOIN stores s ON s.store_id = o.store_id
LEFT JOIN customers c ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.order_id = 1048
ORDER BY oi.line_no;

-- W8  The links, as the database itself records them: every FOREIGN KEY on the three
--     tables that have one. (pgAdmin draws the same picture: right-click sql_class ->
--     ERD For Database.)
--     Expect: 5 rows (order_items -> orders, order_items -> products,
--             orders -> customers, orders -> stores, products -> categories)
SELECT conrelid::regclass  AS child_table,
       confrelid::regclass AS parent_table,
       conname             AS constraint_name
FROM pg_constraint
WHERE contype = 'f'
  AND conrelid::regclass::text IN ('orders', 'order_items', 'products')
ORDER BY conrelid::regclass::text, confrelid::regclass::text;

-- W9  Does the data keep its own rules? Six checks a new analyst runs before trusting
--     a dataset. Each is a LEFT JOIN with IS NULL (class 2) or a comparison of two
--     dates. Run them one at a time.
--     Every receipt has at least one line.
--     Expect: 1 row (0)
SELECT COUNT(*) AS orders_without_lines
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.order_id
WHERE oi.order_id IS NULL;
--     One product has never been sold.
--     Expect: 1 row (25, Smart Watch Lite)
SELECT p.product_id, p.product_name
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.product_id
WHERE oi.order_id IS NULL;
--     One shop has no orders: the one that is not open.
--     Expect: 1 row (KOC01, Kochi, [null])
SELECT s.store_code, s.city, s.opened_on
FROM stores s
LEFT JOIN orders o ON o.store_id = s.store_id
WHERE o.order_id IS NULL;
--     Members who hold a card and have never bought anything.
--     Expect: 1 row (73)
SELECT COUNT(*) AS members_who_never_bought
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;
--     No shop sold anything before it opened.
--     Expect: 1 row (0)
SELECT COUNT(*) AS orders_before_store_opened
FROM orders o
JOIN stores s ON s.store_id = o.store_id
WHERE o.order_date < s.opened_on;
--     No member used a card before it was issued.
--     Expect: 1 row (0)
SELECT COUNT(*) AS orders_before_card_issued
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_date < c.joined_on;

-- W10 The data dictionary, straight from the database: column names, types, and
--     whether a column may be empty. Only customer_id may.
--     Expect: 6 rows (order_id integer NO ... customer_id integer YES ...)
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'orders'
ORDER BY ordinal_position;
--     Expect: 6 rows (categories 3, customers 4, order_items 5, orders 6,
--             products 7, stores 6)
SELECT table_name, COUNT(*) AS columns
FROM information_schema.columns
WHERE table_name IN ('stores', 'categories', 'products', 'customers', 'orders', 'order_items')
GROUP BY table_name
ORDER BY table_name;


-- =====================================================================
--  PART K  |  Business KPIs: one number, one definition, one query
--  A KPI (key performance indicator) is a number the business watches.
--  It is only useful if everyone computes it the same way, so each one
--  gets a written definition BEFORE a query. RetailMart's sheet:
--
--    Revenue           SUM(quantity * unit_price) over the lines of
--                      orders whose status is 'Completed'
--    Orders            COUNT(DISTINCT order_id) of Completed orders
--    Average order     Revenue / Orders
--      value (AOV)
--    Units sold        SUM(quantity), Completed orders
--    Gross margin      SUM(quantity * (unit_price - unit_cost)), Completed;
--                      margin % = gross margin / revenue
--    Cancellation rate Cancelled orders / all orders
--    Return rate       Returned / (Completed + Returned)
--    Repeat rate       members with 2+ Completed orders / members with 1+
--    Basket            lines per order and units per order
--    Revenue per sq ft Revenue / floor_area_sqft of the shop
--    Like-for-like     when comparing years, compare Jan-Nov with Jan-Nov
--
--  Cancelled and Returned orders are never revenue. Walk-in orders ARE
--  revenue (no card does not mean no sale).
-- =====================================================================

-- K1  Start simple: the value of every line in the table.
--     Expect: 1 row (4492913.00)
SELECT SUM(quantity * unit_price) AS value_of_all_lines
FROM order_items;

-- K2  Upgrade: that figure counts cancelled and returned receipts. Revenue, by the
--     sheet, is Completed only, so the status has to come from orders: a join.
--     Expect: 1 row (3913418.00)
SELECT SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed';
--     Where the other 579,495 went.
--     Expect: 3 rows (Completed 2538 orders 3913418.00; Cancelled 226 372686.00;
--             Returned 136 206809.00)
SELECT o.status, COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity * oi.unit_price) AS value
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
GROUP BY o.status
ORDER BY value DESC;

-- K3  Orders and average order value. A trap first: COUNT(*) here counts LINES, not
--     orders, because the join has one row per line.
--     Expect: 1 row (5445, 3913418.00)
SELECT COUNT(*) AS counted_rows,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed';
--     COUNT(DISTINCT o.order_id) counts receipts. AOV = revenue / receipts.
--     Expect: 1 row (2538, 3913418.00, 1541.93)
SELECT COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity * oi.unit_price) AS revenue,
       ROUND(SUM(oi.quantity * oi.unit_price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed';

-- K4  Units and basket size. ::numeric stops the division from being whole-number
--     division (5445 / 2538 would give 2).
--     Expect: 1 row (10691, 2.15, 4.21)
SELECT SUM(oi.quantity) AS units_sold,
       ROUND(COUNT(*)::numeric / COUNT(DISTINCT o.order_id), 2) AS lines_per_order,
       ROUND(SUM(oi.quantity)::numeric / COUNT(DISTINCT o.order_id), 2) AS units_per_order
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed';

-- K5  Gross margin needs the cost, which lives in products: a third table in the join.
--     Expect: 1 row (3913418.00, 2443607.00, 1469811.00, 37.6)
SELECT SUM(oi.quantity * oi.unit_price) AS revenue,
       SUM(oi.quantity * p.unit_cost) AS cost_of_goods,
       SUM(oi.quantity * (oi.unit_price - p.unit_cost)) AS gross_margin,
       ROUND(100.0 * SUM(oi.quantity * (oi.unit_price - p.unit_cost))
                   / SUM(oi.quantity * oi.unit_price), 1) AS margin_pct
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.status = 'Completed';

-- K6  Revenue by store. Basic version: join stores, GROUP BY city.
--     Expect: 7 rows (Mumbai 967534.00, Bangalore 751718.00, Chennai 721806.00,
--             Delhi 555358.00, Hyderabad 467613.00, Kolkata 301628.00, Pune 147761.00)
SELECT s.city, SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN stores s ON s.store_id = o.store_id
WHERE o.status = 'Completed'
GROUP BY s.city
ORDER BY revenue DESC;
--     Kochi is missing: a report for management must list every shop. Start from
--     stores with LEFT JOINs. But the WHERE on status removes Kochi again: its only
--     row has status [null], and [null] = 'Completed' is not true.
--     Expect: 7 rows (the same seven; still no Kochi)
SELECT s.city, SUM(oi.quantity * oi.unit_price) AS revenue
FROM stores s
LEFT JOIN orders o ON o.store_id = s.store_id
LEFT JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed'
GROUP BY s.city
ORDER BY revenue DESC;
--     The fix from class 3: put the condition in the ON clause of the LEFT JOIN, so it
--     filters the orders without removing the store. COALESCE turns Kochi's empty
--     total into 0, and dividing by floor area gives revenue per square foot.
--     Expect: 8 rows (Mumbai 967534.00 and 118 ... Pune 147761.00 and 31;
--             Kochi 0 and 0 last)
SELECT s.city,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS revenue,
       ROUND(COALESCE(SUM(oi.quantity * oi.unit_price), 0) / s.floor_area_sqft) AS revenue_per_sqft
FROM stores s
LEFT JOIN orders o ON o.store_id = s.store_id AND o.status = 'Completed'
LEFT JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY s.city, s.floor_area_sqft
ORDER BY revenue DESC;

-- K7  Revenue by category, with each category's share of the total. The total comes
--     from a subquery in the SELECT list (class 4); it is the same number on every row.
--     Expect: 6 rows (Grocery 1093859.00 28.0, Home & Kitchen 933511.00 23.9,
--             Electronics 825271.00 21.1, Clothing 546899.00 14.0,
--             Beverages 306475.00 7.8, Personal Care 207403.00 5.3)
SELECT c.category_name,
       SUM(oi.quantity * oi.unit_price) AS revenue,
       ROUND(100.0 * SUM(oi.quantity * oi.unit_price)
             / (SELECT SUM(oi2.quantity * oi2.unit_price)
                FROM order_items oi2
                JOIN orders o2 ON o2.order_id = oi2.order_id
                WHERE o2.status = 'Completed'), 1) AS share_pct
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
WHERE o.status = 'Completed'
GROUP BY c.category_name
ORDER BY revenue DESC;
--     By department: Food sells more units, Non-food brings more money.
--     Expect: 2 rows (Non-food 3839 units 2513084.00; Food 6852 units 1400334.00)
SELECT c.department, SUM(oi.quantity) AS units,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
WHERE o.status = 'Completed'
GROUP BY c.department
ORDER BY revenue DESC;

-- K8  Revenue by month: the trend. TO_CHAR turns a date into a 'YYYY-MM' label that
--     sorts correctly. Look for October-November each year (festival season) and the
--     January-February dip.
--     Expect: 23 rows (2025-01 81 orders 123599.00 ... 2025-10 154 234984.00 ...
--             2026-11 186 274934.00)
SELECT TO_CHAR(o.order_date, 'YYYY-MM') AS month,
       COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed'
GROUP BY TO_CHAR(o.order_date, 'YYYY-MM')
ORDER BY month;
--     This year against last year, like-for-like (January to November both times),
--     with FILTER from class 13. Up 14.3%.
--     Expect: 1 row (1743611.00, 1992107.00)
SELECT SUM(oi.quantity * oi.unit_price)
           FILTER (WHERE o.order_date BETWEEN '2025-01-01' AND '2025-11-30') AS jan_nov_2025,
       SUM(oi.quantity * oi.unit_price)
           FILTER (WHERE o.order_date BETWEEN '2026-01-01' AND '2026-11-30') AS jan_nov_2026
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed';

-- K9  Top 10 products by revenue ...
--     Expect: 10 rows (Pressure Cooker 5 L 156 units 343044.00 first;
--             Smart Watch 48 units 191952.00 tenth)
SELECT p.product_name, SUM(oi.quantity) AS units,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.status = 'Completed'
GROUP BY p.product_name
ORDER BY revenue DESC
LIMIT 10;
--     ... and by units: a different list. One ranking says what makes money, the other
--     what must never run out of stock.
--     Expect: 10 rows (Wheat Atta 10 kg 719 units first ... Basmati Rice 5 kg 638 tenth)
SELECT p.product_name, SUM(oi.quantity) AS units,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.status = 'Completed'
GROUP BY p.product_name
ORDER BY units DESC
LIMIT 10;

-- K10 Members. Top 10 by revenue (an inner join to customers is right here: walk-ins
--     have no name to rank).
--     Expect: 10 rows (Aarav Mehta Chennai 40 orders 77851.00 first ...
--             Vikram Singh Delhi 29 orders 45750.00 tenth)
SELECT c.customer_name, c.city, COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.status = 'Completed'
GROUP BY c.customer_name, c.city
ORDER BY revenue DESC
LIMIT 10;
--     Repeat rate: of the members who bought at least once, how many came back? A CTE
--     (class 5) counts each member's completed orders first.
--     Expect: 1 row (319, 229, 71.8)
WITH per_member AS (
    SELECT customer_id, COUNT(*) AS completed_orders
    FROM orders
    WHERE status = 'Completed' AND customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT COUNT(*) AS members_who_bought,
       COUNT(*) FILTER (WHERE completed_orders >= 2) AS came_back,
       ROUND(100.0 * COUNT(*) FILTER (WHERE completed_orders >= 2) / COUNT(*), 1) AS repeat_rate_pct
FROM per_member;

-- K11 Cancellation rate by store. This one needs ALL orders, so no status filter in the
--     WHERE; the filter sits inside the COUNT. Delhi stands out.
--     Expect: 7 rows (Delhi 439 orders 62 cancelled 14.1 first ... Mumbai 4.1 last)
SELECT s.city, COUNT(*) AS orders,
       COUNT(*) FILTER (WHERE o.status = 'Cancelled') AS cancelled,
       ROUND(100.0 * COUNT(*) FILTER (WHERE o.status = 'Cancelled') / COUNT(*), 1) AS cancel_pct
FROM orders o
JOIN stores s ON s.store_id = o.store_id
GROUP BY s.city
ORDER BY cancel_pct DESC;

-- K12 Payment mix.
--     Expect: 3 rows (UPI 1303 44.9, Card 869 30.0, Cash 728 25.1)
SELECT payment_method, COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM orders), 1) AS share_pct
FROM orders
GROUP BY payment_method
ORDER BY orders DESC;

-- K13 The new shop: Pune, month by month since it opened. A ramp, not a jump.
--     Expect: 9 rows (2026-03 6 orders 7124.00 ... 2026-11 21 orders 31922.00)
SELECT TO_CHAR(o.order_date, 'YYYY-MM') AS month,
       COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.store_id = 7 AND o.status = 'Completed'
GROUP BY TO_CHAR(o.order_date, 'YYYY-MM')
ORDER BY month;

-- K14 TRY IT YOURSELF: average order value by store, highest first (K3's AOV, K6's
--     join and GROUP BY).
--     Expect: 7 rows (Hyderabad 288 orders 1623.66 first ... Chennai 497 orders
--             1452.33 last)
SELECT s.city, COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(oi.quantity * oi.unit_price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN stores s ON s.store_id = o.store_id
WHERE o.status = 'Completed'
GROUP BY s.city
ORDER BY avg_order_value DESC;


-- =====================================================================
--  PART B  |  Problem statements: from a manager's question to a query
--  Management's ten questions for the project. Each becomes SQL by
--  filling in one sentence:
--      For each [grain], show [measure], counting only [filter],
--      for [period], ordered by [what], top [how many].
--  The day each is answered: today, tomorrow (the rest of the
--  questions and window functions), or Thursday (dashboard).
--
--   1  Which shops grew this year and which shrank?          tomorrow
--   2  Which five products must each shop never run out of?  tomorrow (top N per shop)
--   3  Is the new Pune shop on track?                        today (K13)
--   4  Which products have not sold since June? Delist them?  today (B2)
--   5  Who are our top members, and how often do they buy?   today (K10), tomorrow
--   6  What share of members come back?                      today (K10)
--   7  Why are more orders cancelled in Delhi?               today (K11), tomorrow
--   8  What is the monthly trend, and the festival effect?   today (K8)
--   9  Month-on-month growth and the running total for 2026  tomorrow (LAG, SUM OVER)
--  10  A live page for the owner: today, this month, this    Thursday (views, dashboard)
--      year, per shop
-- =====================================================================

-- B2  Question 4 in the sentence: for each PRODUCT, show whether it has any COMPLETED
--     line since 2026-06-01; keep the products with none. The conditions on the orders
--     go in the ON clause (K6's lesson), and HAVING keeps the products whose count of
--     matching orders is zero. Two products: the discontinued scarf, and the Smart
--     Watch Lite that has never sold.
--     Expect: 2 rows (25 Smart Watch Lite t; 30 Woollen Scarf f)
SELECT p.product_id, p.product_name, p.is_active
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.product_id
LEFT JOIN orders o ON o.order_id = oi.order_id
                  AND o.status = 'Completed'
                  AND o.order_date >= '2026-06-01'
GROUP BY p.product_id, p.product_name, p.is_active
HAVING COUNT(o.order_id) = 0
ORDER BY p.product_id;
--     The same question with NOT EXISTS (class 5): often easier to read, same answer.
--     Expect: 2 rows (the same two)
SELECT p.product_id, p.product_name, p.is_active
FROM products p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    WHERE oi.product_id = p.product_id
      AND o.status = 'Completed'
      AND o.order_date >= '2026-06-01'
)
ORDER BY p.product_id;



-- =====================================================================
--  PRACTICE SET  |  15 questions with answers
--  No setup re-run needed: nothing in class changed the data. Cover the
--  answer, write your own, then compare. Completed orders only, unless
--  the question says otherwise.
--
--  Level 1 - walking through the data
--    P1  How many products are there in each department?                  (2 rows)
--    P2  Which products are no longer active?                             (1 row)
--    P3  How many orders were placed in each year?                        (2 rows)
--    P4  The five most recent orders of the Pune shop, with the member's
--        name where there is one, and the status.                         (5 rows)
--  Level 2 - KPIs
--    P5  Completed orders and revenue for 2026 only.                       (1 row)
--    P6  Average order value by payment method, highest first.            (3 rows)
--    P7  Units sold per category, most first.                             (6 rows)
--    P8  Gross margin percentage per category, highest first.             (6 rows)
--    P9  Revenue per month for 2026.                                     (11 rows)
--  Level 3 - joins and questions
--    P10 The five members with the most completed orders.                 (5 rows)
--    P11 Return rate per shop: Returned / (Completed + Returned), as a
--        percentage, highest first.                                       (7 rows)
--    P12 Products that have never been sold in the Delhi shop (any status). (1 row)
--  Level 4 - definitions and design (no query needed)
--    P13 order_items has unit_price and products has list_price. Why both? What
--        would go wrong if revenue were computed with list_price?
--    P14 On the orders table, COUNT(*), COUNT(customer_id) and
--        COUNT(DISTINCT customer_id) give 2900, 1567 and 327. Say in words what
--        each one counts.
--    P15 The finance team asks for the definitions of revenue, average order
--        value, cancellation rate and repeat rate, precise enough that two
--        people would get the same number. Write them.
-- =====================================================================

-- P1  Expect: 2 rows (Food 10, Non-food 20)
SELECT c.department, COUNT(*) AS products
FROM products p
JOIN categories c ON c.category_id = p.category_id
GROUP BY c.department
ORDER BY c.department;

-- P2  Expect: 1 row (30, Woollen Scarf)
SELECT product_id, product_name
FROM products
WHERE is_active = FALSE;

-- P3  Expect: 2 rows (2025 1410, 2026 1490)
SELECT EXTRACT(YEAR FROM order_date) AS year, COUNT(*) AS orders
FROM orders
GROUP BY EXTRACT(YEAR FROM order_date)
ORDER BY year;

-- P4  LEFT JOIN, or the walk-in receipts disappear.
--     Expect: 5 rows (3899 on 2026-11-30 Divya Menon Cancelled ... 3867 on 2026-11-25)
SELECT o.order_id, o.order_date, c.customer_name, o.status
FROM orders o
LEFT JOIN customers c ON c.customer_id = o.customer_id
WHERE o.store_id = 7
ORDER BY o.order_date DESC, o.order_id DESC
LIMIT 5;

-- P5  Expect: 1 row (1303, 1992107.00)
SELECT COUNT(DISTINCT o.order_id) AS orders,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed' AND o.order_date >= '2026-01-01';

-- P6  Expect: 3 rows (UPI 1151 orders 1565.66, Cash 621 1546.13, Card 766 1502.87)
SELECT o.payment_method, COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(oi.quantity * oi.unit_price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed'
GROUP BY o.payment_method
ORDER BY avg_order_value DESC;

-- P7  Expect: 6 rows (Grocery 4093, Beverages 2759, Personal Care 1270,
--             Home & Kitchen 1139, Clothing 1001, Electronics 429)
SELECT c.category_name, SUM(oi.quantity) AS units
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
WHERE o.status = 'Completed'
GROUP BY c.category_name
ORDER BY units DESC;

-- P8  Expect: 6 rows (Clothing 56.4, Electronics 42.4, Home & Kitchen 38.9,
--             Personal Care 35.7, Beverages 33.1, Grocery 25.0)
SELECT c.category_name,
       ROUND(100.0 * SUM(oi.quantity * (oi.unit_price - p.unit_cost))
                   / SUM(oi.quantity * oi.unit_price), 1) AS margin_pct
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
WHERE o.status = 'Completed'
GROUP BY c.category_name
ORDER BY margin_pct DESC;

-- P9  Expect: 11 rows (2026-01 139263.00 ... 2026-11 274934.00)
SELECT TO_CHAR(o.order_date, 'YYYY-MM') AS month,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.status = 'Completed' AND o.order_date >= '2026-01-01'
GROUP BY TO_CHAR(o.order_date, 'YYYY-MM')
ORDER BY month;

-- P10 Expect: 5 rows (Aarav Mehta 40, Priya Nair 36, Ananya Reddy 35,
--             Sneha Kulkarni 35, Arjun Desai 34)
SELECT c.customer_name, COUNT(*) AS completed_orders
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.status = 'Completed'
GROUP BY c.customer_name
ORDER BY completed_orders DESC, c.customer_name
LIMIT 5;

-- P11 Expect: 7 rows (Hyderabad 21 returned of 309 = 6.8 first ... Bangalore 4.6 last)
SELECT s.city,
       COUNT(*) FILTER (WHERE o.status = 'Returned') AS returned,
       COUNT(*) FILTER (WHERE o.status IN ('Completed', 'Returned')) AS delivered,
       ROUND(100.0 * COUNT(*) FILTER (WHERE o.status = 'Returned')
                   / COUNT(*) FILTER (WHERE o.status IN ('Completed', 'Returned')), 1) AS return_pct
FROM orders o
JOIN stores s ON s.store_id = o.store_id
GROUP BY s.city
ORDER BY return_pct DESC;

-- P12 Expect: 1 row (25, Smart Watch Lite)
SELECT p.product_id, p.product_name
FROM products p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    WHERE oi.product_id = p.product_id
      AND o.store_id = 4
)
ORDER BY p.product_id;

-- P13 list_price is the price TODAY; unit_price is the price the customer actually
--     paid on the day of the receipt. Prices change (Sunflower Oil: 185 in 2025, 199
--     now), so revenue must use unit_price. With list_price, every 2025 oil sale would
--     be counted at 199: the oil's revenue would read 159598 instead of the 154222
--     actually taken, money that never came in.
--     Expect: 1 row (154222.00, 159598.00)
SELECT SUM(oi.quantity * oi.unit_price) AS charged,
       SUM(oi.quantity * p.list_price)  AS at_todays_price
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
WHERE oi.product_id = 3;

-- P14 COUNT(*) = every receipt (2900). COUNT(customer_id) = receipts where a member's
--     card was used (1567); the 1333 walk-ins have an empty customer_id and are not
--     counted. COUNT(DISTINCT customer_id) = how many different members those 1567
--     receipts belong to (327).

-- P15 Revenue: the sum of quantity x unit_price over all order_items lines whose order
--     has status 'Completed'; Cancelled and Returned orders contribute nothing; walk-in
--     orders are included. Average order value: that revenue divided by the number of
--     distinct Completed orders (not by the number of lines). Cancellation rate: the
--     number of orders with status 'Cancelled' divided by the number of all orders,
--     whatever their status, as a percentage. Repeat rate: among members (customer_id
--     not empty) with at least one Completed order, the share with two or more
--     Completed orders. Each definition names the table, the status filter and the
--     thing being counted, so two people get the same number.

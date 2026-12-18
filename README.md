# SQL Course — Notes and Practice Files

PostgreSQL 17 · pgAdmin 4 · database name: `sql_class`

## Download everything

Click the green **Code** button at the top of this page → **Download ZIP**. Unzip it. You get three folders:

| Folder | What is in it |
|---|---|
| `notes/` | The class notes as PDF. Read these. |
| `setup/` | SQL files that build the practice tables. Run one before practising. |
| `snippets/` | Every query we ran in class, in order, with the expected result in a comment. |

## Notes

| File | Covers |
|---|---|
| `notes/SQL_NOTES_CLASSES_1_2.pdf` | SELECT, WHERE, ORDER BY, LIMIT, COUNT/SUM/AVG/MIN/MAX, GROUP BY, HAVING, CASE, NULL and COALESCE, text/number/date functions, data types, CREATE/ALTER/DROP, constraints. 10 practice questions with answers. |
| `notes/SQL_NOTES_JOINS_SET_OPERATIONS.pdf` | INNER, LEFT, RIGHT, FULL JOIN, LEFT JOIN + IS NULL, self join, designing tables for joins, CROSS JOIN, UNION, UNION ALL, INTERSECT, EXCEPT. 40 practice questions with answers. |
| `notes/SQL_NOTES_SUBQUERIES.pdf` | Subqueries: a query inside a query with =, >, <; IN and NOT IN (and the NULL trap); two ways to write "who has not". 20 practice questions with answers. |
| `notes/SQL_NOTES_EXISTS_CTES.pdf` | EXISTS and NOT EXISTS; a subquery as a table and as a column; CTEs (WITH): one CTE, a CTE used twice, several CTEs, CTE + join. 20 practice questions with answers. |
| `notes/SQL_NOTES_WINDOW_FUNCTIONS_1.pdf` | Window functions, part 1: what OVER ( ) does, ROW_NUMBER with a tie-breaker, RANK and DENSE_RANK on ties, using a rank with a CTE (top N, Nth highest). 20 practice questions with answers. |
| `notes/SQL_NOTES_WINDOW_FUNCTIONS_2.pdf` | Window functions, part 2: PARTITION BY (per-group totals, ranks, top one per group), running totals with ORDER BY inside OVER, LAG (previous row, change from the previous row, days between events). 18 practice questions with answers. |
| `notes/SQL_NOTES_TRANSACTIONS.pdf` | LEAD (next row, days until the next event), LAG inside a group, a monthly report; then transactions: BEGIN, COMMIT, ROLLBACK, autocommit, the "transaction is aborted" message, SAVEPOINT, ACID with a two-tab demonstration. 13 practice questions with answers. |
| `notes/SQL_NOTES_NORMALIZATION.pdf` | A recap of COMMIT, ROLLBACK and SAVEPOINT (when to use which); catching errors in a DO block (EXCEPTION, RAISE NOTICE, SQLERRM); then normalization: why one big sheet answers wrongly, first normal form and the update / insertion / deletion anomalies, second normal form (CREATE TABLE AS, composite keys), third normal form (an instructors table linked by id), checking nothing was lost with joins and EXCEPT. 15 practice questions with answers. |
| `notes/SQL_NOTES_VIEWS.pdf` | The ER diagram (boxes, lines, 1 and N, many-to-many through a middle table); views: CREATE VIEW, reading a view like a table, why it is always current, CREATE OR REPLACE (add columns only), DROP VIEW, hiding columns and rows, changing data through a one-table view, WITH CHECK OPTION, what a view depends on; materialized views: CREATE MATERIALIZED VIEW, why it does not follow the data, REFRESH, a monthly report. 15 practice questions with answers. |
| `notes/SQL_NOTES_FUNCTIONS.pdf` | Functions in PL/pgSQL: CREATE FUNCTION, calling a function inside a SELECT and on every row, parameters, DECLARE and SELECT INTO, IF / ELSIF / ELSE, return types (TEXT, NUMERIC, INT, BOOLEAN, DATE), RETURNS TABLE read with SELECT * FROM, DEFAULT values, CREATE OR REPLACE, DROP FUNCTION, a function that inserts and catches its own errors; three LeetCode problems (176, 177 Nth Highest Salary as a function, 1873, 1667) solved with the day's tools. 15 practice questions with answers, plus 5 LeetCode problems to submit. |
| `notes/SQL_NOTES_PROCEDURES.pdf` | Stored procedures (one-hour class): CREATE PROCEDURE and CALL, why SELECT refuses a procedure, IN parameters, the class-8 money transfer as one CALL, an UPDATE that silently matches no row, RAISE EXCEPTION for your own rules, IF NOT FOUND, OUT and INOUT parameters (and the NULL placeholder in the CALL), COMMIT inside a procedure and the two cases where it is refused. 12 practice questions with answers. |
| `notes/SQL_NOTES_INDEXES_SECURITY.pdf` | Query plans: EXPLAIN and EXPLAIN ANALYZE, reading cost / rows / actual time / Rows Removed by Filter, Seq Scan on a 100,000-row table; indexes: CREATE INDEX, Index Scan, Bitmap Heap Scan + Bitmap Index Scan, when the planner ignores an index (most rows wanted, a function around the column, a one-page table), an index removing a sort, what an index costs in space and on every INSERT, DROP INDEX, B-tree vs hash (GIN, GiST, BRIN by name); access control: CREATE ROLE, SET ROLE / RESET ROLE, GRANT, REVOKE, a LOGIN role made a member of a group, a view as a security tool, SECURITY DEFINER on a procedure. 15 practice questions with answers. |
| `notes/SQL_NOTES_RETAILMART_1.pdf` | The RetailMart project, part 1: meeting a dataset you did not build (what one row is, how the six tables link, what the columns contain, six data-quality checks, the data dictionary), the business KPIs with written definitions (revenue, orders, average order value, units, gross margin, cancellation and return rate, repeat rate, revenue per square foot), the same figures by shop, category and month, this year against last with FILTER, and turning the owner's questions into queries. 15 practice questions with answers. |
| `notes/SQL_NOTES_RETAILMART_2.pdf` | The RetailMart project, part 2: the report queries. A reusable `sales` view and a CTE to finish the growth-per-shop question; window functions on the real data (LAG for month-on-month, running totals, `SUM() OVER ()` for a share, ROW_NUMBER / RANK / PARTITION BY for the top 5 products in each shop and a monthly league table); and the joins a report needs (a CROSS JOIN "spine" so every shop-month shows with 0 where empty, actual against target with variance and % and a HAVING for months missed, member RFM segments with CASE, NTILE quartiles, products bought together with a self join). The 12-query `sql_mini_1` assignment with answers. |
| `notes/SQL_NOTES_DASHBOARD.pdf` | The RetailMart project, part 3: building the dashboard. One saved **view** per chart tile; the heavy per-shop-per-month figure kept as a **materialized view**; a **procedure** that refreshes it on a schedule; shaping data for a BI tool and extracting it as CSV or a chart in pgAdmin's Graph Visualiser; and a deployment workflow (a release-record table, a read-only `dashboard_reader` role that can read the tiles but not the raw data, a smoke test). 8 practice questions with answers. |

## Setting up the tables (do this once, and again whenever your tables break)

1. Open pgAdmin → **Servers → PostgreSQL 17** → enter the password you chose when you installed PostgreSQL.
2. If you do not have a database called `sql_class` yet: right-click **Databases → Create → Database**, name it `sql_class`, Save.
3. Click `sql_class` once so it is highlighted → menu **Tools → Query Tool**. The tab title must show `sql_class`.
4. Open `setup/class14_setup.sql` in Notepad, select all, copy, paste into the Query Tool.
5. Press **F5**. It takes a few seconds (it builds a table of 100,000 rows and the RetailMart project tables). The Messages tab may first say *WARNING: there is no transaction in progress* and a few *NOTICE: … does not exist, skipping* lines (all fine: the file first closes any open transaction and removes things that may not be there yet), then `ANALYZE` and *Query returned successfully*.
6. Right-click **Tables → Refresh**. You should see: students, courses, enrollments, payments, accounts, admissions_sheet, admissions_1nf, students_n, courses_n, enrollments_n, instructors_n, lc_employee, lc_employees, lc_users, receipts, shirts, trousers, morning_batch, evening_batch, and the six RetailMart tables: stores, categories, products, customers, orders, order_items.

`class14_setup.sql` builds the **current** state of all tables, removes every view and materialized view, removes **every function and procedure** you have written (so the names in the class files are free again), removes the roles made in class 13 (reception, ravi, auditor, finance) and the indexes added to receipts, builds the RetailMart project tables, and is safe to run as many times as you like. From class 14 on, the small class-3 tables `customers`, `orders` and `orders_bad` are replaced by the project's `customers` and `orders`; to replay class 3, use `class3_setup.sql`. The older files are kept only if you want to replay an earlier class exactly as it was:

| Setup file | Builds the tables as they were at |
|---|---|
| `setup/class2_setup.sql` | the start of class 2 (students, courses, enrollments only) |
| `setup/class3_setup.sql` | the start of class 3 (same as classes 4 to 7) |
| `setup/class4_setup.sql` | the start of class 4 |
| `setup/class5_setup.sql` | the start of class 5 |
| `setup/class6_setup.sql` | the start of class 6 |
| `setup/class7_setup.sql` | the start of class 7 |
| `setup/class8_setup.sql` | the start of class 8 (adds the accounts table) |
| `setup/class9_setup.sql` | the start of class 9 (adds admissions_sheet and admissions_1nf) |
| `setup/class10_setup.sql` | the start of class 10 (adds the four tables designed in class 9, ready-made; removes all views) |
| `setup/class11_setup.sql` | the start of class 11 (adds three small LeetCode tables, lc_employee, lc_employees, lc_users; also removes the functions written in class 11) |
| `setup/class12_setup.sql` | the start of class 12 (same tables; removes every function and procedure) |
| `setup/class13_setup.sql` | the start of class 13 (adds receipts, 100,000 rows made by a formula, identical on every computer; removes the class-13 roles and every function, procedure and view; ends with ANALYZE) |
| `setup/class14_setup.sql` | the start of class 14 (adds the six RetailMart tables: 8 stores, 6 categories, 30 products, 400 members, 2,900 orders and 6,239 order lines, all built by a formula so every computer has identical data; replaces the class-3 customers / orders / orders_bad tables) |
| `setup/class15_setup.sql` | the start of class 15 (same RetailMart tables, plus the `store_targets` table and the `sales` view that classes 15 and 16 build every report on) |
| `setup/class16_setup.sql` | the start of class 16 (the class-15 data, cleared of any dashboard objects so you build the views, materialized view, procedure and role from scratch) — **use this one** |

## Replaying a class with the snippets

1. Run the matching setup file first (table below).
2. Open the snippets file in the Query Tool (folder icon → Open File).
3. **Highlight one statement** with the mouse, from its first word to the semicolon, then press **F5**. A `WITH` query is one statement: highlight from `WITH` down to the final semicolon. A `DO` block is one statement: highlight from `DO` down to the final `$$;`.
4. Compare your result with the comment above the statement.

Do not run the whole file at once. Some statements are marked `FAILS ON PURPOSE`; the first error cancels everything else in the run.

From class 14 on, the files work on the **RetailMart** project tables (stores, categories, products, customers, orders, order_items). Every statement in class 14 is a SELECT: nothing changes the data, nothing fails on purpose, and the practice set needs no setup re-run. Because the data is built by a formula, your numbers match the comments exactly. From class 15 on there is also a **view** called `sales` (one row per line of a Completed receipt, with date, month, shop, member and line value ready) and a `store_targets` table; most class-15 queries begin `FROM sales`. A `WITH` query (a CTE) is one statement: highlight from `WITH` down to the final semicolon, or you get `syntax error at end of input`. In class 16 you build **views** and a **materialized view** that stay in the database and feed each other, so run the statements in order; the views use `CREATE OR REPLACE`, but the materialized view cannot be made twice, so re-run the setup to start clean. Two class-16 steps (CSV export, drawing a chart) are done by **clicking in pgAdmin**, not by running SQL.

In class 13, an `EXPLAIN` statement returns its **plan** in Data Output, one line per row, under a column called QUERY PLAN (widen the column). Compare the **shape** of your plan with the comment (Seq Scan, Index Scan, Bitmap Heap Scan, Limit); the cost numbers and milliseconds depend on your computer and will differ. `EXPLAIN ANALYZE` really runs the statement. Part S switches you into a less powerful role with `SET ROLE`; every such step ends with `RESET ROLE`. If something says *permission denied* when it should not, run `RESET ROLE;` and try again.

From class 12 on, some statements **create procedures**, run with `CALL`. A `CREATE PROCEDURE` is one statement from `CREATE` down to `$$ LANGUAGE plpgsql;`. A procedure's messages appear in the Messages tab; a procedure with an OUT parameter also shows one row in Data Output. Procedures appear in pgAdmin under **Procedures** (not Functions) after a right-click → Refresh.

From class 11 on, some statements **create functions**. A `CREATE FUNCTION` is one statement from `CREATE` down to the line `$$ LANGUAGE plpgsql;`: highlight all of it. Functions stay in the database; later statements call functions made by earlier ones, so run them in order. Re-running the setup removes them. New functions appear in pgAdmin's tree after you right-click **Functions → Refresh**.

From class 10 on, some statements **create views** that stay in the database, and a later statement often reads a view made by an earlier one: run them in the order written. Re-running the setup removes every view. New views appear in pgAdmin's tree only after you right-click **Views → Refresh**.

From class 8 on, some steps are **transactions**: `BEGIN;`, then one or more changes, then `COMMIT;` or `ROLLBACK;`. Run the statements of a step in the order written, one at a time, **in the same Query Tool tab**. If you see `current transaction is aborted, commands ignored until end of transaction block`, run `ROLLBACK;` and carry on.

| Class | Topics | Run this setup first | Then open | Notes |
|---|---|---|---|---|
| 2 | WHERE toolbox, data types, constraints, ALTER/DROP, NULL, COALESCE, joins, self join | `class2_setup.sql` | `snippets/class2_inclass_snippets.sql` | Notes 1 and Notes 2 |
| 3 | Joins from scratch, table design, CROSS JOIN, UNION, INTERSECT, EXCEPT | `class3_setup.sql` | `snippets/class3_inclass_snippets.sql` | Notes 2 |
| 4 | Subqueries: WHERE, IN, NOT IN | `class4_setup.sql` | `snippets/class4_inclass_snippets.sql` (practice set at the bottom) | Notes 3 (Subqueries) |
| 5 | EXISTS, NOT EXISTS, subquery as a table / column, CTEs (WITH) | `class5_setup.sql` | `snippets/class5_inclass_snippets.sql` (practice set at the bottom) | Notes 4 (EXISTS and CTEs) |
| 6 | Window functions part 1: OVER, ROW_NUMBER, RANK, DENSE_RANK, top N with a CTE | `class6_setup.sql` | `snippets/class6_inclass_snippets.sql` (practice set at the bottom) | Notes 5 (Window Functions 1) |
| 7 | Window functions part 2: PARTITION BY, running totals, LAG | `class7_setup.sql` | `snippets/class7_inclass_snippets.sql` (practice set at the bottom) | Notes 6 (Window Functions 2) |
| 8 | LEAD, LAG inside a group, monthly report; transactions: BEGIN, COMMIT, ROLLBACK, SAVEPOINT, ACID | `class8_setup.sql` | `snippets/class8_inclass_snippets.sql` (practice set at the bottom) | Notes 7 (Transactions) |
| 9 | Recap of COMMIT / ROLLBACK / SAVEPOINT; catching errors in a DO block; normalization: 1NF, 2NF, 3NF | `class9_setup.sql` | `snippets/class9_inclass_snippets.sql` (practice set at the bottom; Parts S and T build four tables step by step, run them in order) | Notes 8 (Normalization) |
| 10 | The ER diagram; views: CREATE, OR REPLACE, DROP, changing data through a view; materialized views and REFRESH | `class10_setup.sql` | `snippets/class10_inclass_snippets.sql` (practice set at the bottom; run Parts V and M in order) | Notes 9 (Views) |
| 11 | Functions in PL/pgSQL: parameters, variables, IF, return types, RETURNS TABLE, DEFAULT, OR REPLACE, DROP, a function with EXCEPTION; LeetCode 176, 177, 1873, 1667 | `class11_setup.sql` | `snippets/class11_inclass_snippets.sql` (practice set at the bottom; run Parts F, D, T, C, L in order) | Notes 10 (Functions) |
| 12 | Stored procedures (one hour): CREATE PROCEDURE, CALL, IN / OUT / INOUT parameters, RAISE EXCEPTION, IF NOT FOUND, COMMIT inside a procedure | `class12_setup.sql` | `snippets/class12_inclass_snippets.sql` (practice set at the bottom; run Parts P, T, O, C in order) | Notes 11 (Procedures) |
| 13 | Query plans: EXPLAIN, EXPLAIN ANALYZE; indexes: CREATE INDEX, when the planner uses one and when it does not, their cost, DROP INDEX, B-tree vs hash; access control: roles, GRANT, REVOKE, SET ROLE, a view and a procedure as security tools | `class13_setup.sql` | `snippets/class13_inclass_snippets.sql` (practice set at the bottom; run the setup again before it; run Parts E, I, S in order) | Notes 12 (Indexes and Security) |
| 14 | RetailMart project part 1: schema walkthrough (one row of each table, the links, one receipt in full, data-quality checks, the data dictionary); KPIs (revenue, orders, AOV, units, margin, by shop / category / month, year against year); problem statements (from the owner's question to a query) | `class14_setup.sql` | `snippets/class14_inclass_snippets.sql` (practice set at the bottom; every statement is a SELECT, so no setup re-run is needed) | Notes 13 (RetailMart 1) |
| 15 | RetailMart project part 2: the `sales` view and a CTE; window functions (LAG, running total, share with `OVER ()`, top 5 per shop, rank within a month); report joins (a CROSS JOIN spine with 0s, actual vs target, RFM member segments) | `class15_setup.sql` | `snippets/class15_inclass_snippets.sql` (the 12-query sql_mini_1 practice set at the bottom; all SELECTs, no setup re-run) | Notes 14 (RetailMart 2) |
| 16 | RetailMart project part 3: the dashboard. One view per chart tile; a materialized view for the heavy figure, with a refresh procedure; shaping and extracting data for a BI tool (CSV, pgAdmin Graph Visualiser); deployment (release record, read-only role, smoke test) | `class16_setup.sql` | `snippets/class16_inclass_snippets.sql` (8-question practice set at the bottom; two steps are done by clicking in pgAdmin) | Notes 15 (Dashboard) |

## Three rules for pgAdmin

1. The tab title of the Query Tool must say **sql_class**. If it says `postgres`, you are in the wrong database.
2. **F5 runs everything in the editor.** To run one statement, highlight it first.
3. If one statement in a run fails, PostgreSQL cancels the whole run. Nothing is half-done.

## If something looks wrong

| You see | Do this |
|---|---|
| `relation "students" does not exist` or `relation "accounts" does not exist` | Check the tab title says `sql_class`, then run `class14_setup.sql` again |
| `relation "students_n" does not exist` | Run `class14_setup.sql`: it creates the four class-9 tables ready-made. (If you are replaying class 9 with `class9_setup.sql`, run the REBUILD block in `class9_inclass_snippets.sql` instead) |
| `relation "receipts" does not exist` (class 13) | The receipts table comes with `class13_setup.sql` and later setups. Run `class14_setup.sql` |
| `relation "stores" does not exist` (class 14) | The RetailMart tables come only with `class14_setup.sql`. Run it |
| A class-3 snippet fails with `column "item" does not exist` | The project's orders table replaced the small class-3 one | Run `class3_setup.sql` to replay class 3, then `class14_setup.sql` to come back |
| Revenue comes out as 4492913.00 (class 14) | No status filter: cancelled and returned lines are included | Add `WHERE o.status = 'Completed'` (or put the condition in the ON clause of a LEFT JOIN report) |
| Average order value around 700 (class 14) | COUNT(*) counted lines after joining order_items | Use COUNT(DISTINCT o.order_id) |
| Kochi missing from a per-store report (class 14) | Inner join from orders, or a WHERE on the orders side of a LEFT JOIN | Start FROM stores with LEFT JOINs and put the status condition in the ON clause |
| A whole receipt missing from a per-receipt query (class 14) | Inner join to customers on a walk-in receipt (customer_id empty) | LEFT JOIN customers |
| Pune at the top of a descending growth list (class 14) | NULL sorts first in DESC order | `ORDER BY growth_pct DESC NULLS LAST` |
| `column "month" does not exist` in GROUP BY | An alias from the SELECT list used in GROUP BY | Repeat the expression in GROUP BY; aliases work in ORDER BY only |
| `aggregate functions are not allowed in WHERE` | A SUM or COUNT inside WHERE | Move the condition to HAVING |
| `relation "students_n" already exists` (class 9) | A build step was run twice. Run `class9_setup.sql` (it drops the four tables), then start Part S again |
| `duplicate key value violates unique constraint` when running a snippet | The row already exists. Run `class14_setup.sql` to reset, then try again |
| Nothing appears after F5 | You are on the Messages tab. Click Data Output |
| A `NOTICE` from a DO block does not appear | You are on the Data Output tab. Click Messages |
| A result does not match the comment | Run `class14_setup.sql` to reset the data, then re-run the statement |
| An EXPLAIN plan has different numbers from the comment (class 13) | Normal. Cost and milliseconds depend on the computer; only the shape (Seq Scan, Index Scan, Bitmap …) should match |
| `Seq Scan` where the comment says `Index Scan` (class 13) | The index is missing: not created, misspelt, or already dropped. List the indexes with the I3 query and create it again |
| `Index Scan` on a tiny table where the comment says `Seq Scan` (class 13) | The planner has no statistics for the table yet. Run `ANALYZE;` and EXPLAIN again |
| `permission denied for table …` on something that worked a moment ago (class 13) | You are still inside a `SET ROLE`. Run `RESET ROLE;` |
| `must be owner of table receipts` or `must be owner of procedure …` (class 13) | Same thing: still inside a `SET ROLE`. Run `RESET ROLE;` |
| `permission denied for schema public` when a role tries CREATE TABLE (class 13) | Expected: ordinary roles may not create objects in the public schema (PostgreSQL 15 and later). Run `RESET ROLE;` |
| `role "reception" already exists` (class 13) | Left over from an earlier run. Run `class14_setup.sql` (it removes the four class roles), or `DROP OWNED BY reception; DROP ROLE reception;` |
| `role "…" cannot be dropped because some objects depend on it` | The role still holds permissions. If the message adds `… objects in database X`, they are in that other database X. The current setup files skip such a role with a NOTICE and carry on, so download the latest `class14_setup.sql` and run it again. To remove the role completely: open a Query Tool on database X, run `DROP OWNED BY role_name;`, then run the setup again |
| `NOTICE: role reception still holds privileges in another database and was left in place` | Harmless: you practised class 13 in a second database. Nothing in class 14 uses the role |
| `unterminated dollar-quoted string` (class 11) | Only part of a CREATE FUNCTION was highlighted. Highlight from `CREATE` to `$$ LANGUAGE plpgsql;` |
| `function "x" already exists with same argument types` | The CREATE was run twice, or (class 12) yesterday's function of that name is still there. Run `class14_setup.sql`, or use `CREATE OR REPLACE` |
| `x() is a procedure` … `To call a procedure, use CALL.` | You wrote SELECT on a procedure. Write `CALL x();` |
| `x(...) is not a procedure` | You wrote CALL on a function. Write `SELECT x(...);` |
| `procedure x(integer, integer) does not exist` and x has an OUT parameter | The OUT slot needs a placeholder in the call: add `NULL` in its position |
| `syntax error at or near "INT"` right after RETURNS | A procedure has no RETURNS. Remove it; use an OUT parameter to report a value |
| `invalid transaction termination` | A COMMIT inside a procedure while a transaction is already open (a BEGIN you typed, or Auto commit switched off), or a COMMIT inside a function, which is never allowed. Run `ROLLBACK;`, tick Auto commit, CALL again |
| `function x(integer) does not exist` | Wrong type or number of values in the call, or a typo in the name. `'42'` is text, `42` is a number |
| `control reached end of function without RETURN` | An IF with no ELSE and nothing after END IF. Add a RETURN for the other case, with CREATE OR REPLACE |
| `cannot change return type of existing function` | OR REPLACE with a different RETURNS. `DROP FUNCTION name(types);` first |
| `column reference "x" is ambiguous` inside a function | An output column or parameter has the same name as a table column. Give the table a short name and write s.x |
| Rows come back as `(5,Sara)` | A RETURNS TABLE function was used in the column list. Write `SELECT * FROM name(...)` |
| A function you created is not in the tree | pgAdmin does not refresh by itself. Right-click **Functions** → Refresh |
| LeetCode says Wrong Answer on 176 / 177 when there is no such salary | Your query returns 0 rows; the site wants 1 row holding null. Wrap the query as a subquery inside `SELECT ( ... ) AS heading` with no FROM (see L3 and L6) |
| LeetCode says Wrong Answer though the rows look right | The column heading differs from the one asked for, or the editor is set to MySQL. Alias exactly as the problem names the column; choose PostgreSQL in the language menu |
| `relation "enrollment_details" does not exist` (class 10) | The view was not created yet, or the setup removed it. Run the CREATE VIEW statement (V2, then V8) again |
| `relation "enrollment_details" already exists` (class 10) | The CREATE VIEW was run twice. Continue; or `DROP VIEW enrollment_details;` and create it again |
| A view you created is not in the tree | pgAdmin does not refresh by itself. Right-click **Views** (or **Materialized Views**) → Refresh |
| `SELECT 7` after CREATE MATERIALIZED VIEW | Normal: the query ran and 7 rows were stored |
| A materialized view shows old numbers | Expected until you run `REFRESH MATERIALIZED VIEW name;` |
| `cannot change materialized view` | You tried INSERT / UPDATE / DELETE on a materialized view. Only REFRESH changes it |
| `cannot drop table … because other objects depend on it` | A view (or a foreign key) uses the table. Drop the view first; `CASCADE` drops everything that depends on the table |
| `current transaction is aborted, commands ignored until end of transaction block` | A statement inside an open transaction failed. Run `ROLLBACK;` once, then continue |
| `WARNING: there is no transaction in progress` | You ran COMMIT or ROLLBACK with no BEGIN open. Nothing was changed by it |
| A second Query Tool tab hangs on the spinner | It is waiting for a transaction left open in another tab. Run `COMMIT;` or `ROLLBACK;` in that other tab |

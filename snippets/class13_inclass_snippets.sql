-- =====================================================================
--  SQL CLASS 13  |  Every query from the class, in order, with explanations
--  Topics: how PostgreSQL runs a query and how to see it (EXPLAIN and
--          EXPLAIN ANALYZE); indexes: what one is, when the planner uses
--          it, when it does not, what it costs, the main index types;
--          and access control: roles, GRANT, REVOKE, SET ROLE, a view as
--          a security tool. 15-question practice set at the end.
-- =====================================================================
--  HOW TO USE THIS FILE
--  1. Run setup/class13_setup.sql first. It adds a table of 100,000
--     receipts; the indexing examples need a table that big.
--  2. Open this file in the Query Tool (folder icon -> Open File).
--  3. Highlight ONE statement and press F5.
--  4. Compare your result with the "Expect" line written above it.
--
--  EXPLAIN shows a PLAN: a few lines of text in Data Output under the
--  heading QUERY PLAN. The SHAPE of your plan (Seq Scan, Index Scan,
--  Bitmap Heap Scan, Sort...) should match the Expect line. The NUMBERS
--  (cost, rows, time in ms) depend on the machine and will differ.
--
--  Part S switches you to a less powerful role with SET ROLE. Every
--  such step ends with RESET ROLE. If something is "permission denied"
--  when it should not be, run  RESET ROLE;  and try again.
--
--  Do not run the whole file at once. Several statements FAIL ON PURPOSE,
--  and the first failure cancels everything else in the run.
--
--  TRY IT YOURSELF  = write it before looking at the answer below it.
--  EXTRA CHALLENGE  = optional, a little harder.
--  [null]           = how pgAdmin shows an empty box.
-- =====================================================================


-- =====================================================================
--  PART 0  |  Check that the setup worked
-- =====================================================================

-- 0.1  Must show 12 | 6 | 82500.50.
--      Expect: 1 row (12, 6, 82500.50)
SELECT (SELECT COUNT(*) FROM students)              AS students,
       (SELECT COUNT(*) FROM courses)               AS courses,
       (SELECT SUM(amount) FROM payments)            AS total_paid;

-- 0.2  The new table: 100,000 receipts from 50,000 students, two each.
--      Expect: 1 row (100000, 50000, 2024-01-01, 2025-11-30)
SELECT COUNT(*)                   AS receipts,
       COUNT(DISTINCT student_id) AS students,
       MIN(paid_on)               AS first_receipt,
       MAX(paid_on)               AS last_receipt
FROM receipts;

-- 0.3  You are the all-powerful user, and there is no other.
--      Expect: 1 row (postgres, postgres)
SELECT current_user,
       (SELECT string_agg(rolname, ', ') FROM pg_roles WHERE rolname NOT LIKE 'pg\_%') AS all_roles;


-- =====================================================================
--  PART E  |  EXPLAIN: how PostgreSQL plans to run your query
--  Before running a query, PostgreSQL decides HOW to run it: read the
--  whole table? use an index? sort? That decision is the PLAN. EXPLAIN
--  shows the plan without running the query; EXPLAIN ANALYZE runs it
--  and adds the real numbers: rows found, time taken.
-- =====================================================================

-- E1  Start from what you know: a query on our small students table, with EXPLAIN
--     in front. Two lines come back: the plan.
--     Expect: a plan of 2 lines: "Seq Scan on students (cost=... rows=3 width=...)"
--             and "Filter: ((city)::text = 'Chennai'::text)"
EXPLAIN
SELECT * FROM students WHERE city = 'Chennai';

-- E2  Upgrade: EXPLAIN ANALYZE runs the query too, and reports what really happened:
--     actual rows=3, Rows Removed by Filter: 9, and the time in milliseconds.
--     (The 12 data rows are NOT shown: ANALYZE throws the result away and keeps
--     only the measurements.)
--     Expect: a plan of 5 lines ending with "Planning Time" and "Execution Time"
EXPLAIN ANALYZE
SELECT * FROM students WHERE city = 'Chennai';

-- E3  Now the big table. Find one receipt by its number.
--     Expect: 1 row (23280, R-023280, 4321, 8500.00, 2024-06-29, UPI)
SELECT * FROM receipts WHERE receipt_no = 'R-023280';

-- E4  How did PostgreSQL find it? It read ALL 100,000 rows and threw away 99,999.
--     Expect: "Seq Scan on receipts", "Rows Removed by Filter: 99999", and an
--             Execution Time of a few milliseconds (on the teaching machine 7.5 ms)
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE receipt_no = 'R-023280';

-- E5  The same question for a student: two receipts out of 100,000, found the same
--     slow way.
--     Expect: "Seq Scan on receipts", "Rows Removed by Filter: 99998"
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE student_id = 4321;


-- =====================================================================
--  PART I  |  Indexes: a sorted list that points at the rows
--  An index is a separate structure, sorted by one or more columns, in
--  which each entry points at a row of the table. With an index on
--  receipt_no, PostgreSQL can jump to R-023280 instead of reading every
--  row. You never query an index directly; the planner uses it when it
--  judges that cheaper.
-- =====================================================================

-- I1  Create one. Messages tab: CREATE INDEX. On 100,000 rows this takes well
--     under a second.
--     Expect: CREATE INDEX
CREATE INDEX idx_receipts_no ON receipts (receipt_no);

-- I2  The same query as E4. The plan has changed: Index Scan using idx_receipts_no,
--     no "Rows Removed", and the Execution Time has dropped from milliseconds to
--     hundredths of a millisecond.
--     Expect: "Index Scan using idx_receipts_no on receipts", "Index Cond: ...",
--             Execution Time well under 1 ms (teaching machine 0.04 ms)
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE receipt_no = 'R-023280';

-- I3  Which indexes does receipts have? Two: the one you just made, and one that
--     was there from the start. A PRIMARY KEY is always backed by a UNIQUE index;
--     that is how the database checks for duplicates quickly.
--     Expect: 2 rows (idx_receipts_no, receipts_pkey)
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'receipts'
ORDER BY indexname;

-- I4  You have had indexes since class 2 without knowing: every PRIMARY KEY and
--     every UNIQUE column has one.
--     Expect: 4 rows (enrollments_n_pkey, payments_pkey, students_email_key, students_pkey)
SELECT tablename, indexname
FROM pg_indexes
WHERE tablename IN ('students', 'payments', 'enrollments_n')
ORDER BY tablename, indexname;

-- I5  Upgrade: an index on student_id, where each value matches TWO rows instead of
--     one. First the plan before the index (E5 again, for comparison).
--     Expect: "Seq Scan on receipts", "Rows Removed by Filter: 99998"
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE student_id = 4321;
--     Expect: CREATE INDEX
CREATE INDEX idx_receipts_student ON receipts (student_id);
--     A slightly different plan shape: Bitmap Index Scan, then Bitmap Heap Scan.
--     The index is read first to make a list of the pages that hold matching rows,
--     then those pages are fetched in order. Still the index, still fast.
--     Expect: "Bitmap Heap Scan on receipts" above "Bitmap Index Scan on
--             idx_receipts_student", Execution Time well under 1 ms
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE student_id = 4321;

-- I6  The planner CHOOSES. An index on paid_on exists after this statement, yet the
--     next two queries use it differently.
--     Expect: CREATE INDEX
CREATE INDEX idx_receipts_paid_on ON receipts (paid_on);
--     Receipts since March 2024: about 91% of the table. Reading the whole table is
--     cheaper than jumping into it 91,000 times, so the planner ignores the index.
--     Expect: "Seq Scan on receipts", "Filter: (paid_on >= '2024-03-01'::date)"
EXPLAIN
SELECT * FROM receipts WHERE paid_on >= '2024-03-01';
--     Receipts since November 2025: about 4% of the table. Now the index wins.
--     Expect: "Bitmap Heap Scan on receipts" ... "Bitmap Index Scan on idx_receipts_paid_on"
EXPLAIN
SELECT * FROM receipts WHERE paid_on >= '2025-11-01';
--     The counts behind those decisions.
--     Expect: 1 row (91421, 4260)
SELECT COUNT(*) FILTER (WHERE paid_on >= '2024-03-01') AS since_mar_2024,
       COUNT(*) FILTER (WHERE paid_on >= '2025-11-01') AS since_nov_2025
FROM receipts;

-- I7  A function wrapped around the column hides it from the index. Receipts of 2025,
--     written with EXTRACT: Seq Scan, even though idx_receipts_paid_on exists.
--     Expect: "Seq Scan on receipts", "Filter: (EXTRACT(year FROM paid_on) = ...)"
EXPLAIN
SELECT * FROM receipts WHERE EXTRACT(YEAR FROM paid_on) = 2025;
--     The same question written as a range on the bare column CAN use the index.
--     (Here it still chooses Seq Scan: 2025 is about half the table, see I6. The
--     point is that this form is index-able and EXTRACT's form never is.)
--     Expect: 1 row (47663)
SELECT COUNT(*) FROM receipts
WHERE paid_on >= '2025-01-01' AND paid_on < '2026-01-01';

-- I8  Indexes help sorting too. The five earliest receipts: without an index this is
--     "read everything, sort everything, keep five"; with idx_receipts_paid_on it is
--     "walk the index from the start, stop after five".
--     Expect: "Limit" above "Index Scan using idx_receipts_paid_on", Execution Time
--             well under 1 ms
EXPLAIN ANALYZE
SELECT receipt_no, paid_on, amount FROM receipts ORDER BY paid_on LIMIT 5;
--     Expect: 5 rows, all paid on 2024-01-01
SELECT receipt_no, paid_on, amount FROM receipts ORDER BY paid_on LIMIT 5;

-- I9  What indexes cost, part 1: space. The three indexes together are bigger than
--     the table.
--     Expect: 1 row (table about 6.9 MB, indexes about 8 MB)
SELECT pg_size_pretty(pg_relation_size('receipts')) AS table_size,
       pg_size_pretty(pg_indexes_size('receipts'))  AS all_indexes_size;
--     Expect: 4 rows (idx_receipts_no about 3 MB, idx_receipts_paid_on about 680 kB,
--             idx_receipts_student about 2 MB, receipts_pkey about 2.2 MB)
SELECT indexname, pg_size_pretty(pg_relation_size(indexname::regclass)) AS size
FROM pg_indexes
WHERE tablename = 'receipts'
ORDER BY indexname;

-- I10 EXTRA CHALLENGE. What indexes cost, part 2: every INSERT must also update every
--     index. Copy all 100,000 receipts into an empty table with no indexes, then
--     again into the same table with four indexes. Run one statement at a time and
--     compare the two Execution Times.
--     Expect: CREATE TABLE
CREATE TABLE receipts_copy (LIKE receipts);
--     Expect: "Insert on receipts_copy", Execution Time some tens of ms (teaching
--             machine about 80 ms)
EXPLAIN ANALYZE
INSERT INTO receipts_copy SELECT * FROM receipts;
--     Expect: TRUNCATE TABLE
TRUNCATE receipts_copy;
--     Expect: CREATE INDEX, four times
CREATE INDEX ON receipts_copy (receipt_no);
CREATE INDEX ON receipts_copy (student_id);
CREATE INDEX ON receipts_copy (paid_on);
CREATE INDEX ON receipts_copy (method);
--     Expect: "Insert on receipts_copy", Execution Time roughly ten times longer
--             (teaching machine about 800 ms)
EXPLAIN ANALYZE
INSERT INTO receipts_copy SELECT * FROM receipts;
--     Expect: DROP TABLE
DROP TABLE receipts_copy;

-- I11 Removing an index: DROP INDEX. The table is untouched; queries on receipt_no
--     go back to Seq Scan.
--     Expect: DROP INDEX
DROP INDEX idx_receipts_no;
--     Expect: "Seq Scan on receipts", "Rows Removed by Filter: 99999"
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE receipt_no = 'R-023280';

-- I12 TRY IT YOURSELF: receipts of exactly 10450 (the highest amount). Run the count,
--     EXPLAIN it (Seq Scan), create an index on amount, EXPLAIN again (Bitmap).
--     Expect: 1 row (500)
SELECT COUNT(*) FROM receipts WHERE amount = 10450;
--     Expect: "Seq Scan on receipts"
EXPLAIN
SELECT * FROM receipts WHERE amount = 10450;
--     Expect: CREATE INDEX
CREATE INDEX idx_receipts_amount ON receipts (amount);
--     Expect: "Bitmap Heap Scan on receipts" ... "Bitmap Index Scan on idx_receipts_amount"
EXPLAIN
SELECT * FROM receipts WHERE amount = 10450;

-- I13 EXTRA CHALLENGE: index TYPES. Everything so far was a B-tree, the default,
--     good for =, <, >, BETWEEN and ORDER BY. A HASH index handles = only, and
--     nothing else. Make one on receipt_no, see it used for =, then see a range
--     query ignore it.
--     Expect: CREATE INDEX
CREATE INDEX idx_receipts_no_hash ON receipts USING HASH (receipt_no);
--     Expect: "Index Scan using idx_receipts_no_hash on receipts"
EXPLAIN
SELECT * FROM receipts WHERE receipt_no = 'R-023280';
--     A range: the hash index cannot help, so Seq Scan.
--     Expect: "Seq Scan on receipts"
EXPLAIN
SELECT * FROM receipts WHERE receipt_no BETWEEN 'R-000001' AND 'R-000010';
--     Expect: DROP INDEX
DROP INDEX idx_receipts_no_hash;
--     Other types, for other kinds of data (named here, not used in this course):
--       GIN   -> searching inside arrays, JSON documents, full-text search
--       GiST  -> geometry (points, areas), ranges, "nearest to"
--       BRIN  -> enormous tables whose rows arrive in date order (logs, sensors)


-- =====================================================================
--  PART S  |  Access control: roles, GRANT, REVOKE
--  Until now you have been "postgres", the superuser, who may do
--  anything. Real systems give each person or program a ROLE with only
--  the rights it needs. GRANT gives a right; REVOKE takes it back.
--  SET ROLE lets you try a role out in this very tab; RESET ROLE brings
--  you back. Every step below that switches role ends with RESET ROLE.
-- =====================================================================

-- S1  Who am I? current_user is who the database is treating you as right now;
--     session_user is who logged in. The same, for the moment.
--     Expect: 1 row (postgres, postgres)
SELECT current_user, session_user;

-- S2  A new role for the reception desk. No password, no login: it is a bundle of
--     rights, not yet a person. It owns nothing and may do nothing.
--     Expect: CREATE ROLE
CREATE ROLE reception;
--     The list of roles on this server (pgAdmin: Login/Group Roles in the tree).
--     Expect: 2 rows (postgres t t, reception f f)
SELECT rolname, rolsuper, rolcanlogin
FROM pg_roles
WHERE rolname NOT LIKE 'pg\_%'
ORDER BY rolname;

-- S3  Become reception for a while. From here until RESET ROLE, every statement in
--     this tab runs with reception's rights.
--     Expect: SET
SET ROLE reception;
--     Expect: 1 row (reception, postgres)
SELECT current_user, session_user;
--     FAILS ON PURPOSE. reception has been given nothing.
--     Expect: ERROR: permission denied for table students
SELECT * FROM students;
--     Back to postgres.
--     Expect: RESET
RESET ROLE;

-- S4  Upgrade: GRANT one right. SELECT on one table.
--     Expect: GRANT
GRANT SELECT ON students TO reception;
--     Expect: SET
SET ROLE reception;
--     Reading works now.
--     Expect: 3 rows (Anu, John, Meena)
SELECT student_name, city FROM students WHERE city = 'Chennai' ORDER BY student_id;
--     FAILS ON PURPOSE. SELECT was granted; UPDATE was not.
--     Expect: ERROR: permission denied for table students
UPDATE students SET fees = 0 WHERE student_id = 1;
--     FAILS ON PURPOSE. Another table, no grant.
--     Expect: ERROR: permission denied for table instructors_n
SELECT * FROM instructors_n;
--     Expect: RESET
RESET ROLE;

-- S5  A VIEW as a security tool (class 10's idea, finished). The reception desk may
--     see instructors' names but not their phone numbers. Grant the view, not the
--     table. The view runs with the rights of its owner (postgres), so it can read
--     the table on reception's behalf.
--     Expect: CREATE VIEW
CREATE VIEW instructor_contacts AS
SELECT instructor_id, instructor_name
FROM instructors_n;
--     Expect: GRANT
GRANT SELECT ON instructor_contacts TO reception;
--     Expect: SET
SET ROLE reception;
--     FAILS ON PURPOSE. The table is still closed.
--     Expect: ERROR: permission denied for table instructors_n
SELECT * FROM instructors_n;
--     The view is open, and it has no phone column to leak.
--     Expect: 6 rows (Anita ... Asha), two columns
SELECT * FROM instructor_contacts ORDER BY instructor_id;
--     Expect: RESET
RESET ROLE;

-- S6  Where the grants are written down (pgAdmin: a table's Properties -> Security).
--     Expect: 2 rows (instructor_contacts SELECT, students SELECT)
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee = 'reception'
ORDER BY table_name, privilege_type;

-- S7  REVOKE takes a right back.
--     Expect: REVOKE
REVOKE SELECT ON students FROM reception;
--     Expect: SET
SET ROLE reception;
--     FAILS ON PURPOSE. Closed again.
--     Expect: ERROR: permission denied for table students
SELECT * FROM students;
--     The view is still granted.
--     Expect: 1 row (6)
SELECT COUNT(*) FROM instructor_contacts;
--     Expect: RESET
RESET ROLE;

-- S8  Upgrade: a role that can LOG IN is a user. Ravi joins the reception desk: he
--     gets a login and a password, and is made a member of reception, so he has
--     exactly reception's rights and nothing more. (A password in a class file is
--     fine; a password in a real file never is.)
--     Expect: CREATE ROLE
CREATE ROLE ravi LOGIN PASSWORD 'ravi123';
--     Expect: GRANT ROLE
GRANT reception TO ravi;
--     Expect: 3 rows (postgres t, ravi t, reception f)
SELECT rolname, rolcanlogin FROM pg_roles WHERE rolname NOT LIKE 'pg\_%' ORDER BY rolname;
--     Expect: SET
SET ROLE ravi;
--     Ravi can use the view, through his membership of reception.
--     Expect: 6 rows
SELECT * FROM instructor_contacts ORDER BY instructor_id;
--     FAILS ON PURPOSE. And nothing reception cannot do.
--     Expect: ERROR: permission denied for table instructors_n
SELECT * FROM instructors_n;
--     Expect: RESET
RESET ROLE;

-- S9  EXTRA CHALLENGE: a PROCEDURE as a security tool (class 12's idea, finished).
--     Reception may enrol a student but must not touch enrollments_n directly.
--     Step 1: a procedure, and EXECUTE granted. It fails: the procedure runs with
--     the CALLER's rights, and reception may not write to the table.
--     Expect: CREATE PROCEDURE
CREATE PROCEDURE enrol_student(p_roll INT, p_course INT) AS $$
BEGIN
    INSERT INTO enrollments_n VALUES (p_roll, p_course);
END;
$$ LANGUAGE plpgsql;
--     Expect: GRANT
GRANT EXECUTE ON PROCEDURE enrol_student(INT, INT) TO reception;
--     Expect: SET
SET ROLE reception;
--     FAILS ON PURPOSE.
--     Expect: ERROR: permission denied for table enrollments_n
CALL enrol_student(12, 106);
--     Expect: RESET
RESET ROLE;
--     Step 2: SECURITY DEFINER makes the procedure run with its OWNER's rights
--     (postgres) whoever calls it. Now reception can enrol, and still cannot touch
--     the table any other way.
--     Expect: ALTER PROCEDURE
ALTER PROCEDURE enrol_student(INT, INT) SECURITY DEFINER;
--     Expect: SET
SET ROLE reception;
--     Expect: CALL
CALL enrol_student(12, 106);
--     FAILS ON PURPOSE. The front door is open; the window is not.
--     Expect: ERROR: permission denied for table enrollments_n
INSERT INTO enrollments_n VALUES (12, 101);
--     Expect: RESET
RESET ROLE;
--     Deepa is in Cloud Computing, put there by a role that cannot read the table.
--     Expect: 1 row (12, 106)
SELECT * FROM enrollments_n WHERE roll_no = 12;


-- =====================================================================
--  PART Z  |  Final question
-- =====================================================================

-- Z1  A role auditor that may read receipts and payments and nothing else. Prove
--     both halves. Run one statement at a time.
--     Expect: CREATE ROLE
CREATE ROLE auditor;
--     Expect: GRANT
GRANT SELECT ON receipts, payments TO auditor;
--     Expect: SET
SET ROLE auditor;
--     Expect: 1 row (100000, 82500.50)
SELECT (SELECT COUNT(*) FROM receipts) AS receipts, (SELECT SUM(amount) FROM payments) AS payments;
--     FAILS ON PURPOSE.
--     Expect: ERROR: permission denied for table students
SELECT * FROM students;
--     Expect: RESET
RESET ROLE;


-- =====================================================================
--  PRACTICE SET  |  15 questions with answers
--  RUN THE SETUP AGAIN FIRST (setup/class13_setup.sql): it removes the
--  indexes, views and roles from class and resets the data. Cover the
--  answer, write your own, then compare. For EXPLAIN questions, compare
--  the SHAPE of the plan, not the numbers.
--
--  Level 1 - reading plans
--    P1  EXPLAIN a query for the course with course_id 102. Which scan does it use,
--        and why, although course_id is a primary key with an index?
--    P2  EXPLAIN SELECT * FROM receipts WHERE method = 'Cash'. Which scan? How many
--        rows does the planner expect? Would an index on method change it?
--    P3  EXPLAIN ANALYZE the receipts of student 777. Rows Removed by Filter?
--  Level 2 - indexes
--    P4  Create an index on receipts(student_id). EXPLAIN ANALYZE P3 again: the plan
--        shape, and roughly how much faster.
--    P5  Count the receipts paid between 2024-06-01 and 2024-06-30 (inclusive). Then
--        create an index on paid_on and EXPLAIN the same count.            (4290)
--    P6  List the indexes on receipts with their sizes.                    (3 rows)
--    P7  Drop the index on student_id. EXPLAIN P3 once more: back to Seq Scan.
--  Level 3 - roles
--    P8  A role finance that may read payments and receipts. Prove it can read
--        payments and cannot read students.
--    P9  Give finance the right to UPDATE students as well. Prove it can now change
--        a fee, then put the fee back (as postgres).
--    P10 Take the UPDATE right away again, keep SELECT. Prove the change is refused.
--  Level 4 - spot the error, and design (no query needed)
--    P11 Spot the error: after SET ROLE reception, CREATE INDEX ... fails with
--        "must be owner of table receipts". What happened, and what is the fix?
--    P12 Spot the error: DROP ROLE finance; -> "role "finance" cannot be dropped
--        because some objects depend on it". Why, and what must come first?
--    P13 Would an index help? (a) WHERE course_id = 102 on a 7-row table. (b) WHERE
--        receipt_no = 'R-000500' on 100,000 rows. (c) WHERE paid_on >= '2024-02-01'
--        (95% of rows). (d) ORDER BY paid_on LIMIT 10.
--    P14 Which index type? (a) Look up orders by order number, and list them by
--        date. (b) Search inside JSON documents. (c) Only ever "= this exact code",
--        never a range. (d) A sensor table of two billion rows in time order.
--    P15 Design: reception may see students' names and cities but not fees; finance
--        may see and change fees; nobody but postgres may touch instructors' phone
--        numbers. Which objects do you create, and which GRANTs do you write?
-- =====================================================================

-- P1  Index Scan? No: "Seq Scan on courses_n", Filter: (course_id = 102). The table
--     is 7 rows on one page; reading that page is cheaper than reading an index page
--     and then the table page. The planner only uses an index when it saves work.
EXPLAIN
SELECT * FROM courses_n WHERE course_id = 102;

-- P2  "Seq Scan on receipts", rows= about 25000 (a quarter of the table). An index on method
--     would not be used: fetching 25,000 scattered rows through an index costs more
--     than reading the table once.
EXPLAIN
SELECT * FROM receipts WHERE method = 'Cash';

-- P3  "Seq Scan on receipts", Rows Removed by Filter: 99998, a few milliseconds.
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE student_id = 777;

-- P4  Expect: CREATE INDEX, then "Bitmap Heap Scan ... Bitmap Index Scan on
--     idx_receipts_student", Execution Time well under 1 ms: 100 times faster or more.
CREATE INDEX idx_receipts_student ON receipts (student_id);
EXPLAIN ANALYZE
SELECT * FROM receipts WHERE student_id = 777;

-- P5  Expect: 1 row (4290); then CREATE INDEX; then "Aggregate" above "Bitmap Heap
--     Scan ... Bitmap Index Scan on idx_receipts_paid_on"
SELECT COUNT(*) FROM receipts WHERE paid_on BETWEEN '2024-06-01' AND '2024-06-30';
CREATE INDEX idx_receipts_paid_on ON receipts (paid_on);
EXPLAIN
SELECT COUNT(*) FROM receipts WHERE paid_on BETWEEN '2024-06-01' AND '2024-06-30';

-- P6  Expect: 3 rows (idx_receipts_paid_on about 680 kB, idx_receipts_student about
--     2 MB, receipts_pkey about 2.2 MB)
SELECT indexname, pg_size_pretty(pg_relation_size(indexname::regclass)) AS size
FROM pg_indexes
WHERE tablename = 'receipts'
ORDER BY indexname;

-- P7  Expect: DROP INDEX, then "Seq Scan on receipts"
DROP INDEX idx_receipts_student;
EXPLAIN
SELECT * FROM receipts WHERE student_id = 777;

-- P8  Run one statement at a time.
--     Expect: CREATE ROLE
CREATE ROLE finance;
--     Expect: GRANT
GRANT SELECT ON payments, receipts TO finance;
--     Expect: SET
SET ROLE finance;
--     Expect: 1 row (82500.50)
SELECT SUM(amount) FROM payments;
--     FAILS ON PURPOSE.
--     Expect: ERROR: permission denied for table students
SELECT * FROM students;
--     Expect: RESET
RESET ROLE;

-- P9  Run one statement at a time.
--     Expect: GRANT
GRANT SELECT, UPDATE ON students TO finance;
--     Expect: SET
SET ROLE finance;
--     Expect: UPDATE 1
UPDATE students SET fees = 12500 WHERE student_id = 1;
--     Expect: 1 row (Anu, 12500)
SELECT student_name, fees FROM students WHERE student_id = 1;
--     Expect: RESET
RESET ROLE;
--     Expect: UPDATE 1
UPDATE students SET fees = 12000 WHERE student_id = 1;

-- P10 Run one statement at a time.
--     Expect: REVOKE
REVOKE UPDATE ON students FROM finance;
--     Expect: SET
SET ROLE finance;
--     Expect: 1 row (12)
SELECT COUNT(*) FROM students;
--     FAILS ON PURPOSE.
--     Expect: ERROR: permission denied for table students
UPDATE students SET fees = 0 WHERE student_id = 1;
--     Expect: RESET
RESET ROLE;

-- P11 You are still reception: SET ROLE was run and RESET ROLE was not. Only the
--     owner of a table (or a superuser) may add an index to it. Run RESET ROLE; and
--     create the index as postgres. The setup file starts with RESET ROLE for this
--     reason.

-- P12 finance still holds privileges (the SELECTs on payments, receipts, students),
--     and a role with privileges or objects cannot be dropped. First DROP OWNED BY
--     finance; (which removes its privileges in this database), then DROP ROLE finance;.

-- P13 (a) No: one page; the planner reads it directly (P1).
--     (b) Yes: one row out of 100,000; Index Scan instead of reading everything.
--     (c) No: nearly every row is wanted; a Seq Scan is cheaper and the planner will
--         pick it even if the index exists (I6).
--     (d) Yes: with an index on paid_on the planner walks the index from the start
--         and stops after ten (I8); without it, it sorts all 100,000 rows.

-- P14 (a) B-tree: equality and ordering. (b) GIN. (c) Hash is possible; a B-tree
--     also works and is the usual choice. (d) BRIN.

-- P15 Objects: a view student_directory AS SELECT student_id, student_name, city
--     FROM students (no fees); roles reception and finance.
--     GRANT SELECT ON student_directory TO reception;
--     GRANT SELECT, UPDATE ON students TO finance;   (or UPDATE (fees) only)
--     No grant at all on instructors_n to anyone; a view instructor_contacts without
--     the phone column for whoever needs the names. postgres keeps everything.

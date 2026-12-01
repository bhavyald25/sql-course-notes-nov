-- =====================================================================
--  SQL CLASS 11  |  Every query from the class, in order, with explanations
--  Topics: functions in PL/pgSQL. Writing a function, calling it, giving
--          it inputs (parameters), DECLARE and SELECT INTO, IF / ELSIF /
--          ELSE, return types (TEXT, NUMERIC, INT, BOOLEAN, DATE, a whole
--          table of rows), DEFAULT values, CREATE OR REPLACE, DROP, and
--          a function that changes data and catches its own errors.
--          Then three LeetCode problems, one of them a function.
--          15-question practice set at the end.
-- =====================================================================
--  HOW TO USE THIS FILE
--  1. Run setup/class11_setup.sql first.
--  2. Open this file in the Query Tool (folder icon -> Open File).
--  3. Highlight ONE statement and press F5. A CREATE FUNCTION is ONE
--     statement: highlight from CREATE down to the line
--     $$ LANGUAGE plpgsql;
--  4. Compare your result with the "Expect" line written above it.
--
--  Functions stay in the database once created. Later statements call
--  functions made by earlier ones, so run the file in order. The setup
--  removes every function from this file, so running it again is the
--  way to start over.
--
--  Do not run the whole file at once. Several statements FAIL ON PURPOSE,
--  and the first failure cancels everything else in the run.
--
--  pgAdmin: new functions appear under Schemas -> public -> Functions
--  after you right-click Functions and choose Refresh.
--
--  TRY IT YOURSELF  = write the function before looking at the answer below it.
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

-- 0.2  The class-9 tables are there too, and three small LeetCode tables.
--      Expect: 1 row (12, 7, 13, 6, 3)
SELECT (SELECT COUNT(*) FROM students_n)    AS students,
       (SELECT COUNT(*) FROM courses_n)     AS courses,
       (SELECT COUNT(*) FROM enrollments_n) AS enrollments,
       (SELECT COUNT(*) FROM instructors_n) AS instructors,
       (SELECT COUNT(*) FROM lc_employee)   AS lc_rows;


-- =====================================================================
--  PART F  |  A function: a small program with a name, inputs and an answer
--  ROUND(), COUNT(), UPPER() are functions somebody else wrote. Today you
--  write your own. The shape is the DO block from class 9 with four
--  additions: a name, a list of inputs in brackets, RETURNS <type> for
--  the kind of answer it gives back, and LANGUAGE plpgsql at the end.
--  RETURN names the value sent back and finishes the body.
-- =====================================================================

-- F1  The smallest function that runs: no inputs, always the same answer.
--     Messages tab: CREATE FUNCTION. Nothing is shown yet; the program is now
--     stored under the name say_hello.
--     Expect: CREATE FUNCTION
CREATE FUNCTION say_hello() RETURNS TEXT AS $$
BEGIN
    RETURN 'Hello from a function';
END;
$$ LANGUAGE plpgsql;

-- F2  Call it where a built-in function would go: in a SELECT. Call it as often as
--     you like; a DO block ran once and was gone.
--     Expect: 1 row (Hello from a function)
SELECT say_hello();
--     Alongside anything else in the same SELECT.
--     Expect: 1 row (Hello from a function, today's date)
SELECT say_hello() AS message, CURRENT_DATE AS today;

-- F3  FAILS ON PURPOSE. Creating it a second time: the name is taken.
--     (CREATE OR REPLACE, in D7, is the way to change a function that exists.)
--     Expect: ERROR: function "say_hello" already exists with same argument types
CREATE FUNCTION say_hello() RETURNS TEXT AS $$
BEGIN
    RETURN 'Hello again';
END;
$$ LANGUAGE plpgsql;

-- F4  Upgrade: one input. p_name TEXT inside the brackets is a parameter: a value
--     the caller supplies each time. The p_ in front is only a habit that keeps
--     parameters apart from column names.
--     Expect: CREATE FUNCTION
CREATE FUNCTION greet(p_name TEXT) RETURNS TEXT AS $$
BEGIN
    RETURN 'Hello, ' || p_name || '!';
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (Hello, Anu!)
SELECT greet('Anu');

-- F5  A function runs once for every row it is used on. Twelve students, twelve
--     greetings, one line of SQL.
--     Expect: 12 rows (Hello, Anu! ... Hello, Deepa!)
SELECT student_name, greet(student_name) AS greeting
FROM students_n
ORDER BY roll_no;

-- F6  Upgrade: a number in, a number out. 18% tax on an amount.
--     Expect: CREATE FUNCTION
CREATE FUNCTION gst_amount(p_amount NUMERIC) RETURNS NUMERIC AS $$
BEGIN
    RETURN ROUND(p_amount * 0.18, 2);
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (180.00)
SELECT gst_amount(1000);
--     The same function used twice in one SELECT, on every payment.
--     Expect: 8 rows (payment 3: 7500.50, 1350.09, 8850.59)
SELECT payment_id, amount,
       gst_amount(amount)           AS gst,
       amount + gst_amount(amount)  AS with_gst
FROM payments
ORDER BY payment_id;

-- F7  Upgrade: two inputs, separated by a comma. Values are matched to parameters by
--     position: the first value fills p_fees, the second p_percent.
--     Expect: CREATE FUNCTION
CREATE FUNCTION discount(p_fees INT, p_percent NUMERIC) RETURNS NUMERIC AS $$
BEGIN
    RETURN ROUND(p_fees * (1 - p_percent / 100), 2);
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (13500.00)
SELECT discount(15000, 10);
--     Expect: 12 rows (Anu 12000 -> 10800.00, Arjun 20000 -> 18000.00)
SELECT student_name, fees, discount(fees, 10) AS after_10_pct
FROM students
ORDER BY student_id;

-- F8  FAILS ON PURPOSE. greet wants a TEXT; 42 is an INTEGER. The database looks
--     for a function called greet that takes an integer, finds none, and says so.
--     A function is known by its name AND the types of its inputs.
--     Expect: ERROR: function greet(integer) does not exist
--             HINT: No function matches the given name and argument types.
SELECT greet(42);


-- =====================================================================
--  PART D  |  Functions that read tables, remember values, and decide
--  Up to now nothing inside a function touched a table. Now the function
--  looks things up, keeps what it found in a variable (DECLARE ...
--  SELECT ... INTO), and chooses between answers with IF / ELSIF / ELSE.
-- =====================================================================

-- D1  Start simple: the answer is one query, written straight after RETURN.
--     Total paid by one student; COALESCE turns "no payments" into 0.
--     Expect: CREATE FUNCTION
CREATE FUNCTION total_paid(p_student INT) RETURNS NUMERIC AS $$
BEGIN
    RETURN (SELECT COALESCE(SUM(amount), 0)
            FROM payments
            WHERE student_id = p_student);
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (12000.00)
SELECT total_paid(1);
--     Priya has paid nothing: 0, not an empty box, thanks to COALESCE.
--     Expect: 1 row (0)
SELECT total_paid(3);

-- D2  On every student at once. The function runs twelve times, once per row.
--     Expect: 12 rows (Anu 12000.00, Rahul 7500.50, Priya 0, ... Deepa 0)
SELECT student_id, student_name, fees, total_paid(student_id) AS paid
FROM students
ORDER BY student_id;

-- D3  Upgrade: two lookups, so the results are kept in variables. DECLARE names
--     them with a type; SELECT ... INTO fills one; the RETURN uses both.
--     Expect: CREATE FUNCTION
CREATE FUNCTION balance_due(p_student INT) RETURNS NUMERIC AS $$
DECLARE
    v_fees INT;
    v_paid NUMERIC;
BEGIN
    SELECT fees INTO v_fees FROM students WHERE student_id = p_student;
    SELECT COALESCE(SUM(amount), 0) INTO v_paid FROM payments WHERE student_id = p_student;
    RETURN v_fees - v_paid;
END;
$$ LANGUAGE plpgsql;
--     Rahul: fees 15000, paid 7500.50.
--     Expect: 1 row (7499.50)
SELECT balance_due(2);
--     Expect: 12 rows (Anu 0.00, Rahul 7499.50, Priya 15000, ... Deepa 15000)
SELECT student_name, fees, total_paid(student_id) AS paid, balance_due(student_id) AS due
FROM students
ORDER BY student_id;

-- D4  Upgrade: a decision. IF ... THEN ... ELSIF ... ELSE ... END IF. Each branch
--     has its own RETURN. Note v_paid := total_paid(p_student): a function may
--     call another function, and := puts a value into a variable.
--     Expect: CREATE FUNCTION
CREATE FUNCTION fee_status(p_student INT) RETURNS TEXT AS $$
DECLARE
    v_fees INT;
    v_paid NUMERIC;
BEGIN
    SELECT fees INTO v_fees FROM students WHERE student_id = p_student;
    v_paid := total_paid(p_student);
    IF v_paid >= v_fees THEN
        RETURN 'Paid';
    ELSIF v_paid > 0 THEN
        RETURN 'Partial';
    ELSE
        RETURN 'Unpaid';
    END IF;
END;
$$ LANGUAGE plpgsql;
--     Anu paid in full, Rahul half, Priya nothing.
--     Expect: 1 row (Paid, Partial, Unpaid)
SELECT fee_status(1), fee_status(2), fee_status(3);

-- D5  A function you wrote works anywhere a built-in one does: in the column list,
--     in GROUP BY, in WHERE. (Compare class 7, where WHERE refused a window function.)
--     Expect: 12 rows (5 Paid, 1 Partial, 6 Unpaid)
SELECT student_name, fees, total_paid(student_id) AS paid, fee_status(student_id) AS status
FROM students
ORDER BY student_id;
--     Expect: 3 rows (Paid 5, Partial 1, Unpaid 6)
SELECT fee_status(student_id) AS status, COUNT(*) AS students
FROM students
GROUP BY fee_status(student_id)
ORDER BY status;
--     Expect: 6 rows (Priya 15000, Kiran 18000, Meena 14000, Divya 16000, Nisha 11000,
--             Deepa 15000)
SELECT student_name, balance_due(student_id) AS due
FROM students
WHERE fee_status(student_id) = 'Unpaid'
ORDER BY student_id;

-- D6  A function with a gap in it. The IF has no ELSE and nothing after it, so when
--     the condition is false the function reaches END with no answer to give.
--     Creating it works: the body is only checked when it runs.
--     Expect: CREATE FUNCTION
CREATE FUNCTION grade(p_paid NUMERIC, p_fees INT) RETURNS TEXT AS $$
BEGIN
    IF p_paid >= p_fees THEN
        RETURN 'Paid';
    END IF;
END;
$$ LANGUAGE plpgsql;
--     The condition is true: fine.
--     Expect: 1 row (Paid)
SELECT grade(100, 100);
--     FAILS ON PURPOSE. The condition is false and there is no RETURN to reach.
--     Expect: ERROR: control reached end of function without RETURN
SELECT grade(0, 100);

-- D7  CREATE OR REPLACE FUNCTION: swap in a new body under the same name and inputs.
--     A RETURN after the IF catches every case the IF did not.
--     Expect: CREATE FUNCTION
CREATE OR REPLACE FUNCTION grade(p_paid NUMERIC, p_fees INT) RETURNS TEXT AS $$
BEGIN
    IF p_paid >= p_fees THEN
        RETURN 'Paid';
    END IF;
    RETURN 'Not paid';
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (Not paid)
SELECT grade(0, 100);

-- D8  FAILS ON PURPOSE. OR REPLACE may change the body, not the kind of answer.
--     To change RETURNS, drop the function and create it again.
--     Expect: ERROR: cannot change return type of existing function
--             HINT: Use DROP FUNCTION grade(numeric,integer) first.
CREATE OR REPLACE FUNCTION grade(p_paid NUMERIC, p_fees INT) RETURNS BOOLEAN AS $$
BEGIN
    RETURN p_paid >= p_fees;
END;
$$ LANGUAGE plpgsql;

-- D9  DROP FUNCTION, with the input types in brackets: that is the function's full
--     name. Afterwards a call to it is an unknown function.
--     Expect: DROP FUNCTION
DROP FUNCTION grade(NUMERIC, INT);
--     FAILS ON PURPOSE.
--     Expect: ERROR: function grade(integer, integer) does not exist
SELECT grade(0, 100);


-- =====================================================================
--  PART T  |  Return types: what kind of answer comes back
--  So far: TEXT and NUMERIC. A function may give back any type a column
--  can hold (INT, BOOLEAN, DATE, ...). With RETURNS TABLE it gives back
--  rows, and such a function is placed after FROM, where a table would go.
-- =====================================================================

-- T1  RETURNS BOOLEAN: a yes/no answer. EXISTS from class 5 is already a yes/no.
--     Expect: CREATE FUNCTION
CREATE FUNCTION is_enrolled(p_roll INT, p_course INT) RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (SELECT 1
                   FROM enrollments_n
                   WHERE roll_no = p_roll AND course_id = p_course);
END;
$$ LANGUAGE plpgsql;
--     Is Anu in SQL (102)? In Java (103)?
--     Expect: 1 row (true, false)
SELECT is_enrolled(1, 102) AS anu_sql, is_enrolled(1, 103) AS anu_java;
--     A yes/no function IS a WHERE condition.
--     Expect: 4 rows (Anu, Rahul, Priya, Meena)
SELECT roll_no, student_name
FROM students_n
WHERE is_enrolled(roll_no, 102)
ORDER BY roll_no;

-- T2  RETURNS INT: a count.
--     Expect: CREATE FUNCTION
CREATE FUNCTION course_count(p_roll INT) RETURNS INT AS $$
BEGIN
    RETURN (SELECT COUNT(*) FROM enrollments_n WHERE roll_no = p_roll);
END;
$$ LANGUAGE plpgsql;
--     Expect: 12 rows (Anu 2, Rahul 2, the rest 1, Deepa 0)
SELECT student_name, course_count(roll_no) AS courses
FROM students_n
ORDER BY roll_no;

-- T3  RETURNS DATE: the next payment is due 30 days after the last one. A student
--     with no payment gets an empty box: MAX of nothing is NULL, and NULL + 30 is
--     NULL.
--     Expect: CREATE FUNCTION
CREATE FUNCTION next_payment_due(p_student INT) RETURNS DATE AS $$
BEGIN
    RETURN (SELECT MAX(paid_on) + 30 FROM payments WHERE student_id = p_student);
END;
$$ LANGUAGE plpgsql;
--     Expect: 12 rows (Anu 2026-03-12, Rahul 2026-02-11, Priya [null], John 2026-03-17,
--             Sara 2026-03-31, Arjun 2026-05-12, Ravi 2026-06-14; the other five [null])
SELECT student_name, next_payment_due(student_id) AS due_on
FROM students
ORDER BY student_id;

-- T4  RETURNS TABLE: several rows come back. The columns of the answer are listed in
--     brackets after RETURNS TABLE, and RETURN QUERY hands back a whole SELECT.
--     This first version has a trap in it; creating it works, calling it does not.
--     Expect: CREATE FUNCTION
CREATE FUNCTION students_in_city(p_city TEXT)
RETURNS TABLE (roll_no INT, student_name VARCHAR) AS $$
BEGIN
    RETURN QUERY SELECT roll_no, student_name FROM students_n WHERE city = p_city ORDER BY roll_no;
END;
$$ LANGUAGE plpgsql;
--     FAILS ON PURPOSE. roll_no is now two things: a column of students_n and an
--     output column of the function. PostgreSQL will not guess which one you mean.
--     Expect: ERROR: column reference "roll_no" is ambiguous
--             DETAIL: It could refer to either a PL/pgSQL variable or a table column.
SELECT * FROM students_in_city('Mumbai');

-- T5  The fix: give the table a short name (an alias, class 3) and write s.roll_no,
--     s.student_name. Then there is only one thing each name can mean.
--     Expect: CREATE FUNCTION
CREATE OR REPLACE FUNCTION students_in_city(p_city TEXT)
RETURNS TABLE (roll_no INT, student_name VARCHAR) AS $$
BEGIN
    RETURN QUERY
        SELECT s.roll_no, s.student_name
        FROM students_n s
        WHERE s.city = p_city
        ORDER BY s.roll_no;
END;
$$ LANGUAGE plpgsql;
--     Because rows come back, the call goes after FROM, in a table's place.
--     Expect: 3 rows (Sara, Ravi, Nisha)
SELECT * FROM students_in_city('Mumbai');
--     Expect: 3 rows (Anu, John, Meena)
SELECT * FROM students_in_city('Chennai');
--     Expect: 0 rows
SELECT * FROM students_in_city('Goa');

-- T6  What happens if you forget FROM: each row comes back squashed into one column,
--     written like (5,Sara). Not an error, but not what you want either.
--     Expect: 3 rows ((5,Sara), (10,Ravi), (11,Nisha))
SELECT students_in_city('Mumbai');

-- T7  DEFAULT: a parameter the caller may leave out. Give one argument and the
--     default is used; give two and yours is used.
--     Expect: CREATE FUNCTION
CREATE FUNCTION fee_after_discount(p_fees INT, p_percent NUMERIC DEFAULT 10)
RETURNS NUMERIC AS $$
BEGIN
    RETURN ROUND(p_fees * (1 - p_percent / 100), 2);
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (13500.00, 11250.00)
SELECT fee_after_discount(15000) AS default_10, fee_after_discount(15000, 25) AS with_25;


-- =====================================================================
--  PART C  |  A function that changes data, and catches its own errors
--  A function may INSERT, UPDATE or DELETE. With an EXCEPTION section
--  (class 9) it can turn a red error into a plain answer. Tomorrow's
--  stored procedures are built for this kind of job; today's version
--  shows the pieces.
-- =====================================================================

-- C1  enrol(student, course): insert the pair and answer 'Enrolled'. If the pair is
--     already there, answer 'Already enrolled'; if the student or course does not
--     exist, say so. Three possible answers, no red errors.
--     Expect: CREATE FUNCTION
CREATE FUNCTION enrol(p_roll INT, p_course INT) RETURNS TEXT AS $$
BEGIN
    INSERT INTO enrollments_n VALUES (p_roll, p_course);
    RETURN 'Enrolled';
EXCEPTION
    WHEN unique_violation THEN
        RETURN 'Already enrolled';
    WHEN foreign_key_violation THEN
        RETURN 'No such student or course';
END;
$$ LANGUAGE plpgsql;
--     Deepa joins Cloud Computing.
--     Expect: 1 row (Enrolled)
SELECT enrol(12, 106);
--     The same pair again.
--     Expect: 1 row (Already enrolled)
SELECT enrol(12, 106);
--     Student 99 does not exist.
--     Expect: 1 row (No such student or course)
SELECT enrol(99, 101);
--     Course 999 does not exist.
--     Expect: 1 row (No such student or course)
SELECT enrol(1, 999);
--     Of the four calls, one wrote a row; the other three were answered and left
--     the table alone.
--     Expect: 1 row (12, 106)
SELECT * FROM enrollments_n WHERE roll_no = 12;

-- C2  A function runs inside the caller's transaction (class 8). Enrol Anu in Cloud
--     Computing inside BEGIN, check, then ROLLBACK: the enrolment is gone.
--     Run the five statements separately, all in this tab.
BEGIN;
--     Expect: 1 row (Enrolled)
SELECT enrol(1, 106);
--     Expect: 1 row (3)
SELECT course_count(1) AS anu_courses;
ROLLBACK;
--     Expect: 1 row (2)
SELECT course_count(1) AS anu_courses;

-- C3  Where the database lists your functions (pgAdmin: Schemas -> public ->
--     Functions, after Refresh). data_type is the return type; a RETURNS TABLE
--     function shows as record.
--     Expect: 13 rows (balance_due numeric ... total_paid numeric)
SELECT routine_name, data_type
FROM information_schema.routines
WHERE routine_schema = 'public'
ORDER BY routine_name;


-- =====================================================================
--  PART L  |  Three LeetCode problems
--  LeetCode's SQL problems give you a table and a question; you write
--  one query and the site checks it against hidden test data. Problem
--  177 is the only one on the site that asks for a FUNCTION, and it is
--  exactly today's RETURNS TABLE. Our copies of the tables are called
--  lc_employee, lc_employees and lc_users; on the site, drop the lc_.
--  Before writing anything there, switch the editor's language from the
--  default (MySQL) to PostgreSQL.
-- =====================================================================

-- L0  The LeetCode 176 / 177 table: three salaries.
--     Expect: 3 rows (100, 200, 300)
SELECT * FROM lc_employee ORDER BY id;

-- L1  LeetCode 176, Second Highest Salary. "Return the second highest DISTINCT
--     salary. If there is none, return null."
--     Start from what you know: sort downwards, skip one, take one (OFFSET, class 2).
--     DISTINCT is in the question for a reason: a salary earned by two people is
--     still one salary.
--     Expect: 1 row (200)
SELECT DISTINCT salary
FROM lc_employee
ORDER BY salary DESC
LIMIT 1 OFFSET 1;

-- L2  The catch: with fewer than two different salaries, that query returns NO ROW,
--     and LeetCode wants ONE row holding null. OFFSET 5 shows it.
--     Expect: 0 rows
SELECT DISTINCT salary
FROM lc_employee
ORDER BY salary DESC
LIMIT 1 OFFSET 5;

-- L3  The fix: wrap it as a subquery in a SELECT with no FROM (class 4). A subquery
--     that finds nothing becomes an empty box, and the outer SELECT always gives one
--     row. The alias is the column name LeetCode asks for. This is the accepted
--     answer to 176.
--     Expect: 1 row (200)
SELECT (SELECT DISTINCT salary
        FROM lc_employee
        ORDER BY salary DESC
        LIMIT 1 OFFSET 1) AS SecondHighestSalary;
--     The same shape with OFFSET 5: one row, empty box.
--     Expect: 1 row ([null])
SELECT (SELECT DISTINCT salary
        FROM lc_employee
        ORDER BY salary DESC
        LIMIT 1 OFFSET 5) AS SecondHighestSalary;

-- L4  LeetCode 177, Nth Highest Salary. The site gives you this skeleton and asks
--     you to fill the body:
--         CREATE OR REPLACE FUNCTION NthHighestSalary(N INT) RETURNS TABLE (Salary INT)
--     Today's T4 trap is waiting: the output column is called Salary and so is the
--     table's column. The obvious body is accepted here; the trouble comes at the call.
--     Expect: CREATE FUNCTION
CREATE OR REPLACE FUNCTION NthHighestSalary(N INT) RETURNS TABLE (Salary INT) AS $$
BEGIN
    RETURN QUERY (SELECT DISTINCT salary
                  FROM lc_employee
                  ORDER BY salary DESC
                  LIMIT 1 OFFSET N - 1);
END;
$$ LANGUAGE plpgsql;
--     FAILS ON PURPOSE.
--     Expect: ERROR: column reference "salary" is ambiguous
SELECT * FROM NthHighestSalary(2);

-- L5  Fix one: give the table a short name and prefix the column (T5). Works for
--     N = 2, but for N = 4 it returns no row, and the site wants a null row (L2).
--     Expect: CREATE FUNCTION
CREATE OR REPLACE FUNCTION NthHighestSalary(N INT) RETURNS TABLE (Salary INT) AS $$
BEGIN
    RETURN QUERY (SELECT DISTINCT e.salary
                  FROM lc_employee e
                  ORDER BY e.salary DESC
                  LIMIT 1 OFFSET N - 1);
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (200)
SELECT * FROM NthHighestSalary(2);
--     Expect: 0 rows
SELECT * FROM NthHighestSalary(4);

-- L6  Fix two: wrap it as in L3. Now every N gives exactly one row. Paste this body
--     into the site's skeleton, with Employee for lc_employee, and 177 is solved.
--     Expect: CREATE FUNCTION
CREATE OR REPLACE FUNCTION NthHighestSalary(N INT) RETURNS TABLE (Salary INT) AS $$
BEGIN
    RETURN QUERY (
        SELECT (SELECT DISTINCT e.salary
                FROM lc_employee e
                ORDER BY e.salary DESC
                LIMIT 1 OFFSET N - 1)
    );
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (300)
SELECT * FROM NthHighestSalary(1);
--     Expect: 1 row (200)
SELECT * FROM NthHighestSalary(2);
--     Expect: 1 row ([null])
SELECT * FROM NthHighestSalary(4);

-- L7  Why DISTINCT matters: add a second person on 200. The third highest DISTINCT
--     salary is still 100; without DISTINCT it would be 200. Then remove the row.
--     Expect: INSERT 0 1
INSERT INTO lc_employee VALUES (4, 200);
--     Expect: 1 row (100)
SELECT * FROM NthHighestSalary(3);
--     Expect: 1 row (200)
SELECT (SELECT e.salary FROM lc_employee e ORDER BY e.salary DESC LIMIT 1 OFFSET 2)
       AS without_distinct;
--     Expect: DELETE 1
DELETE FROM lc_employee WHERE id = 4;

-- L8  LeetCode 1873, Calculate Special Bonus. "The bonus is 100% of the salary if the
--     employee_id is odd AND the name does not start with M; otherwise 0." Order by
--     employee_id. Today's way: the rule as a function with an IF, used on every row.
--     p_id % 2 is what is left when p_id is divided by 2 (class 2); for an odd id
--     that is 1.
--     Expect: CREATE FUNCTION
CREATE FUNCTION special_bonus(p_id INT, p_name VARCHAR, p_salary INT) RETURNS INT AS $$
BEGIN
    IF p_id % 2 = 1 AND p_name NOT LIKE 'M%' THEN
        RETURN p_salary;
    END IF;
    RETURN 0;
END;
$$ LANGUAGE plpgsql;
--     Expect: 5 rows (2 -> 0, 3 -> 0, 7 -> 7400, 8 -> 0, 9 -> 7700)
SELECT employee_id, special_bonus(employee_id, name, salary) AS bonus
FROM lc_employees
ORDER BY employee_id;

-- L9  LeetCode checks one query, not a function, so the submitted answer puts the
--     same rule in a CASE (class 2). Same five rows. A function is what you write
--     when the rule is needed in many places; CASE is what you write for one query.
--     Expect: 5 rows (2 -> 0, 3 -> 0, 7 -> 7400, 8 -> 0, 9 -> 7700)
SELECT employee_id,
       CASE WHEN employee_id % 2 = 1 AND name NOT LIKE 'M%'
            THEN salary ELSE 0 END AS bonus
FROM lc_employees
ORDER BY employee_id;

-- L10 TRY IT YOURSELF: LeetCode 1667, Fix Names in a Table. "Fix the names so that
--     only the first character is uppercase and the rest are lowercase." Order by
--     user_id. Write it as a function first. Pieces you need: LEFT(text, 1) gives the
--     first character, SUBSTRING(text FROM 2) gives the rest, and UPPER / LOWER are
--     from class 2.
--     Expect: CREATE FUNCTION, then 2 rows (Alice, Bob)
CREATE FUNCTION fix_name(p_name VARCHAR) RETURNS VARCHAR AS $$
BEGIN
    RETURN UPPER(LEFT(p_name, 1)) || LOWER(SUBSTRING(p_name FROM 2));
END;
$$ LANGUAGE plpgsql;
SELECT user_id, fix_name(name) AS name FROM lc_users ORDER BY user_id;

-- L11 The submitted answer: the same expression written straight into the query
--     (replace lc_users with Users on the site).
--     Expect: 2 rows (Alice, Bob)
SELECT user_id, UPPER(LEFT(name, 1)) || LOWER(SUBSTRING(name FROM 2)) AS name
FROM lc_users
ORDER BY user_id;

-- L12 EXTRA CHALLENGE: PostgreSQL has a built-in function for exactly this, INITCAP.
--     (It also capitalises after spaces, so 'anna maria' becomes 'Anna Maria', which is
--     more than 1667 asks for; on single-word names the two agree.)
--     Expect: 2 rows (Alice, Bob)
SELECT user_id, INITCAP(name) AS name FROM lc_users ORDER BY user_id;


-- =====================================================================
--  PART Z  |  Final question
-- =====================================================================

-- Z1  Write student_count(course) RETURNS INT, the number of enrollments a course
--     has, and use it to list every course with its count.
--     Expect: CREATE FUNCTION
CREATE FUNCTION student_count(p_course INT) RETURNS INT AS $$
BEGIN
    RETURN (SELECT COUNT(*) FROM enrollments_n WHERE course_id = p_course);
END;
$$ LANGUAGE plpgsql;
--     Expect: 7 rows (Python 2, SQL 4, Java 2, Data Science 3, Machine Learning 1,
--             Cloud Computing 1, MySQL 1)   (Cloud Computing is 1 because of C1)
SELECT course_name, student_count(course_id) AS students
FROM courses_n
ORDER BY course_id;


-- =====================================================================
--  PRACTICE SET  |  15 questions with answers
--  RUN THE SETUP AGAIN FIRST (setup/class11_setup.sql): it removes the
--  functions from class and resets the data, so the answers below match.
--  Cover the answer, write your own, then compare.
--
--  Level 1 - writing a function
--    P1  double_it(n) RETURNS INT: twice the number.               double_it(21) = 42
--    P2  full_greeting(name, city) RETURNS TEXT: 'Anu from Chennai'. Use it on
--        students_n (12 rows). Deepa's greeting is an empty box: why? Fix it.
--    P3  late_fee(amount, days) RETURNS NUMERIC: 0 if paid within 30 days, else 5%
--        of the amount.                                     (10000, 45) = 500.00
--  Level 2 - reading tables
--    P4  payments_count(student) RETURNS INT: how many payments a student made.  (12 rows)
--    P5  course_name_of(course) RETURNS VARCHAR.      course_name_of(102) = SQL; 999 = [null]
--    P6  instructor_of(course) RETURNS VARCHAR, using a join.                    (7 rows)
--    P7  city_fee_total(city) RETURNS INT: the fees of all students in that city.
--                                                     Chennai = 36000; Goa = 0
--  Level 3 - decisions and rows
--    P8  fee_band(fees) RETURNS TEXT: 'High' from 18000, 'Medium' from 12000, else
--        'Low'. Count the students per band.                 (High 2, Low 3, Medium 7)
--    P9  courses_of(roll) RETURNS TABLE (course_id, course_name).   roll 1: 2 rows
--    P10 unpaid_students() RETURNS TABLE (student_id, student_name, due): students
--        who have paid nothing, with the amount due.                      (6 rows)
--  Level 4 - spot the error, and design
--    P11 Spot the error:  SELECT greet(42);
--    P12 Spot the error:  a function whose only RETURN is inside an IF with no ELSE.
--    P13 Spot the error:  CREATE OR REPLACE FUNCTION gst_amount(p_amount NUMERIC)
--        RETURNS TEXT ...   when gst_amount already returns NUMERIC.
--    P14 Spot the error:  RETURNS TABLE (roll_no INT, ...) with a body that says
--        SELECT roll_no ... FROM students_n.
--    P15 View, function or materialized view? (a) The Mumbai students, always Mumbai.
--        (b) The students of whichever city is asked for at the time. (c) 18% of an
--        amount, needed in many reports. (d) A heavy monthly report read by many,
--        yesterday's figures acceptable.
--  LeetCode (optional, on the site, language PostgreSQL)
--    LC1 176 Second Highest Salary: submit L3 with lc_employee -> Employee.
--    LC2 177 Nth Highest Salary: submit L6's body with lc_employee -> Employee.
--    LC3 1667 Fix Names in a Table: submit L11 with lc_users -> Users.
--    LC4 1873 Calculate Special Bonus: submit L9 with lc_employees -> Employees.
--    LC5 184 Department Highest Salary: a query, not a function. Think about which
--        earlier class solves it (class 7: RANK ... PARTITION BY department in a CTE).
-- =====================================================================

-- P1  Expect: CREATE FUNCTION, then 1 row (42)
CREATE FUNCTION double_it(p_n INT) RETURNS INT AS $$
BEGIN
    RETURN p_n * 2;
END;
$$ LANGUAGE plpgsql;
SELECT double_it(21);

-- P2  Expect: CREATE FUNCTION, then 12 rows; Deepa's row is [null], because her city is
--     NULL and text || NULL is NULL (class 2). Fix: COALESCE(p_city, 'an unknown city').
CREATE FUNCTION full_greeting(p_name TEXT, p_city TEXT) RETURNS TEXT AS $$
BEGIN
    RETURN p_name || ' from ' || p_city;
END;
$$ LANGUAGE plpgsql;
SELECT student_name, full_greeting(student_name, city) AS greeting
FROM students_n
ORDER BY roll_no;
--     Expect: CREATE FUNCTION, then 1 row (Deepa from an unknown city)
CREATE OR REPLACE FUNCTION full_greeting(p_name TEXT, p_city TEXT) RETURNS TEXT AS $$
BEGIN
    RETURN p_name || ' from ' || COALESCE(p_city, 'an unknown city');
END;
$$ LANGUAGE plpgsql;
SELECT full_greeting(student_name, city) AS greeting FROM students_n WHERE roll_no = 12;

-- P3  Expect: CREATE FUNCTION, then 1 row (0, 500.00)
CREATE FUNCTION late_fee(p_amount NUMERIC, p_days INT) RETURNS NUMERIC AS $$
BEGIN
    IF p_days > 30 THEN
        RETURN ROUND(p_amount * 0.05, 2);
    END IF;
    RETURN 0;
END;
$$ LANGUAGE plpgsql;
SELECT late_fee(10000, 10) AS on_time, late_fee(10000, 45) AS late;

-- P4  Expect: CREATE FUNCTION, then 12 rows (Anu 2; Rahul, John, Sara, Arjun, Ravi 1;
--     the rest 0)
CREATE FUNCTION payments_count(p_student INT) RETURNS INT AS $$
BEGIN
    RETURN (SELECT COUNT(*) FROM payments WHERE student_id = p_student);
END;
$$ LANGUAGE plpgsql;
SELECT student_name, payments_count(student_id) AS payments
FROM students
ORDER BY student_id;

-- P5  Expect: CREATE FUNCTION, then 1 row (SQL, [null])
CREATE FUNCTION course_name_of(p_course INT) RETURNS VARCHAR AS $$
BEGIN
    RETURN (SELECT course_name FROM courses_n WHERE course_id = p_course);
END;
$$ LANGUAGE plpgsql;
SELECT course_name_of(102) AS known, course_name_of(999) AS unknown;

-- P6  Expect: CREATE FUNCTION, then 7 rows (Python Anita ... MySQL Vikram)
CREATE FUNCTION instructor_of(p_course INT) RETURNS VARCHAR AS $$
BEGIN
    RETURN (SELECT i.instructor_name
            FROM courses_n c
            JOIN instructors_n i ON c.instructor_id = i.instructor_id
            WHERE c.course_id = p_course);
END;
$$ LANGUAGE plpgsql;
SELECT course_name, instructor_of(course_id) AS instructor
FROM courses_n
ORDER BY course_id;

-- P7  Expect: CREATE FUNCTION, then 1 row (36000, 0)
CREATE FUNCTION city_fee_total(p_city TEXT) RETURNS INT AS $$
BEGIN
    RETURN (SELECT COALESCE(SUM(fees), 0) FROM students WHERE city = p_city);
END;
$$ LANGUAGE plpgsql;
SELECT city_fee_total('Chennai') AS chennai, city_fee_total('Goa') AS goa;

-- P8  Expect: CREATE FUNCTION, then 3 rows (High 2, Low 3, Medium 7)
CREATE FUNCTION fee_band(p_fees INT) RETURNS TEXT AS $$
BEGIN
    IF p_fees >= 18000 THEN
        RETURN 'High';
    ELSIF p_fees >= 12000 THEN
        RETURN 'Medium';
    ELSE
        RETURN 'Low';
    END IF;
END;
$$ LANGUAGE plpgsql;
SELECT fee_band(fees) AS band, COUNT(*) AS students
FROM students
GROUP BY fee_band(fees)
ORDER BY band;

-- P9  Expect: CREATE FUNCTION, then 2 rows (101 Python, 102 SQL)
CREATE FUNCTION courses_of(p_roll INT)
RETURNS TABLE (course_id INT, course_name VARCHAR) AS $$
BEGIN
    RETURN QUERY
        SELECT c.course_id, c.course_name
        FROM enrollments_n e
        JOIN courses_n c ON e.course_id = c.course_id
        WHERE e.roll_no = p_roll
        ORDER BY c.course_id;
END;
$$ LANGUAGE plpgsql;
SELECT * FROM courses_of(1);

-- P10 Expect: CREATE FUNCTION, then 6 rows (Priya 15000, Kiran 18000, Meena 14000,
--     Divya 16000, Nisha 11000, Deepa 15000). Every column is written with its
--     table's short name, because student_id is also an output column (see P14).
CREATE FUNCTION unpaid_students()
RETURNS TABLE (student_id INT, student_name VARCHAR, due NUMERIC) AS $$
BEGIN
    RETURN QUERY
        SELECT s.student_id, s.student_name, s.fees - COALESCE(p.paid, 0)
        FROM students s
        LEFT JOIN (SELECT pay.student_id, SUM(pay.amount) AS paid
                   FROM payments pay
                   GROUP BY pay.student_id) p
               ON p.student_id = s.student_id
        WHERE COALESCE(p.paid, 0) = 0
        ORDER BY s.student_id;
END;
$$ LANGUAGE plpgsql;
SELECT * FROM unpaid_students();

-- P11 ERROR: function greet(integer) does not exist. greet takes a TEXT, and 42 is an
--     integer; a function is identified by its name together with its input types.
--     greet('42') would work.

-- P12 It creates without complaint, and fails when called with a value that makes the
--     IF false: ERROR: control reached end of function without RETURN. Every way
--     through the body must end in a RETURN: add an ELSE, or a RETURN after END IF.

-- P13 ERROR: cannot change return type of existing function. OR REPLACE may change
--     what the body does, not what type comes back. DROP FUNCTION gst_amount(NUMERIC)
--     first, then CREATE it with the new RETURNS.

-- P14 Creating it works; calling it gives ERROR: column reference "roll_no" is
--     ambiguous, because roll_no is both a column of students_n and an output column
--     of the function. Write FROM students_n s and s.roll_no, s.student_name.

-- P15 (a) A view: the question never changes, and a view takes no inputs.
--     (b) A function with a parameter, RETURNS TABLE: the city is chosen at call time.
--     (c) A function RETURNS NUMERIC, called inside each report's SELECT.
--     (d) A materialized view, refreshed on a schedule.

-- =====================================================================
--  SQL CLASS 12 (one hour)  |  Every query from the class, in order
--  Topics: stored procedures. CREATE PROCEDURE and CALL; how a procedure
--          differs from yesterday's functions; IN parameters; a money
--          transfer as one call; RAISE EXCEPTION for your own rules; OUT
--          and INOUT parameters; COMMIT inside a procedure. 12-question
--          practice set at the end.
-- =====================================================================
--  HOW TO USE THIS FILE
--  1. Run setup/class12_setup.sql first. It removes every function and
--     procedure written so far, so the names below are free.
--  2. Open this file in the Query Tool (folder icon -> Open File).
--  3. Highlight ONE statement and press F5. A CREATE PROCEDURE is ONE
--     statement: highlight from CREATE down to  $$ LANGUAGE plpgsql;
--  4. Compare your result with the "Expect" line written above it.
--
--  A procedure is run with CALL, and its messages (RAISE NOTICE) appear
--  in the MESSAGES tab. When a procedure has an OUT parameter, CALL also
--  shows one row in Data Output.
--
--  Do not run the whole file at once. Several statements FAIL ON PURPOSE,
--  and the first failure cancels everything else in the run.
--  If you see "current transaction is aborted": run  ROLLBACK;  and go on.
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

-- 0.2  The accounts are back to their starting balances, and no functions or
--      procedures exist yet.
--      Expect: 1 row (88000.00, 0)
SELECT (SELECT SUM(balance) FROM accounts) AS accounts_total,
       (SELECT COUNT(*) FROM information_schema.routines
        WHERE routine_schema = 'public')   AS routines;


-- =====================================================================
--  PART P  |  A procedure: a job with a name
--  Yesterday a FUNCTION worked out an answer and handed it back, and it
--  was used inside a SELECT. A PROCEDURE does a job: it changes data,
--  prints messages, runs several steps. It hands nothing back, so there
--  is no RETURNS, and it is not used inside a SELECT: it is run on its
--  own with CALL. Everything else looks the same: the name, the inputs
--  in brackets, $$ ... $$, BEGIN ... END, LANGUAGE plpgsql.
-- =====================================================================

-- P1  The smallest procedure that runs: no inputs, one message. It reuses the name
--     of class 11's first function, which the setup has cleared away.
--     Expect: CREATE PROCEDURE
CREATE PROCEDURE say_hello() AS $$
BEGIN
    RAISE NOTICE 'Hello from a procedure';
END;
$$ LANGUAGE plpgsql;

-- P2  Run it with CALL. Messages tab: the NOTICE, then CALL. Data Output: nothing,
--     because a procedure hands nothing back.
--     Expect: NOTICE: Hello from a procedure, then CALL
CALL say_hello();

-- P3  FAILS ON PURPOSE. A procedure is not a function: it cannot sit inside a
--     SELECT, and the database says so.
--     Expect: ERROR: say_hello() is a procedure
--             HINT: To call a procedure, use CALL.
SELECT say_hello();

-- P4  Upgrade: one input. Parameters are declared exactly as in a function. The %
--     in the message is a placeholder; the value after the comma goes in its place.
--     Expect: CREATE PROCEDURE
CREATE PROCEDURE greet(p_name TEXT) AS $$
BEGIN
    RAISE NOTICE 'Hello, %!', p_name;
END;
$$ LANGUAGE plpgsql;
--     Expect: NOTICE: Hello, Anu!, then CALL
CALL greet('Anu');

-- P5  FAILS ON PURPOSE. A procedure has no RETURNS: writing one is a syntax error.
--     Expect: ERROR: syntax error at or near "INT"
CREATE PROCEDURE bad_idea() RETURNS INT AS $$
BEGIN
    RETURN 1;
END;
$$ LANGUAGE plpgsql;

-- P6  Where the database lists them: the same register as yesterday, with a column
--     that says which kind each one is. (pgAdmin: Schemas -> public -> Procedures,
--     after a right-click -> Refresh. Functions have their own folder.)
--     Expect: 2 rows (greet PROCEDURE, say_hello PROCEDURE)
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_schema = 'public'
ORDER BY routine_name;

-- P7  Removing one: DROP PROCEDURE, with the input types, as for a function.
--     Expect: DROP PROCEDURE
DROP PROCEDURE greet(TEXT);
--     FAILS ON PURPOSE: gone.
--     Expect: ERROR: procedure greet(unknown) does not exist
CALL greet('Anu');


-- =====================================================================
--  PART T  |  The transfer as one call
--  Class 8's transfer took four typed statements and a careful look at
--  the total between them. Written once as a procedure it shrinks to
--  CALL transfer_money(...), and the steps cannot be typed in the wrong
--  order. The CALL itself is the transaction: should any statement inside
--  fail, the database undoes the whole procedure's work.
-- =====================================================================

-- T1  Start from what you know: the two UPDATEs of class 8, inside a procedure
--     with three inputs. Money out of p_from, money in to p_to.
--     Expect: CREATE PROCEDURE
CREATE PROCEDURE transfer_money(p_from TEXT, p_to TEXT, p_amount NUMERIC) AS $$
BEGIN
    UPDATE accounts SET balance = balance - p_amount WHERE holder = p_from;
    UPDATE accounts SET balance = balance + p_amount WHERE holder = p_to;
END;
$$ LANGUAGE plpgsql;
--     5000 from Arjun to Priya, in one line.
--     Expect: CALL
CALL transfer_money('Arjun', 'Priya', 5000);
--     Expect: 3 rows (Arjun 25000.00, Priya 13000.00, Institute 50000.00; total 88000.00)
SELECT holder, balance, SUM(balance) OVER () AS total FROM accounts ORDER BY account_id;

-- T2  FAILS ON PURPOSE. Priya sends 100000 she does not have. The table's own rule,
--     CHECK (balance >= 0), stops the first UPDATE, and the error comes out of CALL.
--     The CONTEXT lines say which statement inside the procedure it was.
--     Expect: ERROR: new row for relation "accounts" violates check constraint
--             "accounts_balance_check"
CALL transfer_money('Priya', 'Institute', 100000);
--     Nothing changed.
--     Expect: 3 rows (Arjun 25000.00, Priya 13000.00, Institute 50000.00; total 88000.00)
SELECT holder, balance, SUM(balance) OVER () AS total FROM accounts ORDER BY account_id;

-- T3  The silent mistake. Arjun sends 1000 to 'Nobody'. There is no such account, so
--     the second UPDATE matches no row, and matching no row is NOT an error. The CALL
--     succeeds and 1000 has left the table.
--     Expect: CALL
CALL transfer_money('Arjun', 'Nobody', 1000);
--     Expect: 3 rows (Arjun 24000.00, Priya 13000.00, Institute 50000.00; total 87000.00)
SELECT holder, balance, SUM(balance) OVER () AS total FROM accounts ORDER BY account_id;

-- T4  Upgrade: the procedure checks before it acts. RAISE EXCEPTION stops the
--     procedure with an error message YOU wrote; the % placeholders are filled from
--     the values after the comma. All checks come before the UPDATEs, so a failed
--     check changes nothing. CREATE OR REPLACE swaps in the new body.
--     Expect: CREATE PROCEDURE
CREATE OR REPLACE PROCEDURE transfer_money(p_from TEXT, p_to TEXT, p_amount NUMERIC) AS $$
DECLARE
    v_balance NUMERIC;
BEGIN
    SELECT balance INTO v_balance FROM accounts WHERE holder = p_from;
    IF v_balance IS NULL THEN
        RAISE EXCEPTION 'No account called %', p_from;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM accounts WHERE holder = p_to) THEN
        RAISE EXCEPTION 'No account called %', p_to;
    END IF;
    IF v_balance < p_amount THEN
        RAISE EXCEPTION '% has only %, cannot send %', p_from, v_balance, p_amount;
    END IF;
    UPDATE accounts SET balance = balance - p_amount WHERE holder = p_from;
    UPDATE accounts SET balance = balance + p_amount WHERE holder = p_to;
END;
$$ LANGUAGE plpgsql;
--     FAILS ON PURPOSE, now with a message in plain words.
--     Expect: ERROR: No account called Nobody
CALL transfer_money('Arjun', 'Nobody', 1000);
--     FAILS ON PURPOSE. Our check fires before the table's rule would.
--     Expect: ERROR: Priya has only 13000.00, cannot send 100000
CALL transfer_money('Priya', 'Institute', 100000);
--     A good transfer still works.
--     Expect: CALL
CALL transfer_money('Priya', 'Arjun', 1000);
--     Expect: 3 rows (Arjun 25000.00, Priya 12000.00, Institute 50000.00; total 87000.00)
SELECT holder, balance, SUM(balance) OVER () AS total FROM accounts ORDER BY account_id;

-- T5  The 1000 that vanished in T3 is put back by hand, so the next parts start from
--     round numbers. (A real bank would be having a very bad day: this is why T4's
--     checks exist.)
--     Expect: UPDATE 3
UPDATE accounts
SET balance = CASE holder WHEN 'Arjun' THEN 30000
                          WHEN 'Priya' THEN 8000
                          ELSE 50000 END;


-- =====================================================================
--  PART O  |  OUT and INOUT parameters: a procedure that reports back
--  A procedure has no RETURN value, but it can fill in an OUT parameter:
--  a slot the caller sees after the CALL. CALL then shows one row in
--  Data Output with the OUT values. When calling from SQL, something has
--  to stand in the OUT position; by convention that is NULL.
--  An INOUT slot is filled by the caller AND rewritten by the procedure.
-- =====================================================================

-- O1  enrol_student with an OUT message. The INSERT either works, or one of two
--     rules stops it (class 9's error names); each road fills p_result.
--     Expect: CREATE PROCEDURE
CREATE PROCEDURE enrol_student(p_roll INT, p_course INT, OUT p_result TEXT) AS $$
BEGIN
    INSERT INTO enrollments_n VALUES (p_roll, p_course);
    p_result := 'Enrolled';
EXCEPTION
    WHEN unique_violation THEN
        p_result := 'Already enrolled';
    WHEN foreign_key_violation THEN
        p_result := 'No such student or course';
END;
$$ LANGUAGE plpgsql;
--     Deepa joins Cloud Computing. The NULL is the placeholder for the OUT slot.
--     Expect: 1 row (p_result: Enrolled)
CALL enrol_student(12, 106, NULL);
--     The same pair again.
--     Expect: 1 row (Already enrolled)
CALL enrol_student(12, 106, NULL);
--     Student 99 does not exist.
--     Expect: 1 row (No such student or course)
CALL enrol_student(99, 101, NULL);
--     Only the first call wrote a row.
--     Expect: 1 row (12, 106)
SELECT * FROM enrollments_n WHERE roll_no = 12;

-- O2  FAILS ON PURPOSE. Leave the placeholder out and the database looks for a
--     procedure with two inputs, which does not exist.
--     Expect: ERROR: procedure enrol_student(integer, integer) does not exist
CALL enrol_student(12, 106);

-- O3  INOUT: the value goes in through the slot and comes back out of it changed.
--     Expect: CREATE PROCEDURE
CREATE PROCEDURE double_it(INOUT p_n INT) AS $$
BEGIN
    p_n := p_n * 2;
END;
$$ LANGUAGE plpgsql;
--     Expect: 1 row (p_n: 42)
CALL double_it(21);

-- O4  TRY IT YOURSELF: raise_fees(city, amount) increases the fees of all students of
--     one city by the given amount. Try Chennai with 500, check the three rows, then
--     use -500 to undo it.
--     Expect: CREATE PROCEDURE, then CALL, then 3 rows (Anu 12500, John 10500, Meena 14500)
CREATE PROCEDURE raise_fees(p_city TEXT, p_amount INT) AS $$
BEGIN
    UPDATE students SET fees = fees + p_amount WHERE city = p_city;
END;
$$ LANGUAGE plpgsql;
CALL raise_fees('Chennai', 500);
SELECT student_name, fees FROM students WHERE city = 'Chennai' ORDER BY student_id;
--     Expect: CALL, then 3 rows (12000, 10000, 14000)
CALL raise_fees('Chennai', -500);
SELECT student_name, fees FROM students WHERE city = 'Chennai' ORDER BY student_id;

-- O5  EXTRA CHALLENGE: a city with no students should be an error, not a silent
--     nothing (T3's lesson). Right after an UPDATE or DELETE, the variable FOUND says
--     whether any row was touched; IF NOT FOUND is the test for "none".
--     Expect: CREATE PROCEDURE
CREATE OR REPLACE PROCEDURE raise_fees(p_city TEXT, p_amount INT) AS $$
BEGIN
    UPDATE students SET fees = fees + p_amount WHERE city = p_city;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No students in %', p_city;
    END IF;
END;
$$ LANGUAGE plpgsql;
--     FAILS ON PURPOSE.
--     Expect: ERROR: No students in Goa
CALL raise_fees('Goa', 500);


-- =====================================================================
--  PART C  |  The one thing a function cannot do: COMMIT inside
--  A function runs inside the caller's transaction and may not end it
--  (class 11, C2). A procedure called on its own may COMMIT or ROLLBACK
--  in the middle of its work: each finished part is saved before the
--  next part starts. This is what long overnight jobs are built from.
-- =====================================================================

-- C1  Two steps: the first is committed, the second is rolled back, both inside the
--     procedure. Arjun keeps his 1000; Priya's never happened.
--     Expect: CREATE PROCEDURE
CREATE PROCEDURE two_steps() AS $$
BEGIN
    UPDATE accounts SET balance = balance + 1000 WHERE holder = 'Arjun';
    COMMIT;
    UPDATE accounts SET balance = balance + 1000 WHERE holder = 'Priya';
    ROLLBACK;
END;
$$ LANGUAGE plpgsql;
--     Expect: CALL
CALL two_steps();
--     Expect: 3 rows (Arjun 31000.00, Priya 8000.00, Institute 50000.00; total 89000.00)
SELECT holder, balance, SUM(balance) OVER () AS total FROM accounts ORDER BY account_id;

-- C2  If the CALLER has already opened a transaction, the procedure may not end it:
--     the COMMIT inside is refused. Run the three statements one at a time.
BEGIN;
--     FAILS ON PURPOSE.
--     Expect: ERROR: invalid transaction termination
CALL two_steps();
ROLLBACK;

-- C3  The same COMMIT inside a FUNCTION is always refused, however it is called: a
--     function can never end a transaction. This is the clearest line between the two.
--     Expect: CREATE FUNCTION
CREATE FUNCTION function_commit() RETURNS TEXT AS $$
BEGIN
    UPDATE accounts SET balance = balance + 1 WHERE holder = 'Arjun';
    COMMIT;
    RETURN 'done';
END;
$$ LANGUAGE plpgsql;
--     FAILS ON PURPOSE.
--     Expect: ERROR: invalid transaction termination
SELECT function_commit();

-- C4  Put Arjun back to 30000.
--     Expect: UPDATE 1
UPDATE accounts SET balance = 30000 WHERE holder = 'Arjun';


-- =====================================================================
--  PRACTICE SET  |  12 questions with answers
--  RUN THE SETUP AGAIN FIRST (setup/class12_setup.sql): it removes every
--  function and procedure and resets the data, so the answers match.
--  Cover the answer, write your own, then compare.
--
--  Level 1 - writing and calling
--    P1  show_date(): prints "Today is " and today's date.
--    P2  add_course(id, name, instructor_id): adds a row to courses_n. Add 108 Excel
--        taught by Anita (1); count the courses.                              (8)
--    P3  drop_enrolment(roll, course): deletes the pair; if there was no such pair,
--        RAISE EXCEPTION with a message. Remove Anu (1) from SQL (102); then call it
--        again.                                           (1 course left; then an error)
--  Level 2 - OUT and INOUT
--    P4  count_students(city, OUT count): how many students in that city.
--                                                     Chennai 3; Goa 0
--    P5  add_tax(INOUT amount): replace the amount with the amount plus 18%.
--                                                     1000 -> 1180.00
--  Level 3 - rules inside a procedure
--    P6  withdraw(holder, amount): take money out of one account; RAISE EXCEPTION if
--        the account does not exist or has too little. Priya 100000 (error); Priya
--        500 (works).                                                (Priya 7500.00)
--    P7  raise_fees for Mumbai by 1000; check (Sara 13000, Ravi 12000, Nisha 12000);
--        then -1000.
--  Level 4 - spot the error, and design (no query needed)
--    P8  Spot the error:  SELECT transfer_money('Arjun', 'Priya', 100);
--    P9  Spot the error:  CREATE PROCEDURE total_fees() RETURNS INT AS $$ ...
--    P10 Spot the error:  CALL count_students('Chennai');
--    P11 Spot the error:  BEGIN;  CALL two_steps();
--    P12 Function or procedure? (a) 18% tax on an amount, used in many reports.
--        (b) Move money between two accounts. (c) The students of a given city, as
--        rows. (d) A nightly job that archives old payments and saves its progress
--        every 1000 rows.
-- =====================================================================

-- P1  Expect: CREATE PROCEDURE, then NOTICE: Today is <today's date>, then CALL
CREATE PROCEDURE show_date() AS $$
BEGIN
    RAISE NOTICE 'Today is %', CURRENT_DATE;
END;
$$ LANGUAGE plpgsql;
CALL show_date();

-- P2  Expect: CREATE PROCEDURE, CALL, then 1 row (8)
CREATE PROCEDURE add_course(p_id INT, p_name VARCHAR, p_instructor INT) AS $$
BEGIN
    INSERT INTO courses_n VALUES (p_id, p_name, p_instructor);
END;
$$ LANGUAGE plpgsql;
CALL add_course(108, 'Excel', 1);
SELECT COUNT(*) AS courses FROM courses_n;

-- P3  Expect: CREATE PROCEDURE
CREATE PROCEDURE drop_enrolment(p_roll INT, p_course INT) AS $$
BEGIN
    DELETE FROM enrollments_n WHERE roll_no = p_roll AND course_id = p_course;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Student % is not enrolled in course %', p_roll, p_course;
    END IF;
END;
$$ LANGUAGE plpgsql;
--     Expect: CALL
CALL drop_enrolment(1, 102);
--     Expect: 1 row (1)
SELECT COUNT(*) AS anu_courses FROM enrollments_n WHERE roll_no = 1;
--     FAILS ON PURPOSE: the pair is gone.
--     Expect: ERROR: Student 1 is not enrolled in course 102
CALL drop_enrolment(1, 102);

-- P4  Expect: CREATE PROCEDURE, then 1 row (3), then 1 row (0)
CREATE PROCEDURE count_students(p_city TEXT, OUT p_count INT) AS $$
BEGIN
    SELECT COUNT(*) INTO p_count FROM students WHERE city = p_city;
END;
$$ LANGUAGE plpgsql;
CALL count_students('Chennai', NULL);
CALL count_students('Goa', NULL);

-- P5  Expect: CREATE PROCEDURE, then 1 row (1180.00)
CREATE PROCEDURE add_tax(INOUT p_amount NUMERIC) AS $$
BEGIN
    p_amount := ROUND(p_amount * 1.18, 2);
END;
$$ LANGUAGE plpgsql;
CALL add_tax(1000);

-- P6  Expect: CREATE PROCEDURE
CREATE PROCEDURE withdraw(p_holder TEXT, p_amount NUMERIC) AS $$
DECLARE
    v_balance NUMERIC;
BEGIN
    SELECT balance INTO v_balance FROM accounts WHERE holder = p_holder;
    IF v_balance IS NULL THEN
        RAISE EXCEPTION 'No account called %', p_holder;
    END IF;
    IF v_balance < p_amount THEN
        RAISE EXCEPTION '% has only %, cannot withdraw %', p_holder, v_balance, p_amount;
    END IF;
    UPDATE accounts SET balance = balance - p_amount WHERE holder = p_holder;
END;
$$ LANGUAGE plpgsql;
--     FAILS ON PURPOSE.
--     Expect: ERROR: Priya has only 8000.00, cannot withdraw 100000
CALL withdraw('Priya', 100000);
--     Expect: CALL
CALL withdraw('Priya', 500);
--     Expect: 1 row (Priya 7500.00)
SELECT holder, balance FROM accounts WHERE holder = 'Priya';

-- P7  Expect: CREATE PROCEDURE, CALL, 3 rows (Sara 13000, Ravi 12000, Nisha 12000), CALL
CREATE PROCEDURE raise_fees(p_city TEXT, p_amount INT) AS $$
BEGIN
    UPDATE students SET fees = fees + p_amount WHERE city = p_city;
END;
$$ LANGUAGE plpgsql;
CALL raise_fees('Mumbai', 1000);
SELECT student_name, fees FROM students WHERE city = 'Mumbai' ORDER BY student_id;
CALL raise_fees('Mumbai', -1000);

-- P8  ERROR: transfer_money(unknown, unknown, integer) is a procedure. HINT: To call a
--     procedure, use CALL. A procedure cannot sit inside a SELECT; write
--     CALL transfer_money('Arjun', 'Priya', 100);

-- P9  ERROR: syntax error at or near "INT". A procedure has no RETURNS clause; it hands
--     nothing back. To hand a total back, write a FUNCTION (class 11), or give the
--     procedure an OUT parameter.

-- P10 ERROR: procedure count_students(unknown) does not exist. The OUT slot still needs
--     a placeholder in the call: CALL count_students('Chennai', NULL);

-- P11 ERROR: invalid transaction termination. The caller opened a transaction with
--     BEGIN, so the procedure is not allowed to COMMIT inside it. Run ROLLBACK, then
--     CALL two_steps(); on its own.

-- P12 (a) Function: it gives a value back and belongs inside a SELECT.
--     (b) Procedure: it does a job, changes two rows, hands nothing back.
--     (c) Function with RETURNS TABLE, read in FROM (or a view if the city is fixed).
--     (d) Procedure: a job that must COMMIT part-way through; only a procedure can.

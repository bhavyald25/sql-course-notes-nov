-- =====================================================================
--  SQL CLASS 7  |  Conditional Logic & Derived Columns
--  The statements from class, in order, each with what to expect.
--  Curriculum class 7: columns that exist only in the answer. A
--  calculation, a label picked by CASE, a stand-in for an empty cell
--  from COALESCE, and text built out of pieces.
-- =====================================================================
--  HOW TO USE THIS FILE
--  1. Run class7_setup.sql first (students: 12 rows, courses: 5 rows,
--     enrollments: 5 rows). The tables are those of classes 5 and 6.
--  2. Open this file in the Query Tool (folder icon -> Open File).
--  3. Select ONE statement with the mouse and press F5.
--  4. Compare what you see with the "Expect" line above it.
--
--  NOTHING IN THIS FILE CHANGES A TABLE. Every statement is a SELECT.
--  The new columns appear in the answer and are stored nowhere, so
--  you can run the statements in any order and as often as you like.
--
--  PART A completes class 6: one statement that has every part.
--
--  TWO STATEMENTS IN PARTS A TO F ARE MEANT TO FAIL: B2 and D2. Each
--  is a natural first attempt, and the statement after it shows the
--  way that works.
--
--  TWO STATEMENTS ARE MARKED TRAP: C2 and E5. They run without any
--  error, and one line of the answer is not what was wanted. The
--  statement after each of them puts it right.
--
--  A statement written on several lines is selected whole, from
--  SELECT down to its semicolon, before F5.
--
--  SHORT ON TIME? The core is Parts A to F. Part O is optional. After
--  it come the answers to the practice tasks in the notes.
-- =====================================================================


-- =====================================================================
-- PART A | The whole statement (carried over from class 6)
-- =====================================================================

-- A1  Every part of a SELECT in one statement, one part on each line.
--     In words: of the students who passed, count them city by city
--     and work out each city's average; keep the cities that have at
--     least two of them; show the highest average first.
--     Expect: 2 rows, 3 columns (Chennai 4 and 78.75, then Mumbai 2 and
--     70.50)
SELECT city, COUNT(*) AS student_count, ROUND(AVG(marks), 2) AS average
FROM students
WHERE marks >= 50
GROUP BY city
HAVING COUNT(*) >= 2
ORDER BY average DESC;

-- A2  TRY IT YOURSELF: the top line of A1 and nothing more. The
--     statement grows by a single line at the bottom.
--     Expect: 1 row, 3 columns (Chennai, 4 and 78.75)
SELECT city, COUNT(*) AS student_count, ROUND(AVG(marks), 2) AS average
FROM students
WHERE marks >= 50
GROUP BY city
HAVING COUNT(*) >= 2
ORDER BY average DESC
LIMIT 1;


-- =====================================================================
-- PART B | A calculation as a column
-- =====================================================================

-- B1  Start from what you know: arithmetic in the SELECT list, as
--     with age + 1 in class 2. Here every student gets 5 grace marks.
--     The third column is worked out for the answer. The table keeps
--     the old marks. Kavya's cell stays empty: nothing plus 5 is
--     still nothing.
--     Expect: 12 rows, 3 columns (Anu 82 and 87, John 45 and 50, Nisha
--     49 and 54, Kavya empty twice)
SELECT student_name, marks, marks + 5 AS with_grace FROM students;

-- B2  MEANT TO FAIL. Who reaches 50 with the grace marks? The new
--     column has a name, so the name is tried in WHERE. But WHERE
--     does its work before the SELECT line, and at that moment the
--     name has not been made yet.
--     Expect: ERROR: column "with_grace" does not exist
SELECT student_name, marks, marks + 5 AS with_grace FROM students
WHERE with_grace >= 50;

-- B3  The way that works: write the calculation itself in WHERE.
--     ORDER BY comes last of all and may use the name. John (50) and
--     Nisha (54) are in the answer now. Ravi (40) is not, and neither
--     is Kavya.
--     Expect: 10 rows, 3 columns (Meena 96 first, John 50 last)
SELECT student_name, marks, marks + 5 AS with_grace FROM students
WHERE marks + 5 >= 50
ORDER BY with_grace DESC;

-- B4  A calculation may use two columns of the same row: what a
--     course brings in when every seat is sold.
--     Expect: 5 rows, 4 columns (112500.00, 180015.00, 159999.60,
--     37500.00 and 104000.00)
SELECT course_name, seats, fee, seats * fee AS full_house FROM courses;

-- B5  The signs for arithmetic are + - * / and %. A whole number
--     divided by a whole number stays whole (class 3), % gives what
--     is left over, and a decimal point in either number gives the
--     exact result. No table is needed for a calculation like this.
--     Expect: 1 row, 4 columns (3, 1, 3.5000000000000000 and 4)
SELECT 7 / 2 AS whole, 7 % 2 AS left_over, 7 / 2.0 AS exact,
       ROUND(7 / 2.0) AS rounded;

-- B6  TRY IT YOURSELF: for every course, the GST of 18 percent on the
--     fee, and the fee with GST added, both with two decimals.
--     Expect: 5 rows, 4 columns (gst 810.00, 1080.09, 720.00, 450.00 and
--     936.00; with gst 5310.00, 7080.59, 4719.99, 2950.00 and 6136.00)
SELECT course_name, fee, ROUND(fee * 0.18, 2) AS gst,
       ROUND(fee * 1.18, 2) AS fee_with_gst
FROM courses;


-- =====================================================================
-- PART C | CASE: a label that depends on a test
-- =====================================================================

-- C1  CASE makes a column whose value is chosen row by row. WHEN
--     holds a test, THEN the value to show if the test is true, and
--     END closes the CASE. Students with 50 or more get the word
--     Pass. For the four others no test is true, and their cell is
--     left empty.
--     Expect: 12 rows, 3 columns (Pass 8 times; empty for John, Ravi,
--     Kavya and Nisha)
SELECT student_name, marks,
       CASE WHEN marks >= 50 THEN 'Pass' END AS result
FROM students;

-- C2  TRAP. Upgrade: ELSE supplies a value for every row in which no
--     test was true. The answer has four lines with Fail. Only three
--     students scored less than 50. The fourth line is Kavya's. Her
--     marks are missing, and ELSE takes her in with the rest.
--     Expect: 12 rows, 3 columns (Pass 8 times, Fail 4 times: John,
--     Ravi, Kavya and Nisha)
SELECT student_name, marks,
       CASE WHEN marks >= 50 THEN 'Pass' ELSE 'Fail' END AS result
FROM students;

-- C3  Put right: a second WHEN says exactly who failed. ELSE is now
--     left with the one row whose marks are empty. The tests are
--     tried from the top, and the first one that is true decides.
--     Expect: 12 rows, 3 columns (Pass 8 times, Fail 3 times, Not taken
--     once: Kavya)
SELECT student_name, marks,
       CASE WHEN marks >= 50 THEN 'Pass'
            WHEN marks < 50 THEN 'Fail'
            ELSE 'Not taken'
       END AS result
FROM students;

-- C4  More tests, more labels: grades. Meena's 91 also passes the
--     second and the third test, but CASE stops at the first test
--     that is true, so she gets an A and nothing else. The ORDER BY
--     of class 5 puts the grades together.
--     Expect: 12 rows, 3 columns (A 3 times, B 4 times, C once, Fail
--     3 times, Not taken once)
SELECT student_name, marks,
       CASE WHEN marks >= 80 THEN 'A'
            WHEN marks >= 60 THEN 'B'
            WHEN marks >= 50 THEN 'C'
            WHEN marks < 50 THEN 'Fail'
            ELSE 'Not taken'
       END AS grade
FROM students
ORDER BY marks DESC NULLS LAST;

-- C5  TRY IT YOURSELF: label every course. A fee of 5000 or more is
--     Premium, anything below it is Standard.
--     Expect: 5 rows, 3 columns (Premium: Python and Tableau; Standard:
--     Databases, Statistics and Excel)
SELECT course_name, fee,
       CASE WHEN fee >= 5000 THEN 'Premium' ELSE 'Standard' END AS band
FROM courses;


-- =====================================================================
-- PART D | COALESCE: a value in place of an empty cell
-- =====================================================================

-- D1  COALESCE takes a list of values and returns the first one that
--     is not empty. For eleven students that is their marks. For
--     Kavya the marks are empty, so the 0 is shown.
--     Expect: 12 rows, 3 columns (Kavya: empty, then 0; in every other
--     row the same number twice)
SELECT student_name, marks, COALESCE(marks, 0) AS marks_or_zero
FROM students;

-- D2  MEANT TO FAIL. A 0 looks like a score. Words would be more
--     honest, so words are tried. But a column has one type (class
--     3): marks holds whole numbers, and 'Not taken' is not one.
--     Expect: ERROR: invalid input syntax for type integer: "Not taken"
SELECT student_name, COALESCE(marks, 'Not taken') AS marks_shown
FROM students;

-- D3  The way that works: turn the marks into text first, with the
--     cast of class 3. Now both values in the brackets are text.
--     Expect: 12 rows, 2 columns (Kavya: Not taken)
SELECT student_name, COALESCE(marks::TEXT, 'Not taken') AS marks_shown
FROM students;

-- D4  The empty average of class 6. Pune's only student has no
--     marks, so Pune has no average. COALESCE gives that line a
--     wording of its own.
--     Expect: 5 rows, 2 columns (Bangalore 46.50, Chennai 78.75, Delhi
--     66.50, Mumbai 63.33, Pune no marks yet)
SELECT city,
       COALESCE(ROUND(AVG(marks), 2)::TEXT, 'no marks yet') AS average
FROM students
GROUP BY city
ORDER BY city;

-- D5  Careful with COALESCE inside a calculation. AVG leaves an
--     empty cell out and divides 731 by 11. With COALESCE(marks, 0)
--     the empty cell becomes a real 0, and AVG divides by 12.
--     Expect: 1 row, 2 columns (66.45 and 60.92)
SELECT ROUND(AVG(marks), 2) AS average,
       ROUND(AVG(COALESCE(marks, 0)), 2) AS average_with_zero
FROM students;


-- =====================================================================
-- PART E | Text put together from pieces
-- =====================================================================

-- E1  Start from what you know: || joins pieces of text (class 2).
--     A piece is a column or a quoted text, brackets and spaces
--     included.
--     Expect: 12 rows, 1 column (Anu (Chennai), Rahul (Mumbai), ...)
SELECT student_name || ' (' || city || ')' AS label FROM students;

-- E2  UPPER shows a text entirely in capitals, LOWER entirely in
--     lower case. The stored names and cities stay as they are.
--     Expect: 12 rows, 3 columns (Anu, ANU and chennai in the first)
SELECT student_name, UPPER(student_name) AS capitals,
       LOWER(city) AS small_letters
FROM students;

-- E3  LEFT keeps the beginning of a text, as many letters as the
--     number after the comma says. LENGTH, known from class 3,
--     gives the size of a text.
--     Expect: 12 rows, 3 columns (Anu: A and 3; Vikram: V and 6)
SELECT student_name, LEFT(student_name, 1) AS initial,
       LENGTH(student_name) AS letters
FROM students;

-- E4  Functions and || in one column: a code for every student. Read
--     it from the inside: three letters of the city, in capitals,
--     then a dash, then the id.
--     Expect: 12 rows, 3 columns (CHE-1, MUM-2, CHE-3, DEL-4, MUM-5,
--     BAN-6, DEL-7, BAN-8, PUN-9, CHE-10, CHE-11, MUM-12)
SELECT student_name, city,
       UPPER(LEFT(city, 3)) || '-' || student_id AS student_code
FROM students;

-- E5  TRAP. A name, a colon and the marks in one line. Eleven lines
--     are fine. The ninth is empty: Kavya's name has vanished along
--     with her marks. An empty piece makes the whole text empty.
--     Expect: 12 rows, 1 column (Anu: 82 ... Nisha: 49; line 9 is
--     empty)
SELECT student_name || ': ' || marks AS line FROM students;

-- E6  Put right with COALESCE from Part D, so that no piece is
--     empty.
--     Expect: 12 rows, 1 column (line 9 is now Kavya: not taken)
SELECT student_name || ': ' || COALESCE(marks::TEXT, 'not taken') AS line
FROM students;


-- =====================================================================
-- PART F | Everything in one answer
-- =====================================================================

-- F1  A result list with three worked-out columns: the name in
--     capitals (Part E), the marks with AB for a student who was
--     absent (Part D), and the result in words (Part C).
--     Expect: 12 rows, 3 columns (ANU, 82, Pass first; KAVYA, AB, Not
--     taken fifth; VIKRAM, 63, Pass last)
SELECT UPPER(student_name) AS student,
       COALESCE(marks::TEXT, 'AB') AS marks_shown,
       CASE WHEN marks >= 50 THEN 'Pass'
            WHEN marks < 50 THEN 'Fail'
            ELSE 'Not taken'
       END AS result
FROM students
ORDER BY student_name;


-- =====================================================================
-- PART O | OPTIONAL — only if you have time
-- =====================================================================

-- O1  CASE meets GROUP BY (class 6): how many students carry each
--     label. PostgreSQL accepts the name of the new column after
--     GROUP BY.
--     Expect: 3 rows, 2 columns (Pass 8, Fail 3, Not taken 1, in any
--     order)
SELECT CASE WHEN marks >= 50 THEN 'Pass'
            WHEN marks < 50 THEN 'Fail'
            ELSE 'Not taken'
       END AS result,
       COUNT(*) AS student_count
FROM students
GROUP BY result;

-- O2  A CASE inside COUNT. COUNT skips empty values (class 6), and a
--     CASE without ELSE is empty whenever its test is not true. So
--     each COUNT counts just the rows that pass its own test.
--     Expect: 5 rows, 3 columns (Bangalore 1 and 1, Chennai 4 and 0,
--     Delhi 1 and 1, Mumbai 2 and 1, Pune 0 and 0)
SELECT city,
       COUNT(CASE WHEN marks >= 50 THEN 1 END) AS passed,
       COUNT(CASE WHEN marks < 50 THEN 1 END) AS failed
FROM students
GROUP BY city
ORDER BY city;

-- O3  TRAP. The tests of C4 in the wrong order. Everyone with 50 or
--     more stops at the first test, so nobody gets an A or a B.
--     Expect: 12 rows, 3 columns (C 8 times, Fail 4 times)
SELECT student_name, marks,
       CASE WHEN marks >= 50 THEN 'C'
            WHEN marks >= 60 THEN 'B'
            WHEN marks >= 80 THEN 'A'
            ELSE 'Fail'
       END AS grade
FROM students;

-- O4  A shorter form for comparing one column with fixed values: the
--     column is named once, straight after CASE.
--     Expect: 12 rows, 3 columns (South 6 times, West 4 times, North
--     twice)
SELECT student_name, city,
       CASE city WHEN 'Chennai' THEN 'South'
                 WHEN 'Bangalore' THEN 'South'
                 WHEN 'Delhi' THEN 'North'
                 ELSE 'West'
       END AS zone
FROM students;

-- O5  Four more functions for numbers: CEIL rounds up, FLOOR rounds
--     down, ABS drops a minus sign, POWER multiplies a number by
--     itself.
--     Expect: 1 row, 4 columns (4, 3, 7 and 1024)
SELECT CEIL(7 / 2.0) AS up, FLOOR(7 / 2.0) AS down,
       ABS(3 - 10) AS distance, POWER(2, 10) AS two_to_ten;

-- O6  CONCAT joins text like ||, with one difference: it treats an
--     empty piece as nothing and carries on. Compare line 9 with E5.
--     Expect: 12 rows, 1 column (line 9 is Kavya: with nothing after
--     the colon)
SELECT CONCAT(student_name, ': ', marks) AS line FROM students;


-- =====================================================================
-- PRACTICE | Answers for the task list at the end of the notes
-- =====================================================================
-- Try each task yourself before you read its answer here.
-- Tasks 1, 2 and 14 need no query; their answers are in the notes.

-- P3  Expect: 4 rows, 3 columns (Chennai 2 and 86.50, Mumbai 2 and
--     70.50, Delhi 2 and 66.50, Bangalore 2 and 46.50)
SELECT city, COUNT(*) AS student_count, ROUND(AVG(marks), 2) AS average
FROM students
WHERE joined_on < '2026-12-01'
GROUP BY city
HAVING COUNT(*) >= 2
ORDER BY average DESC;

-- P4  Expect: 5 rows, 3 columns (new fees 4950.00, 6600.55, 4399.99,
--     2750.00 and 5720.00)
SELECT course_name, fee, ROUND(fee * 1.10, 2) AS new_fee FROM courses;

-- P5  The subtraction is written twice: once for the column and once
--     for the condition. Only the sort can go by the heading. Kavya
--     has no marks, so no row of this answer is hers.
--     Expect: 4 rows, 3 columns (Ravi 65, John 55, Nisha 51, Arjun 42)
SELECT student_name, marks, 100 - marks AS lost FROM students
WHERE 100 - marks > 40
ORDER BY lost DESC;

-- P6  Expect: 1 row, 2 columns (4 and 1)
SELECT 17 / 4 AS full_tables, 17 % 4 AS left_over;

-- P7  No age is missing in this table, so ELSE can only stand for
--     "younger than 21".
--     Expect: 12 rows, 3 columns (Senior 6 times, Junior 6 times)
SELECT student_name, age,
       CASE WHEN age >= 21 THEN 'Senior' ELSE 'Junior' END AS level
FROM students;

-- P8  Expect: 5 rows, 3 columns (Large: Statistics; Small: Excel;
--     Medium: Databases, Python and Tableau)
SELECT course_name, seats,
       CASE WHEN seats > 30 THEN 'Large'
            WHEN seats >= 20 THEN 'Medium'
            ELSE 'Small'
       END AS size
FROM courses;

-- P9  Expect: 12 rows, 3 columns (Distinction 4 times, Pass 4 times,
--     Fail 3 times, Not taken once)
SELECT student_name, marks,
       CASE WHEN marks >= 75 THEN 'Distinction'
            WHEN marks >= 50 THEN 'Pass'
            WHEN marks < 50 THEN 'Fail'
            ELSE 'Not taken'
       END AS standing
FROM students;

-- P10 Expect: 1 row, 3 columns (Kavya, empty and 5)
SELECT student_name, marks + 5 AS plain, COALESCE(marks, 0) + 5 AS filled
FROM students
WHERE city = 'Pune';

-- P11 A 0 leaves a total as it was. For COUNT it is one more value.
--     Expect: 1 row, 4 columns (731, 731, 11 and 12)
SELECT SUM(marks) AS total, SUM(COALESCE(marks, 0)) AS total_filled,
       COUNT(marks) AS with_marks, COUNT(COALESCE(marks, 0)) AS filled
FROM students;

-- P12 Expect: 5 rows, 1 column (Databases: 25 seats ... Tableau: 20
--     seats)
SELECT course_name || ': ' || seats || ' seats' AS line FROM courses;

-- P13 Expect: 5 rows, 2 columns (DAT-1, PYT-2, STA-3, EXC-4, TAB-5)
SELECT course_name,
       UPPER(LEFT(course_name, 3)) || '-' || course_id AS course_code
FROM courses;

-- P15 Expect: 5 rows, 3 columns (PYTHON first, with 180015.00 and
--     Premium; EXCEL last, with 37500.00 and Standard)
SELECT UPPER(course_name) AS course, seats * fee AS full_house,
       CASE WHEN fee >= 5000 THEN 'Premium' ELSE 'Standard' END AS band
FROM courses
ORDER BY full_house DESC;

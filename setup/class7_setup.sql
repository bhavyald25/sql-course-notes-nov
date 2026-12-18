-- =====================================================================
--  SQL CLASS 7  |  Setup for pgAdmin 4 + PostgreSQL 17
--  Curriculum class 7: Conditional Logic & Derived Columns.
--  Run this ONCE before you start, on the sql_class database.
--  It gives you the same three tables as in classes 5 and 6:
--    students     12 rows, with the columns marks and joined_on
--    courses      5 rows
--    enrollments  5 rows
--  Nothing in them has changed. Class 7 makes new columns out of
--  the stored ones, and those new columns appear in answers only.
--  Safe to run again at any time: it drops first, then makes.
-- =====================================================================
--  HOW: select the database sql_class -> Tools -> Query Tool -> open
--  this file (folder icon) or paste all of it -> press F5.
--  The Data Output tab should show students_loaded = 12,
--  courses_loaded = 5 and enrollments_loaded = 5.
-- =====================================================================

-- Tables that point at students or courses are removed first.
DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS payments;

-- Tables that may be left over from earlier classes.
DROP TABLE IF EXISTS books;
DROP TABLE IF EXISTS seniors;
DROP TABLE IF EXISTS notes;
DROP TABLE IF EXISTS teachers;

-- Remove the two main tables. CASCADE lets a table be removed even
-- if some other table still points at it.
DROP TABLE IF EXISTS courses CASCADE;
DROP TABLE IF EXISTS students CASCADE;

-- The students table.
--   marks      the result of the entry test, out of 100. This column
--              has no NOT NULL, so it may be left empty.
--   joined_on  the day the student joined the institute.
CREATE TABLE students (
    student_id   INT PRIMARY KEY,
    student_name VARCHAR(50) NOT NULL,
    city         VARCHAR(30) NOT NULL,
    age          INT NOT NULL CHECK (age >= 16),
    marks        INT CHECK (marks >= 0),
    joined_on    DATE NOT NULL
);

-- Kavya has not taken the entry test yet. The word NULL in her row
-- leaves her marks empty.
INSERT INTO students (student_id, student_name, city, age, marks, joined_on)
VALUES
(1,  'Anu',    'Chennai',   19, 82,   '2026-11-02'),
(2,  'Rahul',  'Mumbai',    21, 67,   '2026-11-03'),
(3,  'Meena',  'Chennai',   20, 91,   '2026-11-05'),
(4,  'John',   'Delhi',     22, 45,   '2026-11-09'),
(5,  'Sara',   'Mumbai',    19, 74,   '2026-11-12'),
(6,  'Arjun',  'Bangalore', 23, 58,   '2026-11-16'),
(7,  'Priya',  'Delhi',     20, 88,   '2026-11-20'),
(8,  'Ravi',   'Bangalore', 21, 35,   '2026-11-24'),
(9,  'Kavya',  'Pune',      20, NULL, '2026-11-27'),
(10, 'Deepa',  'Chennai',   22, 79,   '2026-12-03'),
(11, 'Vikram', 'Chennai',   24, 63,   '2026-12-07'),
(12, 'Nisha',  'Mumbai',    18, 49,   '2026-12-10');

-- The courses table.
CREATE TABLE courses (
    course_id   INT PRIMARY KEY,
    course_name VARCHAR(20) NOT NULL UNIQUE,
    seats       INT CHECK (seats > 0),
    fee         NUMERIC(8,2) CHECK (fee >= 0),
    is_online   BOOLEAN,
    starts_on   DATE
);

INSERT INTO courses (course_id, course_name, seats, fee, is_online, starts_on)
VALUES
(1, 'Databases',  25, 4500.00, TRUE,  '2027-01-11'),
(2, 'Python',     30, 6000.50, FALSE, '2027-01-18'),
(3, 'Statistics', 40, 3999.99, TRUE,  '2027-01-28'),
(4, 'Excel',      15, 2500.00, FALSE, '2027-02-22'),
(5, 'Tableau',    20, 5200.00, TRUE,  '2027-03-01');

-- The enrollments table: who has joined which course.
CREATE TABLE enrollments (
    enrollment_id INT PRIMARY KEY,
    student_id    INT NOT NULL REFERENCES students (student_id),
    course_id     INT NOT NULL REFERENCES courses (course_id),
    enrolled_on   DATE NOT NULL
);

INSERT INTO enrollments (enrollment_id, student_id, course_id, enrolled_on)
VALUES
(1, 1, 1, '2026-12-01'),
(2, 1, 2, '2026-12-01'),
(3, 2, 2, '2026-12-03'),
(4, 5, 3, '2026-12-05'),
(5, 8, 1, '2026-12-08');

-- Quick check: should say 12, 5 and 5.
SELECT (SELECT COUNT(*) FROM students)    AS students_loaded,
       (SELECT COUNT(*) FROM courses)     AS courses_loaded,
       (SELECT COUNT(*) FROM enrollments) AS enrollments_loaded;

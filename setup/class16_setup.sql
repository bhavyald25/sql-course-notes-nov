-- =====================================================================
--  SQL CLASS 16  |  Setup for pgAdmin 4 + PostgreSQL 17
--  Run this before using class16_inclass_snippets.sql, or whenever your
--  tables break. It rebuilds every table from classes 3 to 14, removes
--  every view, function, procedure and practice role, rebuilds the
--  RetailMart dataset and the class-15 store_targets table and sales
--  view, and clears away the class-16 dashboard objects (the v_ views,
--  the materialized view, the refresh procedure, the release table and
--  the reader role) so today's class can build them from scratch.
--  Safe to run again any time.
-- =====================================================================
--  HOW: click database sql_class -> Tools -> Query Tool -> paste this
--  whole file -> F5. It takes a few seconds. Messages tab: "Query
--  returned successfully". (A "WARNING: there is no transaction in
--  progress", NOTICE lines saying "does not exist, skipping", and a
--  NOTICE about a role "left in place" are all fine.)
-- =====================================================================

ROLLBACK;

-- If a SET ROLE from class 13 was left active in this tab, go back to
-- being postgres, or nothing below would be allowed.
RESET ROLE;

-- Practice roles from class 13. A role cannot be dropped while it still
-- holds privileges, so each one first loses everything granted to it in
-- this database (DROP OWNED BY), then is dropped. Roles belong to the
-- whole server, not to one database. If the same role was also granted
-- something in ANOTHER database (say you practised class 13 in a second
-- database), it cannot be dropped from here; it is then left in place
-- with a NOTICE, and the rest of this file carries on.
DO $$
DECLARE
    r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['reception', 'ravi', 'auditor', 'finance', 'dashboard_reader']
    LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE 'DROP OWNED BY ' || r;
            BEGIN
                EXECUTE 'DROP ROLE ' || r;
            EXCEPTION WHEN dependent_objects_still_exist THEN
                RAISE NOTICE 'role % still holds privileges in another database and was left in place', r;
            END;
        END IF;
    END LOOP;
END $$;

-- Views from class 10. A view depends on its tables, so views go first.
-- CASCADE on the table drops below also removes any view YOU created with
-- a different name.
-- Class 16 dashboard objects (drop the tile views, then the materialized
-- view they read, then the base sales view).
DROP VIEW IF EXISTS v_kpi_summary, v_revenue_by_store, v_revenue_by_month,
                    v_top_products, v_target_vs_actual, v_member_segments;
DROP MATERIALIZED VIEW IF EXISTS mv_store_month;
DROP VIEW IF EXISTS sales;
DROP VIEW IF EXISTS sql_students, enrollment_details, students_per_course,
                    instructor_contacts, mumbai_students, chennai_students, instructor_load,
                    bangalore_students, course_catalog, city_enrollments, delhi_students;
DROP MATERIALIZED VIEW IF EXISTS students_per_course_mv, monthly_report, students_per_city_mv;

-- Functions and procedures. A function and a procedure may share a name,
-- and DROP FUNCTION refuses to remove a procedure (and the other way
-- round), so instead of a list of names this small program asks the
-- database for every function and procedure in the public schema and
-- removes each one with the right command. Everything it finds is ours.
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS signature, p.prokind
             FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE n.nspname = 'public'
    LOOP
        IF r.prokind = 'p' THEN
            EXECUTE 'DROP PROCEDURE ' || r.signature || ' CASCADE';
        ELSE
            EXECUTE 'DROP FUNCTION ' || r.signature || ' CASCADE';
        END IF;
    END LOOP;
END $$;

-- Remove old tables, children before parents
DROP TABLE IF EXISTS dashboard_release CASCADE;
DROP TABLE IF EXISTS store_targets CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS stores CASCADE;
DROP TABLE IF EXISTS receipts_copy CASCADE;
DROP TABLE IF EXISTS receipts CASCADE;
DROP TABLE IF EXISTS lc_employee CASCADE;
DROP TABLE IF EXISTS lc_employees CASCADE;
DROP TABLE IF EXISTS lc_users CASCADE;
DROP TABLE IF EXISTS enrollments_n CASCADE;
DROP TABLE IF EXISTS courses_n CASCADE;
DROP TABLE IF EXISTS instructors_n CASCADE;
DROP TABLE IF EXISTS students_n CASCADE;
DROP TABLE IF EXISTS admissions_1nf CASCADE;
DROP TABLE IF EXISTS admissions_sheet CASCADE;
DROP TABLE IF EXISTS accounts CASCADE;
DROP TABLE IF EXISTS orders_bad CASCADE;
DROP TABLE IF EXISTS shirts CASCADE;
DROP TABLE IF EXISTS trousers CASCADE;
DROP TABLE IF EXISTS morning_batch CASCADE;
DROP TABLE IF EXISTS evening_batch CASCADE;
DROP TABLE IF EXISTS practice_delete CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS enrollments CASCADE;
DROP TABLE IF EXISTS courses CASCADE;
DROP TABLE IF EXISTS students CASCADE;

-- ===================== Tables from classes 1 and 2 ====================

CREATE TABLE students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(50) NOT NULL,
    age INT CHECK (age >= 0),
    city VARCHAR(50),
    email VARCHAR(100) UNIQUE,
    fees INT,
    admission_date DATE
);

INSERT INTO students (student_id, student_name, age, city, email, fees, admission_date) VALUES
(1,  'Anu',   21, 'Chennai',   'anu@example.com',   12000, '2026-01-10'),
(2,  'Rahul', 23, 'Bangalore', 'rahul@example.com', 15000, '2026-01-12'),
(3,  'Priya', 20, 'Hyderabad', 'priya@example.com', 15000, '2026-02-05'),
(4,  'John',  22, 'Chennai',   'john@example.com',  10000, '2026-02-15'),
(5,  'Sara',  24, 'Mumbai',    'sara@example.com',  12000, '2026-03-01'),
(6,  'Kiran', 25, 'Bangalore', 'kiran@example.com', 18000, '2026-03-10'),
(7,  'Meena', 21, 'Chennai',   'meena@example.com', 14000, '2026-04-05'),
(8,  'Arjun', 26, 'Delhi',     'arjun@example.com', 20000, '2026-04-12'),
(9,  'Divya', 22, 'Hyderabad', 'divya@example.com', 16000, '2026-05-01'),
(10, 'Ravi',  23, 'Mumbai',    'ravi@example.com',  11000, '2026-05-15'),
(11, 'Nisha', 23, 'Mumbai',    'nisha@example.com', 11000, '2026-05-15'),
(12, 'Deepa', 24, NULL,        'deepa@example.com', 15000, CURRENT_DATE);   -- added in class 2, city unknown

CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(50) NOT NULL,
    duration_months INT,
    instructor VARCHAR(50)
);

INSERT INTO courses VALUES
(101, 'Python', 3, 'Anita'),
(102, 'SQL', 2, 'Vikram'),
(103, 'Java', 4, 'Suresh'),
(104, 'Data Science', 6, 'Neha'),
(105, 'Machine Learning', 5, 'Raj'),
(106, 'Cloud Computing', 3, 'Asha');          -- nobody enrolled

CREATE TABLE enrollments (
    enrollment_id INT PRIMARY KEY,
    student_id INT REFERENCES students(student_id),
    course_id INT REFERENCES courses(course_id),
    enrollment_date DATE,
    status VARCHAR(20)
);

INSERT INTO enrollments VALUES
(1, 1, 101, '2026-01-10', 'Active'),
(2, 2, 102, '2026-01-12', 'Active'),
(3, 3, 102, '2026-02-05', 'Active'),
(4, 4, 103, '2026-02-15', 'Completed'),
(5, 5, 101, '2026-03-01', 'Active'),
(6, 6, 104, '2026-03-10', 'Active'),
(7, 7, 102, '2026-04-05', 'Completed'),
(8, 8, 105, '2026-04-12', 'Active'),
(9, 9, 104, '2026-05-01', 'Active'),
(10, 10, 103, '2026-05-15', 'Active'),
(11, 1, 102, '2026-06-01', 'Active'),
(12, 2, 104, '2026-06-05', 'Active');

CREATE TABLE payments (
    payment_id   INT PRIMARY KEY,
    student_id   INT REFERENCES students(student_id),
    amount       NUMERIC(10,2) NOT NULL,
    paid_on      DATE NOT NULL,
    is_verified  BOOLEAN NOT NULL,
    method       VARCHAR(20)                      -- added with ALTER TABLE in class 2
);

INSERT INTO payments (payment_id, student_id, amount, paid_on, is_verified, method) VALUES
(1, 1,    6000.00,  '2026-01-10', TRUE,  NULL),
(2, 1,    6000.00,  '2026-02-10', TRUE,  NULL),
(3, 2,    7500.50,  '2026-01-12', TRUE,  NULL),
(4, 4,    10000.00, '2026-02-15', TRUE,  NULL),
(5, 5,    12000.00, '2026-03-01', FALSE, NULL),
(6, 8,    20000.00, '2026-04-12', TRUE,  NULL),
(7, 10,   11000.00, '2026-05-15', FALSE, NULL),
(8, NULL, 10000.00, '2026-11-10', FALSE, 'Bank transfer');   -- nobody knows who paid

-- ============ Small practice tables (batches, cross join) ===============

-- The tiny shop of class 3 (customers, orders, orders_bad) is gone: the
-- RetailMart project below has real customers and orders tables. To
-- replay class 3, run class3_setup.sql instead.

-- For CROSS JOIN
CREATE TABLE shirts   (shirt   VARCHAR(20));
CREATE TABLE trousers (trouser VARCHAR(20));
INSERT INTO shirts   VALUES ('White'), ('Blue'), ('Black');
INSERT INTO trousers VALUES ('Jeans'), ('Chinos');

-- For UNION / INTERSECT / EXCEPT. Ravi and Sara attend both batches.
-- Built so that every operation gives a DIFFERENT number of rows:
--   UNION ALL 8, UNION 6, INTERSECT 2, morning EXCEPT evening 3, evening EXCEPT morning 1
CREATE TABLE morning_batch (student_name VARCHAR(50));
CREATE TABLE evening_batch (student_name VARCHAR(50));
INSERT INTO morning_batch VALUES ('Anu'), ('Ravi'), ('Sara'), ('John'), ('Priya');
INSERT INTO evening_batch VALUES ('Ravi'), ('Sara'), ('Meena');


-- ============ Three bank accounts (class 8, kept for today's Part E) ====
-- Arjun 30000, Priya 8000, the institute 50000: total 88000.
-- CHECK (balance >= 0) means a payment larger than the balance FAILS,
-- which is how we will see a transaction protect the data.
CREATE TABLE accounts (
    account_id INT PRIMARY KEY,
    holder     VARCHAR(50) NOT NULL,
    balance    NUMERIC(10,2) NOT NULL CHECK (balance >= 0)
);

INSERT INTO accounts VALUES
(1, 'Arjun',     30000.00),
(2, 'Priya',      8000.00),
(3, 'Institute', 50000.00);


-- ============ Class 9: the admissions spreadsheet (kept for reference) ====
-- admissions_sheet is the office's spreadsheet exactly as it was typed:
-- one row per student, several courses crammed into one cell, and the
-- instructors' phone numbers copied by hand onto every row.
-- Two typing mistakes are in it on purpose, because that is what happens
-- when the same fact is typed many times:
--   Kiran's course is typed 'Data science' (small s), everyone else's
--   'Data Science'.
--   Vikram's phone is 98400 22222 on four rows and 98400 22223 on Nisha's.
-- Deepa has been admitted but has not chosen a course yet.
CREATE TABLE admissions_sheet (
    roll_no           INT,
    student_name      VARCHAR(50),
    city              VARCHAR(50),
    courses           VARCHAR(100),
    instructors       VARCHAR(100),
    instructor_phones VARCHAR(100)
);

INSERT INTO admissions_sheet VALUES
(1,  'Anu',   'Chennai',   'Python, SQL',        'Anita, Vikram', '98400 11111, 98400 22222'),
(2,  'Rahul', 'Bangalore', 'SQL, Data Science',  'Vikram, Neha',  '98400 22222, 98400 44444'),
(3,  'Priya', 'Hyderabad', 'SQL',                'Vikram',        '98400 22222'),
(4,  'John',  'Chennai',   'Java',               'Suresh',        '98400 33333'),
(5,  'Sara',  'Mumbai',    'Python',             'Anita',         '98400 11111'),
(6,  'Kiran', 'Bangalore', 'Data science',       'Neha',          '98400 44444'),
(7,  'Meena', 'Chennai',   'SQL',                'Vikram',        '98400 22222'),
(8,  'Arjun', 'Delhi',     'Machine Learning',   'Raj',           '98400 55555'),
(9,  'Divya', 'Hyderabad', 'Data Science',       'Neha',          '98400 44444'),
(10, 'Ravi',  'Mumbai',    'Java',               'Suresh',        '98400 33333'),
(11, 'Nisha', 'Mumbai',    'MySQL',              'Vikram',        '98400 22223'),
(12, 'Deepa', NULL,        NULL,                 NULL,            NULL);

-- admissions_1nf: the same sheet retyped by the office with ONE course per
-- row (first normal form) and a code for each course. Same two typing
-- mistakes. Deepa cannot appear: a row needs a course.
CREATE TABLE admissions_1nf (
    roll_no          INT,
    student_name     VARCHAR(50),
    city             VARCHAR(50),
    course_id        INT,
    course_name      VARCHAR(50),
    instructor       VARCHAR(50),
    instructor_phone VARCHAR(20),
    PRIMARY KEY (roll_no, course_id)
);

INSERT INTO admissions_1nf VALUES
(1,  'Anu',   'Chennai',   101, 'Python',           'Anita',  '98400 11111'),
(1,  'Anu',   'Chennai',   102, 'SQL',              'Vikram', '98400 22222'),
(2,  'Rahul', 'Bangalore', 102, 'SQL',              'Vikram', '98400 22222'),
(2,  'Rahul', 'Bangalore', 104, 'Data Science',     'Neha',   '98400 44444'),
(3,  'Priya', 'Hyderabad', 102, 'SQL',              'Vikram', '98400 22222'),
(4,  'John',  'Chennai',   103, 'Java',             'Suresh', '98400 33333'),
(5,  'Sara',  'Mumbai',    101, 'Python',           'Anita',  '98400 11111'),
(6,  'Kiran', 'Bangalore', 104, 'Data science',     'Neha',   '98400 44444'),
(7,  'Meena', 'Chennai',   102, 'SQL',              'Vikram', '98400 22222'),
(8,  'Arjun', 'Delhi',     105, 'Machine Learning', 'Raj',    '98400 55555'),
(9,  'Divya', 'Hyderabad', 104, 'Data Science',     'Neha',   '98400 44444'),
(10, 'Ravi',  'Mumbai',    103, 'Java',             'Suresh', '98400 33333'),
(11, 'Nisha', 'Mumbai',    107, 'MySQL',            'Vikram', '98400 22223');


-- ============ The four tables designed in class 9, finished form ==========
-- One fact in one place: a student's city in students_n, a course's name in
-- courses_n, an instructor's phone in instructors_n, and who-takes-what in
-- enrollments_n. Kiran's typo is fixed, Vikram has one phone number, Deepa
-- is a student with no course, Cloud Computing is a course with no students.
CREATE TABLE students_n (
    roll_no      INT PRIMARY KEY,
    student_name VARCHAR(50) NOT NULL,
    city         VARCHAR(50)
);

INSERT INTO students_n VALUES
(1,  'Anu',   'Chennai'),
(2,  'Rahul', 'Bangalore'),
(3,  'Priya', 'Hyderabad'),
(4,  'John',  'Chennai'),
(5,  'Sara',  'Mumbai'),
(6,  'Kiran', 'Bangalore'),
(7,  'Meena', 'Chennai'),
(8,  'Arjun', 'Delhi'),
(9,  'Divya', 'Hyderabad'),
(10, 'Ravi',  'Mumbai'),
(11, 'Nisha', 'Mumbai'),
(12, 'Deepa', NULL);

CREATE TABLE instructors_n (
    instructor_id   INT PRIMARY KEY,
    instructor_name VARCHAR(50) NOT NULL UNIQUE,
    phone           VARCHAR(20)
);

INSERT INTO instructors_n VALUES
(1, 'Anita',  '98400 11111'),
(2, 'Vikram', '98400 22222'),
(3, 'Suresh', '98400 33333'),
(4, 'Neha',   '98400 44444'),
(5, 'Raj',    '98400 55555'),
(6, 'Asha',   '98400 66666');

CREATE TABLE courses_n (
    course_id     INT PRIMARY KEY,
    course_name   VARCHAR(50) NOT NULL,
    instructor_id INT REFERENCES instructors_n (instructor_id)
);

INSERT INTO courses_n VALUES
(101, 'Python',           1),
(102, 'SQL',              2),
(103, 'Java',             3),
(104, 'Data Science',     4),
(105, 'Machine Learning', 5),
(106, 'Cloud Computing',  6),      -- no students yet
(107, 'MySQL',            2);      -- Vikram's second course

CREATE TABLE enrollments_n (
    roll_no   INT REFERENCES students_n (roll_no),
    course_id INT REFERENCES courses_n (course_id),
    PRIMARY KEY (roll_no, course_id)
);

INSERT INTO enrollments_n VALUES
(1, 101), (1, 102),
(2, 102), (2, 104),
(3, 102),
(4, 103),
(5, 101),
(6, 104),
(7, 102),
(8, 105),
(9, 104),
(10, 103),
(11, 107);


-- ============ LeetCode practice tables (class 11) ========================
-- Copies of the example tables from three LeetCode problems, named with an
-- lc_ prefix so they cannot be confused with our own. LeetCode calls the
-- first two Employee and Employees; the queries written for them run
-- unchanged on LeetCode once lc_ is removed from the table name.
CREATE TABLE lc_employee (          -- LeetCode 176 and 177
    id     INT PRIMARY KEY,
    salary INT
);
INSERT INTO lc_employee VALUES (1, 100), (2, 200), (3, 300);

CREATE TABLE lc_employees (         -- LeetCode 1873
    employee_id INT PRIMARY KEY,
    name        VARCHAR(30),
    salary      INT
);
INSERT INTO lc_employees VALUES
(2, 'Meir', 3000), (3, 'Michael', 3800), (7, 'Addilyn', 7400), (8, 'Juan', 6100), (9, 'Kannon', 7700);

CREATE TABLE lc_users (             -- LeetCode 1667
    user_id INT PRIMARY KEY,
    name    VARCHAR(40)
);
INSERT INTO lc_users VALUES (1, 'aLice'), (2, 'bOB');


-- ============ Class 13: a big table for indexing =========================
-- Imagine the institute has grown to 50,000 students and has issued
-- 100,000 fee receipts over two years. The rows are made up by a formula
-- (generate_series), so every copy of this table is identical: receipt
-- R-023280 belongs to student 4321 on every machine. Each student has
-- exactly two receipts; each payment method appears 25,000 times.
CREATE TABLE receipts (
    receipt_id INT PRIMARY KEY,
    receipt_no VARCHAR(12) NOT NULL,
    student_id INT NOT NULL,
    amount     NUMERIC(10,2) NOT NULL,
    paid_on    DATE NOT NULL,
    method     VARCHAR(20) NOT NULL
);

INSERT INTO receipts
SELECT g,
       'R-' || LPAD(g::TEXT, 6, '0'),
       (g * 7919) % 50000 + 1,
       500 + ((g * 37) % 200) * 50,
       DATE '2024-01-01' + (g % 700),
       CASE g % 4 WHEN 0 THEN 'UPI' WHEN 1 THEN 'Card' WHEN 2 THEN 'Cash' ELSE 'Bank transfer' END
FROM generate_series(1, 100000) AS g;

-- ============ RetailMart: the project dataset (classes 14, 15, 16) ========
-- (The store_targets table and the sales view for class 15 are added at
-- the end of this section.)
-- RetailMart is a made-up chain of eight shops in Indian cities selling
-- groceries, drinks, personal care, home goods, electronics and clothes.
-- Six tables:
--   stores (8)        one row per shop; Pune opened in March 2026,
--                     Kochi is not open yet (opened_on is NULL)
--   categories (6)    one row per product category, in two departments
--   products (30)     one row per product, with cost and list price;
--                     the Woollen Scarf was discontinued at the end of
--                     2025 and the Smart Watch Lite has not sold yet
--   customers (400)   loyalty-card members, with the day each card was
--                     issued; the newest members have not bought yet
--   orders (2,900)    one row per till receipt, Jan 2025 - Nov 2026, with
--                     the store, the member (NULL = walk-in, no card),
--                     the status and the payment method
--   order_items       one row per line on a receipt: product, quantity,
--                     and the price charged THAT day (prices change)
-- The shop, category and product rows are typed in. The 400 members, the
-- 2,900 orders and their lines are produced by a formula (the same on
-- every computer), so every student's numbers agree with the notes:
-- busier months around the festival season, a new store that ramps up,
-- a store that is shrinking, a store where more orders get cancelled,
-- ten loyal members who buy far more than the rest, and many members who
-- bought once or never.

CREATE TABLE stores (
    store_id        INT PRIMARY KEY,
    store_code      VARCHAR(6)  NOT NULL UNIQUE,
    city            VARCHAR(30) NOT NULL,
    state           VARCHAR(30) NOT NULL,
    opened_on       DATE,                       -- NULL = not open yet
    floor_area_sqft INT         NOT NULL
);

INSERT INTO stores VALUES
(1, 'CHN01', 'Chennai',   'Tamil Nadu',  '2022-03-15', 6500),
(2, 'MUM01', 'Mumbai',    'Maharashtra', '2022-06-01', 8200),
(3, 'BLR01', 'Bangalore', 'Karnataka',   '2022-09-10', 7000),
(4, 'DEL01', 'Delhi',     'Delhi',       '2023-01-20', 9000),
(5, 'HYD01', 'Hyderabad', 'Telangana',   '2023-05-05', 6000),
(6, 'KOL01', 'Kolkata',   'West Bengal', '2024-02-14', 5500),
(7, 'PUN01', 'Pune',      'Maharashtra', '2026-03-01', 4800),
(8, 'KOC01', 'Kochi',     'Kerala',      NULL,         4200);

CREATE TABLE categories (
    category_id   INT PRIMARY KEY,
    category_name VARCHAR(40) NOT NULL UNIQUE,
    department    VARCHAR(20) NOT NULL        -- Food or Non-food
);

INSERT INTO categories VALUES
(1, 'Grocery',        'Food'),
(2, 'Beverages',      'Food'),
(3, 'Personal Care',  'Non-food'),
(4, 'Home & Kitchen', 'Non-food'),
(5, 'Electronics',    'Non-food'),
(6, 'Clothing',       'Non-food');

CREATE TABLE products (
    product_id   INT PRIMARY KEY,
    sku          VARCHAR(10) NOT NULL UNIQUE,
    product_name VARCHAR(60) NOT NULL,
    category_id  INT NOT NULL REFERENCES categories(category_id),
    unit_cost    NUMERIC(10,2) NOT NULL,      -- what RetailMart pays
    list_price   NUMERIC(10,2) NOT NULL,      -- today's shelf price
    is_active    BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO products VALUES
( 1, 'GRO-001', 'Basmati Rice 5 kg',        1,  380.00,  499.00, TRUE),
( 2, 'GRO-002', 'Toor Dal 1 kg',            1,  120.00,  165.00, TRUE),
( 3, 'GRO-003', 'Sunflower Oil 1 L',        1,  140.00,  199.00, TRUE),
( 4, 'GRO-004', 'Wheat Atta 10 kg',         1,  320.00,  420.00, TRUE),
( 5, 'GRO-005', 'Sugar 1 kg',               1,   38.00,   48.00, TRUE),
( 6, 'GRO-006', 'Tea Powder 500 g',         1,  210.00,  285.00, TRUE),
( 7, 'BEV-001', 'Mineral Water 1 L',        2,    8.00,   20.00, TRUE),
( 8, 'BEV-002', 'Cola 2 L',                 2,   62.00,   95.00, TRUE),
( 9, 'BEV-003', 'Orange Juice 1 L',         2,   78.00,  120.00, TRUE),
(10, 'BEV-004', 'Filter Coffee 200 g',      2,  150.00,  210.00, TRUE),
(11, 'PER-001', 'Shampoo 340 ml',           3,  165.00,  249.00, TRUE),
(12, 'PER-002', 'Toothpaste 150 g',         3,   55.00,   89.00, TRUE),
(13, 'PER-003', 'Bath Soap 4-pack',         3,   90.00,  140.00, TRUE),
(14, 'PER-004', 'Face Wash 100 ml',         3,  110.00,  175.00, TRUE),
(15, 'HOM-001', 'Non-stick Pan 24 cm',      4,  520.00,  899.00, TRUE),
(16, 'HOM-002', 'Pressure Cooker 5 L',      4, 1450.00, 2199.00, TRUE),
(17, 'HOM-003', 'Storage Box Set',          4,  260.00,  449.00, TRUE),
(18, 'HOM-004', 'Bedsheet Double',          4,  590.00,  999.00, TRUE),
(19, 'HOM-005', 'LED Bulb 9 W',             4,   55.00,   99.00, TRUE),
(20, 'ELE-001', 'Bluetooth Speaker',        5, 1350.00, 2499.00, TRUE),
(21, 'ELE-002', 'Wireless Earbuds',         5, 1100.00, 1999.00, TRUE),
(22, 'ELE-003', 'Power Bank 10000 mAh',     5,  780.00, 1299.00, TRUE),
(23, 'ELE-004', 'Smart Watch',              5, 2600.00, 3999.00, TRUE),
(24, 'ELE-005', 'USB-C Cable 1 m',          5,   60.00,  199.00, TRUE),
(25, 'ELE-006', 'Smart Watch Lite',         5, 1900.00, 2799.00, TRUE),
(26, 'CLO-001', 'Men''s T-Shirt',           6,  220.00,  499.00, TRUE),
(27, 'CLO-002', 'Women''s Kurti',           6,  380.00,  899.00, TRUE),
(28, 'CLO-003', 'Kids'' Jeans',             6,  310.00,  699.00, TRUE),
(29, 'CLO-004', 'Cotton Socks 3-pack',      6,   70.00,  149.00, TRUE),
(30, 'CLO-005', 'Woollen Scarf',            6,  180.00,  399.00, FALSE);

CREATE TABLE customers (
    customer_id   INT PRIMARY KEY,
    customer_name VARCHAR(60) NOT NULL,
    city          VARCHAR(30) NOT NULL,
    joined_on     DATE NOT NULL              -- the day the loyalty card was issued
);

-- 400 members. Names are combined from two short lists, cities and join
-- dates come from the member number, so the table is the same everywhere.
INSERT INTO customers
SELECT i,
       fn[(i - 1) % 20 + 1] || ' ' || ln[((i - 1) % 20 + (i - 1) / 20) % 20 + 1],
       CASE WHEN (i * 13) % 100 < 18 THEN 'Chennai'   WHEN (i * 13) % 100 < 38 THEN 'Mumbai'
            WHEN (i * 13) % 100 < 54 THEN 'Bangalore' WHEN (i * 13) % 100 < 68 THEN 'Delhi'
            WHEN (i * 13) % 100 < 78 THEN 'Hyderabad' WHEN (i * 13) % 100 < 86 THEN 'Kolkata'
            WHEN (i * 13) % 100 < 92 THEN 'Pune'      WHEN (i * 13) % 100 < 96 THEN 'Kochi'
            WHEN (i * 13) % 100 < 98 THEN 'Coimbatore' ELSE 'Jaipur' END,
       DATE '2023-01-01' + (i * 37) % 1428
FROM generate_series(1, 400) AS i,
     (SELECT ARRAY['Aarav', 'Priya', 'Rohan', 'Sneha', 'Vikram', 'Ananya', 'Karthik', 'Meera',
                   'Arjun', 'Divya', 'Rahul', 'Kavya', 'Nikhil', 'Pooja', 'Suresh', 'Lakshmi',
                   'Amit', 'Riya', 'Farhan', 'Neha'] AS fn,
             ARRAY['Mehta', 'Nair', 'Iyer', 'Kulkarni', 'Singh', 'Reddy', 'Rajan', 'Pillai',
                   'Desai', 'Menon', 'Verma', 'Shetty', 'Joshi', 'Agarwal', 'Babu', 'Krishnan',
                   'Chatterjee', 'Banerjee', 'Khan', 'Gupta'] AS ln) AS names;

CREATE TABLE orders (
    order_id       INT PRIMARY KEY,
    order_date     DATE NOT NULL,
    store_id       INT  NOT NULL REFERENCES stores(store_id),
    customer_id    INT  REFERENCES customers(customer_id),   -- NULL = walk-in
    status         VARCHAR(10) NOT NULL
                   CHECK (status IN ('Completed', 'Cancelled', 'Returned')),
    payment_method VARCHAR(10) NOT NULL
                   CHECK (payment_method IN ('UPI', 'Card', 'Cash'))
);

CREATE TABLE order_items (
    order_id   INT NOT NULL REFERENCES orders(order_id),
    line_no    INT NOT NULL,
    product_id INT NOT NULL REFERENCES products(product_id),
    quantity   INT NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10,2) NOT NULL,       -- the price charged on that day
    PRIMARY KEY (order_id, line_no)
);

-- The orders. Each month gets a planned number of receipts (busier in the
-- festival months of October and November, quieter in January and
-- February). Everything else about an order comes from a chain of
-- made-up numbers computed from its sequence number, so the result is
-- identical on every computer and nothing is random.
WITH month_plan(month_start, n_orders) AS (VALUES
    (DATE '2025-01-01',  95), (DATE '2025-02-01',  90), (DATE '2025-03-01', 105),
    (DATE '2025-04-01', 100), (DATE '2025-05-01', 110), (DATE '2025-06-01', 100),
    (DATE '2025-07-01', 105), (DATE '2025-08-01', 120), (DATE '2025-09-01', 125),
    (DATE '2025-10-01', 175), (DATE '2025-11-01', 150), (DATE '2025-12-01', 135),
    (DATE '2026-01-01', 105), (DATE '2026-02-01', 100), (DATE '2026-03-01', 125),
    (DATE '2026-04-01', 120), (DATE '2026-05-01', 130), (DATE '2026-06-01', 120),
    (DATE '2026-07-01', 125), (DATE '2026-08-01', 140), (DATE '2026-09-01', 145),
    (DATE '2026-10-01', 165), (DATE '2026-11-01', 215)
),
seq AS (
    SELECT ROW_NUMBER() OVER (ORDER BY mp.month_start, g) AS k, mp.month_start
    FROM month_plan mp
    CROSS JOIN LATERAL generate_series(1, mp.n_orders) AS g
),
h1 AS (SELECT *, (k  * 1103515245::BIGINT + 12345) % 2147483648 AS a FROM seq),
h2 AS (SELECT *, (a  * 1103515245 + 12345) % 2147483648 AS b FROM h1),
h3 AS (SELECT *, (b  * 1103515245 + 12345) % 2147483648 AS c FROM h2),
h4 AS (SELECT *, (c  * 1103515245 + 12345) % 2147483648 AS d FROM h3),
h5 AS (SELECT *, (d  * 1103515245 + 12345) % 2147483648 AS e FROM h4),
h6 AS (SELECT *, (e  * 1103515245 + 12345) % 2147483648 AS f FROM h5),
h7 AS (SELECT *, (f  * 1103515245 + 12345) % 2147483648 AS g2 FROM h6),
dice AS (
    SELECT k, month_start,
           (a / 65536) % 100 AS r_day,
           (b / 65536) % 100 AS r_store,
           (c / 65536) % 100 AS r_pune,
           (d / 65536) % 100 AS r_cust,
           (e / 65536) % 1000 AS r_which,
           (f / 65536) % 100 AS r_pay,
           (g2 / 65536) % 100 AS r_status
    FROM h7
),
dated AS (
    SELECT *,
           -- a day inside the month: the remainder spreads orders over its 28 to 31 days
           month_start
             + (r_day % EXTRACT(DAY FROM month_start + INTERVAL '1 month - 1 day')::INT)::INT
             AS order_date
    FROM dice
),
placed AS (
    SELECT *,
           CASE
               -- Pune opened on 1 Mar 2026 and ramps up: 4%, then 8%, then 11% of all orders
               WHEN order_date >= '2026-09-01' AND r_pune < 11 THEN 7
               WHEN order_date >= '2026-06-01' AND r_pune <  8 THEN 7
               WHEN order_date >= '2026-03-01' AND r_pune <  4 THEN 7
               -- 2025 shares: Chennai 20, Mumbai 24, Bangalore 18, Delhi 16,
               -- Hyderabad 12, Kolkata 10
               WHEN order_date < '2026-01-01' THEN
                   CASE WHEN r_store < 20 THEN 1 WHEN r_store < 44 THEN 2 WHEN r_store < 62 THEN 3
                        WHEN r_store < 78 THEN 4 WHEN r_store < 90 THEN 5 ELSE 6 END
               -- 2026 shares: Bangalore grows to 22, Kolkata shrinks to 6
               ELSE
                   CASE WHEN r_store < 20 THEN 1 WHEN r_store < 44 THEN 2 WHEN r_store < 66 THEN 3
                        WHEN r_store < 82 THEN 4 WHEN r_store < 94 THEN 5 ELSE 6 END
           END AS store_id,
           CASE WHEN r_pay < 45 THEN 'UPI' WHEN r_pay < 75 THEN 'Card' ELSE 'Cash' END
             AS payment_method
    FROM dated
),
with_customer AS (
    SELECT p.*,
           CASE
               WHEN r_cust < 35 THEN NULL                               -- walk-in, no loyalty card
               WHEN r_cust < 48 THEN   1 + r_which % 10                 -- ten loyal members
               WHEN r_cust < 77 THEN  11 + r_which % 90                 -- regular members
               ELSE                  101 + r_which % 300                -- occasional members
           END AS raw_customer_id
    FROM placed p
),
with_status AS (
    SELECT w.*,
           CASE
               WHEN r_status < 6 + CASE WHEN store_id = 4 THEN 6 ELSE 0 END
                                 + CASE WHEN payment_method = 'Cash' THEN 4 ELSE 0 END
                    THEN 'Cancelled'
               WHEN r_status < 11 + CASE WHEN store_id = 4 THEN 6 ELSE 0 END
                                 + CASE WHEN payment_method = 'Cash' THEN 4 ELSE 0 END
                    THEN 'Returned'
               ELSE 'Completed'
           END AS status
    FROM with_customer w
)
INSERT INTO orders (order_id, order_date, store_id, customer_id, status, payment_method)
SELECT 1000 + ROW_NUMBER() OVER (ORDER BY order_date, k),     -- receipts numbered in date order
       order_date,
       store_id,
       -- a member can only be on a receipt after the day the card was issued
       CASE WHEN c.joined_on <= order_date THEN raw_customer_id END,
       status,
       payment_method
FROM with_status s
LEFT JOIN customers c ON c.customer_id = s.raw_customer_id
ORDER BY k;

-- The lines. Each order gets 1 to 4 lines; the product on each line is
-- drawn so that groceries and drinks appear far more often than
-- electronics. The price charged is the list price, except that
-- Sunflower Oil cost 185 until the end of 2025 (it is 199 now), and the
-- Woollen Scarf was replaced by Cotton Socks after it was discontinued.
WITH per_order AS (
    SELECT o.order_id, o.order_date,
           ((o.order_id * 2654435761::BIGINT) % 2147483648) AS a
    FROM orders o
),
n_lines AS (
    SELECT order_id, order_date,
           CASE WHEN (a / 65536) % 100 < 30 THEN 1
                WHEN (a / 65536) % 100 < 65 THEN 2
                WHEN (a / 65536) % 100 < 90 THEN 3
                ELSE 4 END AS n
    FROM per_order
),
lines AS (
    SELECT nl.order_id, nl.order_date, ln,
           ((nl.order_id * 97 + ln) * 1103515245::BIGINT + 12345) % 2147483648 AS a
    FROM n_lines nl
    CROSS JOIN LATERAL generate_series(1, nl.n) AS ln
),
lines2 AS (SELECT *, (a * 1103515245 + 12345) % 2147483648 AS b FROM lines),
picked AS (
    SELECT order_id, order_date, ln,
           (a / 65536) % 100 AS r_prod,
           (b / 65536) % 100 AS r_qty
    FROM lines2
),
with_product AS (
    SELECT order_id, order_date, ln, r_qty,
           CASE
               WHEN r_prod <  5 THEN 1  WHEN r_prod < 10 THEN 2  WHEN r_prod < 15 THEN 3
               WHEN r_prod < 20 THEN 4  WHEN r_prod < 25 THEN 5  WHEN r_prod < 30 THEN 6
               WHEN r_prod < 35 THEN 7  WHEN r_prod < 40 THEN 8  WHEN r_prod < 45 THEN 9
               WHEN r_prod < 50 THEN 10
               WHEN r_prod < 54 THEN 11 WHEN r_prod < 58 THEN 12 WHEN r_prod < 62 THEN 13
               WHEN r_prod < 66 THEN 14
               WHEN r_prod < 69 THEN 15 WHEN r_prod < 71 THEN 16 WHEN r_prod < 74 THEN 17
               WHEN r_prod < 77 THEN 18 WHEN r_prod < 80 THEN 19
               WHEN r_prod < 82 THEN 20 WHEN r_prod < 84 THEN 21 WHEN r_prod < 86 THEN 22
               WHEN r_prod < 87 THEN 23 WHEN r_prod < 88 THEN 24
               WHEN r_prod < 91 THEN 26 WHEN r_prod < 94 THEN 27 WHEN r_prod < 96 THEN 28
               WHEN r_prod < 98 THEN 29
               WHEN order_date >= '2026-01-01' THEN 29         -- the scarf is gone; socks instead
               ELSE 30
           END AS product_id
    FROM picked
),
dedup AS (
    -- the same product twice on one receipt is merged into one line
    SELECT DISTINCT ON (order_id, product_id) order_id, order_date, ln, r_qty, product_id
    FROM with_product
    ORDER BY order_id, product_id, ln
)
INSERT INTO order_items (order_id, line_no, product_id, quantity, unit_price)
SELECT d.order_id,
       ROW_NUMBER() OVER (PARTITION BY d.order_id ORDER BY d.ln),
       d.product_id,
       CASE WHEN d.product_id <= 10 THEN 1 + r_qty % 4          -- groceries and drinks: 1 to 4
            WHEN d.product_id <= 19 THEN 1 + r_qty % 2          -- personal care, home: 1 or 2
            WHEN d.product_id >= 26 THEN 1 + r_qty % 2          -- clothing: 1 or 2
            ELSE 1 END,                                         -- electronics: 1
       CASE WHEN d.product_id = 3 AND d.order_date < '2026-01-01' THEN 185.00
            ELSE p.list_price END
FROM dedup d
JOIN products p ON p.product_id = d.product_id
ORDER BY d.order_id, d.ln;

-- ============ Class 15: targets and the sales view ========================
-- store_targets: the revenue each shop was asked to reach in each month of
-- 2026 (January to November; December's targets are not set yet). Head
-- office set them in one sitting: 10 % above the same month of 2025,
-- rounded to the nearest thousand. Pune had no 2025, so its targets were
-- typed in as a ramp. Kochi is not open and has no targets.
CREATE TABLE store_targets (
    store_id       INT  NOT NULL REFERENCES stores(store_id),
    target_month   DATE NOT NULL,                 -- first day of the month
    target_revenue NUMERIC(12,2) NOT NULL,
    PRIMARY KEY (store_id, target_month)
);

INSERT INTO store_targets
SELECT o.store_id,
       (DATE_TRUNC('month', o.order_date) + INTERVAL '1 year')::DATE,
       ROUND(SUM(oi.quantity * oi.unit_price) * 1.10, -3)
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed'
  AND o.order_date BETWEEN '2025-01-01' AND '2025-11-30'
GROUP BY o.store_id, DATE_TRUNC('month', o.order_date);

INSERT INTO store_targets VALUES
(7, '2026-03-01',  8000), (7, '2026-04-01', 10000), (7, '2026-05-01', 12000),
(7, '2026-06-01', 14000), (7, '2026-07-01', 16000), (7, '2026-08-01', 18000),
(7, '2026-09-01', 20000), (7, '2026-10-01', 25000), (7, '2026-11-01', 30000);

-- sales: one row per line of a COMPLETED receipt, with the receipt's date,
-- month, shop and member copied onto it and the line's value worked out.
-- Every report in classes 15 and 16 starts from this view instead of
-- repeating the same three-table join. Cancelled and returned receipts
-- are not in it; for those, use the orders table directly.
CREATE OR REPLACE VIEW sales AS
SELECT o.order_id,
       o.order_date,
       DATE_TRUNC('month', o.order_date)::DATE AS sale_month,
       o.store_id,
       o.customer_id,
       oi.product_id,
       oi.quantity,
       oi.unit_price,
       oi.quantity * oi.unit_price            AS line_value
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed';

-- Collect statistics about EVERY table (row counts, common values) so the
-- query planner's estimates are accurate from the first query. Without
-- this, a brand-new table is assumed to be 10 pages long and tiny tables
-- get odd plans until autovacuum catches up. Class 13 explains what the
-- planner does with these numbers.
ANALYZE;

-- Quick check: 12 | 100000 | 8 | 30 | 400 | 2900 | 6239 | 75 | 5445
SELECT (SELECT COUNT(*) FROM students_n)    AS students,
       (SELECT COUNT(*) FROM receipts)      AS receipts,
       (SELECT COUNT(*) FROM stores)        AS stores,
       (SELECT COUNT(*) FROM products)      AS products,
       (SELECT COUNT(*) FROM customers)     AS customers,
       (SELECT COUNT(*) FROM orders)        AS orders,
       (SELECT COUNT(*) FROM order_items)   AS order_items,
       (SELECT COUNT(*) FROM store_targets) AS targets,
       (SELECT COUNT(*) FROM sales)         AS sales_lines;

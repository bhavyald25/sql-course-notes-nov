# SQL Course (New Batch) — Notes and Practice Files

PostgreSQL 17 · pgAdmin 4 · database name: `sql_class`

Files are added class by class. **Classes 1 to 7 are here now.**

## Download everything

Click the green **Code** button at the top of this page, then **Download ZIP**. Unzip it. You get three folders:

| Folder | What is in it |
|---|---|
| `notes/` | The class notes as PDF, one per class. Start here. |
| `setup/` | SQL files that build the practice tables. Run the right one before you practise. |
| `snippets/` | The statements from class, in order. Each has the result to expect in a comment above it. |

## Notes

| File | Covers |
|---|---|
| `notes/SQL_NOTES_INTRODUCTION.pdf` | Class 1. Why a database and not a file; tables, rows, columns and the primary key; what SQL is and who uses it; installing PostgreSQL 17 and pgAdmin 4 screen by screen; connecting; creating the `sql_class` database; opening the Query Tool; what to do when the installation or the connection fails. 8 check-yourself questions with answers. |
| `notes/SQL_NOTES_BASIC_QUERIES_DDL.pdf` | Class 2. Running the setup file; `SELECT` (every column, chosen columns, what matters when you type); `AS`, `DISTINCT`, arithmetic in a column, joining text; `CREATE TABLE` and `INSERT`; `ALTER TABLE` (add, rename, drop a column); `TRUNCATE` and `DROP TABLE`; error messages and what they mean. 10 practice tasks with answers. |
| `notes/SQL_NOTES_DATA_TYPES.pdf` | Class 3. What a column's type is for; text (`VARCHAR`, `TEXT`, `CHAR`); whole numbers and exact decimals (`INT`, `NUMERIC`, `ROUND`); yes-or-no columns (`BOOLEAN`, `NOT`); dates (`DATE`, `TIMESTAMP`, `CURRENT_DATE`, adding and subtracting days); converting between types with `::` and `CAST`; a table for choosing a type; the errors each type gives. 15 practice tasks with answers. |
| `notes/SQL_NOTES_CONSTRAINTS_KEYS.pdf` | Class 4. Why types alone do not keep a table correct; `NOT NULL`; `UNIQUE`; `CHECK` and the comparison signs; `PRIMARY KEY`; `FOREIGN KEY` with `REFERENCES`, parent and child tables; adding a constraint with `ALTER TABLE … ADD`, or writing it inside `CREATE TABLE`; how to read the message each constraint gives. 15 practice tasks with answers. |
| `notes/SQL_NOTES_FILTERING_SORTING.pdf` | Class 5. Filtering rows with `WHERE`: comparison signs on text, numbers and dates; `AND`, `OR` and brackets; `IN`, `BETWEEN`, `LIKE`; missing values and `IS NULL`. Sorting with `ORDER BY`: `DESC`, a second sort column, `NULLS LAST`. Part of a result with `LIMIT` and `OFFSET`. The fixed sequence of the six parts of a `SELECT`. What to check when an answer is empty or has the wrong rows. 15 practice tasks with answers. |
| `notes/SQL_NOTES_AGGREGATES_GROUPING.pdf` | Class 6. Answers that are figures: counting rows, values and different values with `COUNT`; `SUM`, `MIN`, `MAX` and `AVG` (with `ROUND`); how these functions deal with a missing value. A figure for every group with `GROUP BY`. `WHERE` in front of the grouping and `ORDER BY` behind it. Conditions on groups with `HAVING`, and how `HAVING` differs from `WHERE`. The messages PostgreSQL gives when a grouped query is written wrongly. 15 practice tasks with answers. |
| `notes/SQL_NOTES_CONDITIONAL_LOGIC.pdf` | Class 7. One query with all seven parts of a `SELECT`, and the sequence in which PostgreSQL deals with them. Then columns that a query produces itself: arithmetic in the `SELECT` list (`+`, `-`, `*`, `/`, `%`); a label chosen with `CASE`, `WHEN`, `THEN`, `ELSE` and `END`; a replacement for a missing value with `COALESCE`; text that is joined, or changed with `UPPER`, `LOWER`, `LEFT` and `LENGTH`. What a missing value does to each kind of column. The messages PostgreSQL gives when such a column is written wrongly. 15 practice tasks with answers. |

## Class by class

| Class | Topics | Setup file | Class file | Notes |
|---|---|---|---|---|
| 1 | What a database is; tables, rows and columns; what SQL is; installing PostgreSQL and pgAdmin; the `sql_class` database; opening the Query Tool | None. No SQL is typed in this class | None | `SQL_NOTES_INTRODUCTION.pdf` |
| 2 | `SELECT *`, chosen columns, `AS`, `DISTINCT`, arithmetic, joining text; `CREATE TABLE`, `INSERT`, `ALTER TABLE`, `TRUNCATE`, `DROP TABLE` | `setup/class2_setup.sql` | `snippets/class2_inclass_snippets.sql` | `SQL_NOTES_BASIC_QUERIES_DDL.pdf` |
| 3 | Data types: `VARCHAR`, `TEXT`, `INT`, `NUMERIC`, `BOOLEAN`, `DATE`, `TIMESTAMP`; `LENGTH`, `ROUND`, `NOT`, `CURRENT_DATE`, `NOW()`; casting with `::` and `CAST` | `setup/class3_setup.sql` | `snippets/class3_inclass_snippets.sql` | `SQL_NOTES_DATA_TYPES.pdf` |
| 4 | Constraints: `NOT NULL`, `UNIQUE`, `CHECK`, `PRIMARY KEY`, `FOREIGN KEY` (`REFERENCES`); `ALTER TABLE … ADD` | `setup/class4_setup.sql` | `snippets/class4_inclass_snippets.sql` | `SQL_NOTES_CONSTRAINTS_KEYS.pdf` |
| 5 | Filtering and sorting: `WHERE`, `AND`, `OR`, `IN`, `BETWEEN`, `LIKE`, `IS NULL`; `ORDER BY`, `DESC`, `NULLS LAST`; `LIMIT`, `OFFSET` | `setup/class5_setup.sql` | `snippets/class5_inclass_snippets.sql` | `SQL_NOTES_FILTERING_SORTING.pdf` |
| 6 | Aggregate functions and grouping: `COUNT`, `SUM`, `MIN`, `MAX`, `AVG`; `GROUP BY`; `WHERE` and `ORDER BY` in a grouped query; `HAVING` | `setup/class6_setup.sql` | `snippets/class6_inclass_snippets.sql` | `SQL_NOTES_AGGREGATES_GROUPING.pdf` |
| 7 | Conditional logic and derived columns: a `SELECT` with all seven parts; arithmetic columns and `%`; `CASE` with `WHEN`, `THEN`, `ELSE`, `END`; `COALESCE`; joining text, `UPPER`, `LOWER`, `LEFT` | `setup/class7_setup.sql` | `snippets/class7_inclass_snippets.sql` | `SQL_NOTES_CONDITIONAL_LOGIC.pdf` |

## Building the practice tables

Do this before you practise a class, and again whenever your tables are in a mess.

1. Install PostgreSQL 17 and pgAdmin 4, connect, and create the `sql_class` database. The class 1 notes take you through each step.
2. In pgAdmin's left panel select `sql_class`, then open **Tools → Query Tool**. The title of the tab must begin with `sql_class`.
3. In the Query Tool, use the folder icon (**Open File**) to open the setup file whose number matches the class, for example `setup/class7_setup.sql` for class 7. You can also open the file in Notepad, copy all of it, and paste it into the Query Tool.
4. Press **F5**. One small answer appears under Data Output. It counts the rows that were loaded, and the table below says what it should show.
5. Right-click **Tables** and choose **Refresh**. The tables that the setup built are listed.

| Setup file | Tables it builds | The answer under Data Output |
|---|---|---|
| `class2_setup.sql`, `class3_setup.sql` | `students` (8 rows) | `students_loaded` 8 |
| `class4_setup.sql` | `students` (8 rows), `courses` (4 rows, as at the end of class 3) | `students_loaded` 8, `courses_loaded` 4 |
| `class5_setup.sql`, `class6_setup.sql`, `class7_setup.sql` | `students` (12 rows; the columns `marks` and `joined_on` are new in class 5), `courses` (5 rows), `enrollments` (5 rows) | `students_loaded` 12, `courses_loaded` 5, `enrollments_loaded` 5 |

Every setup file first removes what earlier classes or earlier attempts left behind, so a class always begins from the same state. You can run a setup file any number of times.

## Working through a class file

1. Run the setup file for that class.
2. Open the class file with the same number from `snippets/` in the Query Tool.
3. Select one statement with the mouse, semicolon included, and press **F5**.
4. Compare the answer with the `Expect:` line above the statement.

Go through a file in order, because later statements use what earlier ones created.

- **Class 2.** Part C creates a `courses` table that Parts D and E then change and delete. The last statement of Part E is **meant to fail**: it asks for a table that was deleted one statement earlier.
- **Class 3.** Statements A3 and A4 create a new `courses` table, and everything after them reads it. Seven statements in Parts A to F are **meant to fail**. Each one offers PostgreSQL a value of the wrong type, and the error message is the point of the exercise.
- **Class 4.** In Part A, four wrong rows are accepted; that is the problem the class deals with. Part B starts again with a clean `courses` table, and constraints are added to it one at a time. Eleven statements in Parts A to F are **meant to fail**, each stopped by a constraint. Part F creates a third table, `enrollments`. At the bottom of the file, under the heading CATCH-UP, there are four statements for repairing the tables. They can be run at any point.
- **Class 5.** Every statement in Parts A to F is a `SELECT`, so no table is changed and the statements can be run in any order. None of them is meant to fail. Three are marked TRAP instead: they run without an error and give an answer that is empty or wrong, and the statement after each one shows the correct form.
- **Class 6.** Parts A to E consist of `SELECT` statements again, so no table is changed and the order is free. Many of the answers have a single row. The figure is the value in the grid, and "1 row" only tells you the size of the answer. An answer with one line per group may show its lines in another sequence than the `Expect:` line, unless the statement ends with an `ORDER BY`. Two statements are **meant to fail**, C1 and E1. The statement that follows each of them is the correct form.
- **Class 7.** Once more Parts A to F hold nothing but `SELECT` statements. The columns they add are found in the answers only, so the tables stay as the setup built them. If your tables from class 6 are intact, you can leave the setup out. Part A finishes class 6. B2 and D2 are **meant to fail**. C2 and E5 carry the mark TRAP: PostgreSQL accepts them, and their answer has a single line that ought to read differently. In all four cases the next statement is the repaired form.
- Statements that are meant to fail are marked MEANT TO FAIL in the files. From class 3 on, each class file also holds the answers to the practice tasks in the notes.
- **Part O**, where a file has one, is optional extra practice.

## Three rules for pgAdmin

1. The title of the Query Tool tab must begin with **sql_class**. If it begins with `postgres`, the Query Tool is on the wrong database.
2. **F5 runs everything in the typing area**, unless part of it is selected. To run a single statement, select it first.
3. When several statements run together and one of them fails, PostgreSQL cancels them all. Nothing is left half done.

## If something looks wrong

| You see | Do this |
|---|---|
| Trouble while installing or connecting: a forgotten password, a port message, `Connection refused`, no server in the list | See section 7 of the class 1 notes |
| `relation "students" does not exist` | Make sure the tab title begins with `sql_class`. Run the setup file for the class, then refresh **Tables** |
| `relation "courses" already exists` | The table was created earlier. Carry on, or run the setup file and create it again |
| `relation "courses" does not exist` at the end of class 2 | Expected. The table was deleted one statement earlier, and this error is the proof |
| `relation "courses" does not exist` in class 3 | The table has not been created since the setup file was last run. Run statements A3 and A4 of the class 3 file |
| A red error on a statement marked MEANT TO FAIL | Expected. The class 3 notes (section 9), the class 4 notes (section 9), the class 6 notes (section 8) and the class 7 notes (section 9) list these messages |
| A course with `course_id` 9 | A statement that should have failed was typed differently and was accepted. Class 3: run `setup/class3_setup.sql`, then A3 and A4 again. Class 4: run the CATCH-UP block at the end of the class 4 file |
| In class 3, `days_to_go` differs from the notes | Expected. It counts from today's date, so it changes every day |
| In class 4, a statement that adds a constraint answers `could not create unique index` or `is violated by some row` | The table holds rows that break the constraint. Run the CATCH-UP block at the end of the class 4 file |
| In class 4, creating `enrollments` answers `there is no unique constraint matching given keys` | `courses` has no primary key yet. Run statement E1 of the class 4 file, then F1 again |
| In class 5, a query returns no rows, and no error either | Usually a quoted value that differs from the stored one in spelling or capitals, or `= NULL` where `IS NULL` is needed. Section 9 of the class 5 notes has the full list |
| In class 5, a query with a `WHERE` returns all 12 students | Only its first line was selected. Select every line of the statement, down to the semicolon |
| In class 5, the setup answer shows 8 and 4 | That is the class 4 setup. Run `setup/class5_setup.sql` |
| In class 6, the answer seems to be 1 | "1 row" is the size of the answer. The figure you asked for is the value shown under **Data Output** |
| In class 6, the lines of a grouped answer come in another sequence than in the notes | Expected whenever the statement has no `ORDER BY`. Compare the figures |
| In class 7, a cell of a new column is `[null]`, or a complete line of joined text is missing | One of the values that the column is made from is missing in that row. Sections 3 and 6 of the class 7 notes explain it, and section 5 has the remedy |
| In class 7, `syntax error at end of input` | The selection stopped too early, and a `CASE` was sent without its `END`. Select every line of the statement, down to the semicolon |
| In class 7, a new column is headed `?column?`, `case` or `coalesce` | The column was given no name. Write `AS` and a name behind it |
| Another red error message | See section 7 of the class 2 notes, section 9 of the notes for class 3, 4, 5 or 7, or section 8 of the class 6 notes |
| Nothing seems to happen after F5 | Look at the **Data Output** tab. The Messages tab only reports the status |
| An answer differs from its `Expect:` line | Run the setup file to put the tables back, then run that part of the class file again from its first statement |

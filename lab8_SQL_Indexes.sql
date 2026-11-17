--Part1 Database setup
CREATE TABLE departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(50),
    location VARCHAR(50)
);

CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    dept_id INT,
    salary DECIMAL(10,2),
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE projects (
    proj_id INT PRIMARY KEY,
    proj_name VARCHAR(100),
    budget DECIMAL(12,2),
    dept_id INT,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

INSERT INTO departments VALUES
(101, 'IT', 'Building A'),
(102, 'HR', 'Building B'),
(103, 'Operations', 'Building C');

INSERT INTO employees VALUES
(1, 'John Smith', 101, 50000),
(2, 'Jane Doe', 101, 55000),
(3, 'Mike Johnson', 102, 48000),
(4, 'Sarah Williams', 102, 52000),
(5, 'Tom Brown', 103, 60000);

INSERT INTO projects VALUES
(201, 'Website Redesign', 75000, 101),
(202, 'Database Migration', 120000, 101),
(203, 'HR System Upgrade', 50000, 102);

--Part2 Creating basic indexes
--2.1
CREATE INDEX emp_salary_idx ON employees(salary);

SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'employees';
--2 indexes exist (employees_pkey created automatically for PRIMARY KEY, and emp_salary_idx).

--2.2
CREATE INDEX emp_dept_idx ON employees(dept_id);

SELECT * FROM employees WHERE dept_id = 101;
--Indexing foreign keys speeds up JOIN operations between parent and child tables, accelerates WHERE filtering on the foreign key, and prevents full table scans when enforcing referential integrity (e.g., ON DELETE/UPDATE CASCADE).

--2.3
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;
-- Automatic indexes (created for PRIMARY KEY): departments_pkey, employees_pkey, projects_pkey.
-- Manually created indexes: emp_dept_idx, emp_salary_idx.

--Part3 Multicolumn indexes
--3.1
CREATE INDEX emp_dept_salary_idx ON employees(dept_id, salary);

SELECT emp_name, salary
FROM employees
WHERE dept_id = 101 AND salary > 52000;
--No (or very rarely via a slower index skip/full index scan). B-tree multicolumn indexes are sorted primarily by the leftmost column (dept_id). Without filtering on dept_id, PostgreSQL cannot efficiently jump to specific salary values.

--3.2
CREATE INDEX emp_salary_dept_idx ON employees(salary, dept_id);

SELECT * FROM employees WHERE dept_id = 102 AND salary > 50000;
SELECT * FROM employees WHERE salary > 50000 AND dept_id = 102;
-- Yes, column order matters significantly. The leading (leftmost) column should be the one most frequently used in equality (=) conditions or the most selective column. In Query 1/2, (dept_id, salary) is better because dept_id uses an equality check (= 102) to narrow down rows before scanning the range (salary > 50000).

--Part4 Unique indexes
--4.1
ALTER TABLE employees ADD COLUMN email VARCHAR(100);
UPDATE employees SET email = 'john.smith@company.com' WHERE emp_id = 1;
UPDATE employees SET email = 'jane.doe@company.com' WHERE emp_id = 2;
UPDATE employees SET email = 'mike.johnson@company.com' WHERE emp_id = 3;
UPDATE employees SET email = 'sarah.williams@company.com' WHERE emp_id = 4;
UPDATE employees SET email = 'tom.brown@company.com' WHERE emp_id = 5;

CREATE UNIQUE INDEX emp_email_unique_idx ON employees(email);

-- Test duplicate insertion (causes error):
-- INSERT INTO employees (emp_id, emp_name, dept_id, salary, email)
-- VALUES (6, 'New Employee', 101, 55000, 'john.smith@company.com');
-- Answer 4.1: ERROR: duplicate key value violates unique constraint "emp_email_unique_idx" DETAIL: Key (email)=(john.smith@company.com) already exists.

--4.2
ALTER TABLE employees ADD COLUMN phone VARCHAR(20) UNIQUE;

SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'employees' AND indexname LIKE '%phone%';
--Yes, PostgreSQL automatically created a UNIQUE B-tree index named employees_phone_key.

--Part5 Indexes and Sortin
--5.1
CREATE INDEX emp_salary_desc_idx ON employees(salary DESC);

SELECT emp_name, salary
FROM employees
ORDER BY salary DESC;
--Since the index entries are already stored in descending order, PostgreSQL can read the data directly from the index without performing an expensive in-memory or disk sort operation.

--5.2
CREATE INDEX proj_budget_nulls_first_idx ON projects(budget NULLS FIRST);

SELECT proj_name, budget
FROM projects
ORDER BY budget NULLS FIRST;

--Part6 Indexes on Expressions
--6.1
CREATE INDEX emp_name_lower_idx ON employees(LOWER(emp_name));

SELECT * FROM employees WHERE LOWER(emp_name) = 'john smith';
--Without this index, PostgreSQL would perform a Sequential Scan (Seq Scan), reading every row in the table and computing LOWER(emp_name) on the fly for each row.

--6.2
ALTER TABLE employees ADD COLUMN hire_date DATE;
UPDATE employees SET hire_date = '2020-01-15' WHERE emp_id = 1;
UPDATE employees SET hire_date = '2019-06-20' WHERE emp_id = 2;
UPDATE employees SET hire_date = '2021-03-10' WHERE emp_id = 3;
UPDATE employees SET hire_date = '2020-11-05' WHERE emp_id = 4;
UPDATE employees SET hire_date = '2018-08-25' WHERE emp_id = 5;

CREATE INDEX emp_hire_year_idx ON employees(EXTRACT(YEAR FROM hire_date));

SELECT emp_name, hire_date
FROM employees
WHERE EXTRACT(YEAR FROM hire_date) = 2020;

--Part7 Managing Indexes
--7.1
ALTER INDEX emp_salary_idx RENAME TO employees_salary_index;

SELECT indexname FROM pg_indexes WHERE tablename = 'employees';

--7.2
DROP INDEX emp_salary_dept_idx;
--Unused or redundant indexes consume disk space and slow down write operations (INSERT, UPDATE, DELETE) because PostgreSQL must update every index whenever table data changes.

--7.3
REINDEX INDEX employees_salary_index;

--Part8 Practical Scenarios
--8.1
CREATE INDEX emp_salary_filter_idx ON employees(salary) WHERE salary > 50000;

SELECT e.emp_name, e.salary, d.dept_name
FROM employees e
JOIN departments d ON e.dept_id = d.dept_id
WHERE e.salary > 50000
ORDER BY e.salary DESC;

--8.2
CREATE INDEX proj_high_budget_idx ON projects(budget)
WHERE budget > 80000;

SELECT proj_name, budget
FROM projects
WHERE budget > 80000;
--A partial index is much smaller in disk size and faster to maintain during writes because it only indexes rows that satisfy the WHERE condition, excluding irrelevant rows.

--8.3
EXPLAIN SELECT * FROM employees WHERE salary > 52000;
--It shows a "Seq Scan" (Sequential Scan). Because the table has only 5 rows (fits in a single disk page), PostgreSQL's query planner determines that reading the table directly is faster than reading the index and then fetching the table rows.

--Part9 Index Types Comparison
--9.1
CREATE INDEX dept_name_hash_idx ON departments USING HASH (dept_name);

SELECT * FROM departments WHERE dept_name = 'IT';
--Use a HASH index only when queries strictly perform equality comparisons (=) on large datasets (especially long strings/URLs), as HASH indexes are smaller and can have faster O(1) lookups for equality than B-tree, though they do not support range queries or sorting.

--9.2
CREATE INDEX proj_name_btree_idx ON projects(proj_name);
CREATE INDEX proj_name_hash_idx ON projects USING HASH (proj_name);

SELECT * FROM projects WHERE proj_name = 'Website Redesign';
SELECT * FROM projects WHERE proj_name > 'Database';

--Part10 Cleanup and Best Practices
--10.1
SELECT
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as index_size
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;
--Typically all small B-tree indexes here show 8192 bytes (8 kB, the minimum 1 page size in PostgreSQL), while HASH indexes (like dept_name_hash_idx) start at 16 kB or 32 kB due to initial hash bucket allocation. Among B-trees on larger data, expression/string indexes (like emp_email_unique_idx or emp_name_lower_idx) are larger because string keys take more bytes than integers.

--10.2
DROP INDEX IF EXISTS proj_name_hash_idx;

--10.3
CREATE VIEW index_documentation AS
SELECT
    tablename,
    indexname,
    indexdef,
    'Improves salary-based queries' as purpose
FROM pg_indexes
WHERE schemaname = 'public'
AND indexname LIKE '%salary%';

SELECT * FROM index_documentation;

-- Summary Questions Answers:
-- 1. B-tree is the default index type in PostgreSQL.
-- 2. Three scenarios to create an index:
--    a) Columns frequently used in WHERE filter conditions.
--    b) Foreign key columns used in JOIN operations.
--    c) Columns frequently used in ORDER BY or GROUP BY clauses.
-- 3. Two scenarios NOT to create an index:
--    a) Very small tables (Sequential Scan is faster).
--    b) Tables/columns with heavy write/update workloads and rare read queries, or columns with very low cardinality (e.g., boolean flags).
-- 4. During INSERT, UPDATE, or DELETE, PostgreSQL must automatically update all associated indexes to keep them synchronized with the table data, which adds I/O and CPU overhead and slows down write operations.
-- 5. Using the EXPLAIN or EXPLAIN ANALYZE command before the SQL query.
DROP TABLE IF EXISTS accounts;
DROP TABLE IF EXISTS products;

CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    balance DECIMAL(10, 2) DEFAULT 0.00
);

CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts (name, balance) VALUES
('Alice', 1000.00),
('Bob', 500.00),
('Wally', 750.00);

INSERT INTO products (shop, product, price) VALUES
('Joe''s Shop', 'Coke', 2.50),
('Joe''s Shop', 'Pepsi', 3.00);


--Task 1: Basic Transaction with COMMIT
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
COMMIT;
--a) Alice has 900.00 and Bob has 600.00.
--b) Grouping them ensures atomicity: both updates succeed or fail together, preventing money from being lost or duplicated.
--c) Without a transaction (autocommit mode), Alice's balance would drop to 900.00 while Bob's stays at 500.00, losing $100.00.

--Task 2: Using ROLLBACK
BEGIN;
UPDATE accounts SET balance = balance - 500.00 WHERE name = 'Alice';
SELECT * FROM accounts WHERE name = 'Alice';
ROLLBACK;
SELECT * FROM accounts WHERE name = 'Alice';

--a) 400.00 (continuing after Task 1; or 500.00 if the table was reset).
--b) 900.00 (reverted to the last committed value).
--c) When an SQL error or constraint violation occurs, business rules fail (e.g., insufficient balance), or the user cancels an operation

--Task 3: Working with SAVEPOINTS
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
SAVEPOINT my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
ROLLBACK TO my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Wally';
COMMIT;

--a) Alice = 800.00, Bob = 600.00, Wally = 850.00 (continuing sequentially).
--b) Not in the final state. Bob's balance was only updated temporarily inside the transaction, undone by ROLLBACK TO my_savepoint, and never committed.
--c) It lets you undo only the mistaken part of a transaction without restarting the entire sequence from the beginning.\

-- Terminal 1 (Scenario A: READ COMMITTED / Scenario B: SERIALIZABLE):
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED; -- replace with SERIALIZABLE for Scenario B
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2 to COMMIT, then run again:
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Terminal 2:
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;

--Task 4: Isolation Level Demonstration

-- Terminal 1 (Scenario A: READ COMMITTED / Scenario B: SERIALIZABLE):
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED; -- replace with SERIALIZABLE for Scenario B
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2 to COMMIT, then run again:
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Terminal 2:
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;

--a) Before Terminal 2 commits, Terminal 1 sees Coke (2.50) and Pepsi (3.00). After Terminal 2 commits, Terminal 1 sees only Fanta (3.50).
--b) In SERIALIZABLE, Terminal 1 sees Coke (2.50) and Pepsi (3.00) both before and after Terminal 2 commits.
--c) READ COMMITTED takes a new snapshot before each statement, seeing newly committed changes. SERIALIZABLE uses a single snapshot from the start of the transaction, isolating it from concurrent commits


--Task 5: Phantom Read Demonstration
-- Terminal 1:
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2 to COMMIT, then run again:
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Terminal 2:
BEGIN;
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Sprite', 4.00);
COMMIT;

--a) No. PostgreSQL implements REPEATABLE READ using Snapshot Isolation, so Terminal 1 does not see Sprite (4.00).
--b) A phantom read happens when re-running a query with the same WHERE condition inside one transaction returns new or missing rows inserted/deleted by another committed transaction.
--c) SERIALIZABLE in the SQL standard, and both REPEATABLE READ and SERIALIZABLE in PostgreSQL


--Task 6: Dirty Read Demonstration
-- Terminal 1:
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';
-- Wait for Terminal 2 UPDATE, run again, then wait for ROLLBACK and run again:
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Terminal 2:
BEGIN;
UPDATE products SET price = 99.99 WHERE product = 'Fanta';
-- Pause before rolling back:
ROLLBACK;

--a) No. PostgreSQL does not allow dirty reads and treats READ UNCOMMITTED as READ COMMITTED. In DBMSs that allow it, reading uncommitted prices is dangerous because the value disappears if the transaction rolls back.
--b) A dirty read is reading uncommitted changes made by another active transaction.
--c) It breaks data reliability because applications may act on temporary data that gets rolled back

--4. Independent Exercises
--Exercise 1: Conditional Transfer with Error Handling
DO $$
DECLARE
    v_balance DECIMAL(10, 2);
BEGIN
    SELECT balance INTO v_balance
    FROM accounts
    WHERE name = 'Bob'
    FOR UPDATE;

    IF v_balance < 200.00 THEN
        RAISE EXCEPTION 'Insufficient funds: Bob has %', v_balance;
    END IF;

    UPDATE accounts SET balance = balance - 200.00 WHERE name = 'Bob';
    UPDATE accounts SET balance = balance + 200.00 WHERE name = 'Wally';
    RAISE NOTICE 'Transfer completed successfully.';
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Transaction rolled back: %', SQLERRM;
END $$;

--Exercise 2: Multiple Savepoints
BEGIN;

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Mountain Dew', 2.80);

SAVEPOINT sp1;

UPDATE products SET price = 3.20
WHERE shop = 'Joe''s Shop' AND product = 'Mountain Dew';

SAVEPOINT sp2;

DELETE FROM products
WHERE shop = 'Joe''s Shop' AND product = 'Mountain Dew';

ROLLBACK TO sp1;

COMMIT;

SELECT * FROM products;

--Rolling back to sp1 undoes both the DELETE and the UPDATE (and destroys sp2).
--The products table retains ('Joe''s Shop', 'Mountain Dew', 2.80) with its original price of 2.80

--Exercise 3: Concurrent Withdrawal Scenario
-- Case 1: READ COMMITTED (row lock + conditional update prevents overdraft)
-- Terminal 1:
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
UPDATE accounts SET balance = balance - 400.00 WHERE name = 'Alice' AND balance >= 400.00;
-- Terminal 2 (runs concurrently, waits for Terminal 1):
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
UPDATE accounts SET balance = balance - 400.00 WHERE name = 'Alice' AND balance >= 400.00;

-- Terminal 1 runs COMMIT -> Alice's balance becomes 100.00.
-- Terminal 2 unblocks, re-evaluates WHERE (100.00 >= 400.00 is FALSE), updates 0 rows, and commits safely.

-- Case 2: SERIALIZABLE (detects write conflict)
-- Terminal 1:
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
UPDATE accounts SET balance = balance - 400.00 WHERE name = 'Alice';
-- Terminal 2 (runs concurrently, waits for Terminal 1):
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
UPDATE accounts SET balance = balance - 400.00 WHERE name = 'Alice';

-- Terminal 1 runs COMMIT.
-- Terminal 2 immediately fails with: ERROR: could not serialize access due to concurrent update
ROLLBACK;

--Exercise 4: Fixing the MAX < MIN Anomaly
-- Problem (without transactions / autocommit mode):
-- Initial state: Coke (2.50), Pepsi (3.00)
SELECT MAX(price) FROM products WHERE shop = 'Joe''s Shop'; -- Sally gets 3.00

-- Joe updates items without a transaction:
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);

SELECT MIN(price) FROM products WHERE shop = 'Joe''s Shop'; -- Sally gets 3.50 (MAX < MIN)


-- Fix (using atomic transaction for Joe + REPEATABLE READ for Sally):
-- Joe:
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;

-- Sally:
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price) FROM products WHERE shop = 'Joe''s Shop'; -- 3.00
SELECT MIN(price) FROM products WHERE shop = 'Joe''s Shop'; -- 2.50 (consistent snapshot)
COMMIT;
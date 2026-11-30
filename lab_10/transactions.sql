-- 1)

CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    balance DECIMAL(10,2) DEFAULT 0.00
);

CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL
);

INSERT INTO accounts (name, balance) VALUES
('Alice', 1000.00),
('Bob', 500.00),
('Wally', 750.00);

INSERT INTO products (shop, product, price) VALUES
('Joe''s Shop', 'Coke', 2.50),
('Joe''s Shop', 'Pepsi', 3.00);

select * from accounts;
select * from products;


-- 2)

BEGIN;

UPDATE accounts
SET balance = balance - 100
WHERE name = 'Alice';

UPDATE accounts
SET balance = balance + 100
WHERE name = 'Bob';

COMMIT;

select * from accounts;

-- a) Alice = 900, Bob = 600.
-- b) Both updates must succeed together.
-- c) Without a transaction, money could be lost.


-- 3)

BEGIN;

UPDATE accounts
SET balance = balance - 500
WHERE name = 'Alice';

select * from accounts WHERE name = 'Alice';

ROLLBACK;

select * from accounts WHERE name = 'Alice';

-- a) Alice balance before rollback = 400.
-- b) Alice balance after rollback = 900.
-- c) ROLLBACK cancels incorrect or unwanted changes.


-- 4)

BEGIN;

UPDATE accounts
SET balance = balance - 100
WHERE name = 'Alice';

SAVEPOINT my_savepoint;

UPDATE accounts
SET balance = balance + 100
WHERE name = 'Bob';

ROLLBACK TO SAVEPOINT my_savepoint;

UPDATE accounts
SET balance = balance + 100
WHERE name = 'Wally';

COMMIT;

select * from accounts;

-- a) Alice = 800, Bob = 600, Wally = 850.
-- b) Bob was credited temporarily, but rollback cancelled it.
-- c) SAVEPOINT allows partial rollback.


-- 5)
-- TERMINAL 1

BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;

select * from products WHERE shop = 'Joe''s Shop';

-- TERMINAL 2

BEGIN;

DELETE FROM products WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Fanta', 3.50);

COMMIT;

-- TERMINAL 1

select * from products WHERE shop = 'Joe''s Shop';

COMMIT;

-- a) First: Coke and Pepsi. Second: Fanta.
-- b) READ COMMITTED sees newly committed changes.
-- c) Each query receives a new snapshot.


-- 6)


DELETE FROM products WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price) VALUES
('Joe''s Shop', 'Coke', 2.50),
('Joe''s Shop', 'Pepsi', 3.00);

-- TERMINAL 1

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;

select * from products WHERE shop = 'Joe''s Shop';

-- TERMINAL 2

BEGIN;

DELETE FROM products WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Fanta', 3.50);

COMMIT;

-- TERMINAL 1

select * from products WHERE shop = 'Joe''s Shop';

COMMIT;

-- a) Terminal 1 sees Coke and Pepsi both times.
-- b) SERIALIZABLE provides a consistent transaction view.
-- c) SERIALIZABLE provides stronger isolation than READ COMMITTED.


-- 7)

-- TERMINAL 1

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;

SELECT MAX(price), MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

-- TERMINAL 2

BEGIN;

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Sprite', 4.00);

COMMIT;

-- TERMINAL 1

SELECT MAX(price), MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

COMMIT;

-- a) No, Terminal 1 does not see Sprite.
-- b) Phantom read means new rows appear in repeated queries.
-- c) SERIALIZABLE prevents phantom reads.
-- PostgreSQL REPEATABLE READ also prevents them.


-- 8)

-- TERMINAL 1

BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

select * from products WHERE shop = 'Joe''s Shop';

-- TERMINAL 2

BEGIN;

UPDATE products
SET price = 99.99
WHERE product = 'Fanta';

-- TERMINAL 1

select * from products WHERE shop = 'Joe''s Shop';

-- TERMINAL 2

ROLLBACK;

-- TERMINAL 1

select * from products WHERE shop = 'Joe''s Shop';

COMMIT;

-- a) No, PostgreSQL does not allow dirty reads.
-- b) Dirty read means reading uncommitted data.
-- c) READ UNCOMMITTED can produce incorrect results.
-- PostgreSQL treats it as READ COMMITTED.


-- 9) INDEPENDENT EXERCISE 1
-- TRANSFER $200 FROM BOB TO WALLY

DO $$
DECLARE
    bob_balance DECIMAL(10,2);
BEGIN
    SELECT balance INTO bob_balance
    FROM accounts
    WHERE name = 'Bob'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Bob account not found';
    END IF;

    IF bob_balance < 200 THEN
        RAISE EXCEPTION 'Insufficient funds';
    END IF;

    UPDATE accounts
    SET balance = balance - 200
    WHERE name = 'Bob';

    UPDATE accounts
    SET balance = balance + 200
    WHERE name = 'Wally';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Wally account not found';
    END IF;
END $$;

select * from accounts;


-- 10)

BEGIN;

INSERT INTO products (shop, product, price)
VALUES ('Test Shop', 'Test Product', 10.00);

SAVEPOINT first_savepoint;

UPDATE products
SET price = 15.00
WHERE product = 'Test Product';

SAVEPOINT second_savepoint;

DELETE FROM products
WHERE product = 'Test Product';

ROLLBACK TO SAVEPOINT first_savepoint;

COMMIT;

select * from products;

-- Final price = 10.00.


-- 11)

INSERT INTO accounts (name, balance)
VALUES ('Shared Account', 100.00);


BEGIN;

SELECT balance
FROM accounts
WHERE name = 'Shared Account'
FOR UPDATE;

UPDATE accounts
SET balance = balance - 80
WHERE name = 'Shared Account'
AND balance >= 80;

COMMIT;

select * from accounts
WHERE name = 'Shared Account';

-- First withdrawal succeeds.
-- Second withdrawal fails because balance = 20.
-- Row locking prevents simultaneous incorrect withdrawals.


-- 12)

CREATE TABLE sells (
    shop VARCHAR(100),
    product VARCHAR(100),
    price DECIMAL(10,2)
);

INSERT INTO sells (shop, product, price) VALUES
('Shop A', 'Item 1', 10.00),
('Shop A', 'Item 2', 20.00);

-- SALLY: TERMINAL 1

SELECT MAX(price)
FROM sells
WHERE shop = 'Shop A';

-- JOE: TERMINAL 2

UPDATE sells
SET price = 30.00
WHERE product = 'Item 1';

COMMIT;

UPDATE sells
SET price = 40.00
WHERE product = 'Item 2';

COMMIT;

-- SALLY: TERMINAL 1

SELECT MIN(price)
FROM sells
WHERE shop = 'Shop A';

-- MAX = 20, MIN = 30.
-- MAX < MIN.

-- SOLUTION

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;

SELECT MAX(price), MIN(price)
FROM sells
WHERE shop = 'Shop A';

COMMIT;


-- 13)

-- 1)
-- Atomicity: all operations succeed or fail.
-- Consistency: database remains valid.
-- Isolation: transactions do not interfere.
-- Durability: committed changes are permanent.

-- 2)
-- COMMIT saves changes. ROLLBACK cancels changes.

-- 3)
-- SAVEPOINT is used to undo part of a transaction.

-- 4)
-- READ UNCOMMITTED: weakest isolation.
-- READ COMMITTED: sees committed data.
-- REPEATABLE READ: stable transaction snapshot.
-- SERIALIZABLE: strongest isolation.

-- 5)
-- Dirty read means reading uncommitted data.
-- READ UNCOMMITTED allows it in some DBMS.

-- 6)
-- Non-repeatable read means the same row
-- returns different values in repeated queries.

-- 7)
-- Phantom read means new matching rows
-- appear in repeated queries.
-- SERIALIZABLE prevents phantom reads.

-- 8)
-- READ COMMITTED provides better concurrency
-- and usually fewer transaction retries.

-- 9)
-- Transactions protect database consistency
-- during simultaneous operations.

-- 10)
-- Uncommitted changes are rolled back
-- after a database crash.


-- 14) FINAL CHECK

select * from accounts;
select * from products;
select * from sells;
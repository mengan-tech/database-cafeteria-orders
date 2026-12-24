-- Advanced Database Final Project, Team A03 (Cafeteria orders)

-- Owner: HAN MENGAN      Student ID: e20230258

-- Run on Server 1 (the team server), from top to bottom.
-- Run ONE statement at a time and save each result.

USE cafeteria_a03;

-- 3.1 REPORT AND INDEX

-- Step 1. BEFORE the index: the report (canteen 1, one week)
SELECT canteen_id, order_date, COUNT(*) AS total_orders
FROM orders
WHERE canteen_id = 1
  AND order_date BETWEEN '2026-10-01' AND '2026-10-07'
GROUP BY canteen_id, order_date
ORDER BY order_date;

-- Step 2. BEFORE the index: the plan
EXPLAIN
SELECT canteen_id, order_date, COUNT(*) AS total_orders
FROM orders
WHERE canteen_id = 1
  AND order_date BETWEEN '2026-10-01' AND '2026-10-07'
GROUP BY canteen_id, order_date
ORDER BY order_date;

-- Step 3. Add the index (only once)
CREATE INDEX idx_canteen_date ON orders (canteen_id, order_date);

-- Step 4. AFTER the index: the report must be the same
SELECT canteen_id, order_date, COUNT(*) AS total_orders
FROM orders
WHERE canteen_id = 1
  AND order_date BETWEEN '2026-10-01' AND '2026-10-07'
GROUP BY canteen_id, order_date
ORDER BY order_date;

-- Step 4. AFTER the index: the plan
EXPLAIN
SELECT canteen_id, order_date, COUNT(*) AS total_orders
FROM orders
WHERE canteen_id = 1
  AND order_date BETWEEN '2026-10-01' AND '2026-10-07'
GROUP BY canteen_id, order_date
ORDER BY order_date;

-- 3.2 SPLIT THE ORDERS INTO 2 TABLES (SHARDS)

-- Step 1. Make 2 empty tables, then copy the orders into them
DROP TABLE IF EXISTS orders_shard_1, orders_shard_2;
CREATE TABLE orders_shard_1 LIKE orders;
CREATE TABLE orders_shard_2 LIKE orders;

INSERT INTO orders_shard_1 SELECT * FROM orders WHERE canteen_id = 1;
INSERT INTO orders_shard_2 SELECT * FROM orders WHERE canteen_id = 2;

-- Step 2. Show the routing rule
SELECT canteen_id,
       CASE canteen_id
         WHEN 1 THEN 'orders_shard_1'
         WHEN 2 THEN 'orders_shard_2'
       END AS goes_to
FROM canteens;


-- 3.3 CHECK THE SPLIT TABLES


-- Step 1. The two totals must be the same
SELECT COUNT(*) AS original_total FROM orders;

SELECT COUNT(*) AS both_shards
FROM (
  SELECT order_id FROM orders_shard_1
  UNION ALL
  SELECT order_id FROM orders_shard_2
) AS both_tables;

-- Step 2. Canteen 1 report from its own shard (must match 3.1)
SELECT canteen_id, order_date, COUNT(*) AS total_orders
FROM orders_shard_1
WHERE canteen_id = 1
  AND order_date BETWEEN '2026-10-01' AND '2026-10-07'
GROUP BY canteen_id, order_date
ORDER BY order_date;

-- 3.4. uses the terminal, so its commands are not in this file.

-- step 1. run the orders_shard_1 in server 1
SELECT @@hostname, COUNT(*) AS shard_1_orders FROM cafeteria_a03.orders_shard_1;



-- 3.6 COMPARE WITH THE MODULO RULE


-- Step 1. Where do 4 orders go?
SELECT order_id, canteen_id,
       MOD(order_id, 2) AS remainder,
       IF(MOD(order_id, 2) = 1, 'Server 1', 'Server 2') AS goes_to
FROM orders
WHERE order_id IN (1, 2, 3, 4);

-- Step 2. Count the orders on each server
SELECT IF(MOD(order_id, 2) = 1, 'Server 1', 'Server 2') AS server_name,
       SUM(canteen_id = 1) AS canteen_1_orders,
       SUM(canteen_id = 2) AS canteen_2_orders,
       COUNT(*) AS total
FROM orders
GROUP BY server_name
ORDER BY server_name;

-- 3.7 CANTEEN 1 IS TOO BIG: SPLIT IT

-- Step 1. Odd orders go to s1, even orders go to s2
DROP TABLE IF EXISTS canteen_1_s1, canteen_1_s2;
CREATE TABLE canteen_1_s1 LIKE orders_shard_1;
CREATE TABLE canteen_1_s2 LIKE orders_shard_1;

INSERT INTO canteen_1_s1 SELECT * FROM orders_shard_1 WHERE MOD(order_id, 2) = 1;
INSERT INTO canteen_1_s2 SELECT * FROM orders_shard_1 WHERE MOD(order_id, 2) = 0;

SELECT COUNT(*) AS canteen_1_before FROM orders_shard_1;
SELECT COUNT(*) AS s1_orders FROM canteen_1_s1;
SELECT COUNT(*) AS s2_orders FROM canteen_1_s2;

-- Step 2. The canteen 1 report now needs both parts (must match 3.1)
SELECT canteen_id, order_date, COUNT(*) AS total_orders
FROM (
  SELECT canteen_id, order_date FROM canteen_1_s1
  UNION ALL
  SELECT canteen_id, order_date FROM canteen_1_s2
) AS both_parts
WHERE order_date BETWEEN '2026-10-01' AND '2026-10-07'
GROUP BY canteen_id, order_date
ORDER BY order_date;

-- Step 3. The shard map: a list of where everything is
DROP TABLE IF EXISTS shard_map;
CREATE TABLE shard_map (
  table_name  VARCHAR(30) PRIMARY KEY,
  canteen_id  INT NOT NULL,
  server_name VARCHAR(20) NOT NULL
) ENGINE=InnoDB;

INSERT INTO shard_map VALUES
  ('canteen_1_s1', 1, 'Server 1'),
  ('canteen_1_s2', 1, 'Server 1'),
  ('orders_shard_2', 2, 'Server 2');

SELECT * FROM shard_map WHERE canteen_id = 1;


-- 3.8 SPLIT CANTEEN 1 AGAIN: HOW MANY ORDERS MOVE?

-- Way 1. Modulo: from 2 parts to 3 parts
SELECT COUNT(*) AS canteen_1_orders,
       SUM(MOD(order_id, 2) <> MOD(order_id, 3)) AS orders_that_move
FROM orders_shard_1;

-- Way 2. Consistent hashing: s3 takes a small piece from s1 and s2
SELECT CASE
         WHEN position <= 60  THEN '1. From s1 to s3 (moves)'
         WHEN position <= 180 THEN '2. Stays in s1'
         WHEN position <= 240 THEN '3. From s2 to s3 (moves)'
         ELSE '4. Stays in s2'
       END AS what_happens,
       COUNT(*) AS total_orders
FROM (
  SELECT MOD(CRC32(order_id), 360) AS position
  FROM orders_shard_1
) AS circle
GROUP BY what_happens
ORDER BY what_happens;


-- 3.9 REMOVE A SERVER (run once only)


-- Copy s2 back into s1, then count
INSERT INTO canteen_1_s1 SELECT * FROM canteen_1_s2;
SELECT COUNT(*) AS s1_orders FROM canteen_1_s1;

-- Only if the count equals canteen_1_before in 3.7: change the map
DELETE FROM shard_map WHERE table_name = 'canteen_1_s2';
SELECT * FROM shard_map;



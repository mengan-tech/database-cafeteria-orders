-- Name: CHHEM SOPHEA
-- ID: e20230596
-- Group: I4-GIC-A

-- create the database and the first table (testing)

DROP DATABASE IF EXISTS cafeteria_a03;
CREATE DATABASE cafeteria_a03;
USE cafeteria_a03;

CREATE TABLE canteens (
  canteen_id INT PRIMARY KEY,
  canteen_name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

INSERT INTO canteens VALUES (1, 'Main Canteen'), (2, 'Library Canteen');

-- Create the menu and stock tables

CREATE TABLE menu_items (
  item_id INT PRIMARY KEY,
  item_name VARCHAR(50) NOT NULL,
  price DECIMAL(6,2) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE canteen_stock (
  item_id INT NOT NULL,
  canteen_id INT NOT NULL,
  stock_qty INT NOT NULL,
  PRIMARY KEY (item_id, canteen_id),
  FOREIGN KEY (item_id) REFERENCES menu_items (item_id),
  FOREIGN KEY (canteen_id) REFERENCES canteens (canteen_id)
) ENGINE=InnoDB;

INSERT INTO menu_items VALUES
  (1, 'Fried rice', 2.00), (2, 'Noodle soup', 1.75), (3, 'Iced coffee', 1.00);

-- item_id, canteen_id, stock_qty
INSERT INTO canteen_stock VALUES
  (1, 1, 50), (2, 1, 40), (3, 1, 60),
  (1, 2, 45), (2, 2, 35), (3, 2, 5);


-- Create the orders table with 2,000 orders

CREATE TABLE orders (
  order_id INT AUTO_INCREMENT PRIMARY KEY,
  canteen_id INT NOT NULL,
  item_id INT NOT NULL,
  student_code VARCHAR(10) NOT NULL,
  quantity INT NOT NULL,
  order_date DATE NOT NULL,
  FOREIGN KEY (item_id, canteen_id)
    REFERENCES canteen_stock (item_id, canteen_id)
) ENGINE=InnoDB;

SET SESSION cte_max_recursion_depth = 5000;

INSERT INTO orders (canteen_id, item_id, student_code, quantity, order_date)
WITH RECURSIVE seq AS (
  SELECT 1 AS n
  UNION ALL
  SELECT n + 1 FROM seq WHERE n < 2000
)
SELECT IF(n MOD 5 < 3, 1, 2),
       1 + ((n DIV 5) MOD 3),
       CONCAT('S', n MOD 150),
       1 + (n MOD 3),
       DATE_ADD('2026-09-01', INTERVAL ((n - 1) DIV 20) DAY)
FROM seq;

SELECT COUNT(*) FROM orders;


-- Owner: HAN MENGAN      Student ID: e20230258

-- Run on Server 2 (the team server), from top to bottom.
-- Run ONE statement at a time and save each result.

CREATE DATABASE IF NOT EXISTS cafeteria_a03;

CREATE TABLE orders_shard_2 (
  order_id INT AUTO_INCREMENT PRIMARY KEY,
  canteen_id INT NOT NULL,
  item_id INT NOT NULL,
  student_code VARCHAR(10) NOT NULL,
  quantity INT NOT NULL,
  order_date DATE NOT NULL,
  KEY item_id (item_id, canteen_id),
  KEY idx_canteen_date (canteen_id, order_date)
) ENGINE=InnoDB;

-- orders_shard_2 running on server 2
SELECT @@hostname, COUNT(*) AS shard_2_orders FROM cafeteria_a03.orders_shard_2;
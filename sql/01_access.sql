-- Name: CHHEM SOPHEA
-- ID: e20230596
-- Group: I4-GIC-A


-- Make and test the read-only account
DROP USER IF EXISTS 'report_a03'@'%';
CREATE USER 'report_a03'@'%' IDENTIFIED BY 'GIC@e11112222';
GRANT SELECT ON cafeteria_a03.orders TO 'report_a03'@'%';
GRANT SELECT ON cafeteria_a03.canteens TO 'report_a03'@'%';
SHOW GRANTS FOR 'report_a03'@'%';

-- Run as report_a03
SELECT COUNT(*) FROM cafeteria_a03.orders;                         -- should work
UPDATE cafeteria_a03.orders SET quantity = 99 WHERE order_id = 0;  -- should be denied
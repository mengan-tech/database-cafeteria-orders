-- Name:  CHEA Piseth
-- ID:    e20230248
-- Group: I4-GIC-A

-- Creating transcription for ensure the order can be saved or concelled correctly
USE cafeteria_a03;
DROP PROCEDURE IF EXISTS place_order;


DELIMITER $$

CREATE PROCEDURE place_order(
    IN p_canteen INT,
    IN p_item    INT,
    IN p_student VARCHAR(10),
    IN p_qty     INT
)
BEGIN
    -- Stores current available stock for the requested item
    DECLARE v_stock INT;

    -- Safety net: if any SQL error occurs, undo changes and show the error
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Reject quantities that cannot represent a valid order
    IF p_qty <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Quantity must be greater than zero';
    END IF;

    -- 1. Start the transaction
    START TRANSACTION;

    -- 2. Read current stock and lock this row so other orders wait
    SELECT stock_qty INTO v_stock
    FROM canteen_stock
    WHERE item_id = p_item AND canteen_id = p_canteen
    FOR UPDATE;

    -- 3. Insert the new order record
    INSERT INTO orders (canteen_id, item_id, student_code, quantity, order_date)
    VALUES (p_canteen, p_item, p_student, p_qty, CURDATE());

    -- 4. Subtract the ordered quantity from stock
    UPDATE canteen_stock
    SET stock_qty = stock_qty - p_qty
    WHERE item_id = p_item AND canteen_id = p_canteen;

    -- 5. Decide whether to undo both changes or save both permanently
    IF v_stock < p_qty THEN
        ROLLBACK;
        SELECT 'ROLLED BACK' AS result;
    ELSE
        COMMIT;
        SELECT 'COMMITTED' AS result, LAST_INSERT_ID() AS order_id;
    END IF;
END$$

DELIMITER ;

-- Test 1

-- Before
SELECT stock_qty FROM canteen_stock WHERE item_id = 1 AND canteen_id = 1;
SELECT COUNT(*) AS orders_found FROM orders WHERE student_code = 'T001';


CALL place_order(1, 1, 'T001', 2);

-- After
SELECT stock_qty FROM canteen_stock WHERE item_id = 1 AND canteen_id = 1;
SELECT COUNT(*) AS orders_found FROM orders WHERE student_code = 'T001';


-- Test 2
-- Before
SELECT stock_qty FROM canteen_stock WHERE item_id = 3 AND canteen_id = 2;
SELECT COUNT(*) AS orders_found FROM orders WHERE student_code = 'T002';

CALL place_order(2, 3, 'T002', 10);

-- After
SELECT stock_qty FROM canteen_stock WHERE item_id = 3 AND canteen_id = 2;
SELECT COUNT(*) AS orders_found FROM orders WHERE student_code = 'T002';


-- Test 3: invalid quantity
-- Before
SELECT COUNT(*) AS orders_found FROM orders WHERE student_code = 'T003';

-- Should fail with: Quantity must be greater than zero
CALL place_order(1, 1, 'T003', 0);

-- After
SELECT COUNT(*) AS orders_found FROM orders WHERE student_code = 'T003';
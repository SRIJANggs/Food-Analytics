USE food_delivery;

-- Remove existing test data from an earlier run
DELETE FROM Payment
WHERE payment_id = 9002;

DELETE FROM Orders
WHERE order_id = 9002;


-- Remove existing triggers before recreating them
DROP TRIGGER IF EXISTS after_order_delivered;
DROP TRIGGER IF EXISTS after_order_cancelled;
DROP TRIGGER IF EXISTS before_review_insert;


-- Trigger 1: Mark payment successful when an order is delivered
DELIMITER $$

CREATE TRIGGER after_order_delivered
AFTER UPDATE ON Orders
FOR EACH ROW
BEGIN
    IF NEW.status = 'Delivered'
       AND OLD.status <> 'Delivered' THEN

        UPDATE Payment
        SET payment_status = 'Successful'
        WHERE order_id = NEW.order_id;

    END IF;
END$$

DELIMITER ;


-- Trigger 2: Mark payment refunded when an order is cancelled
DELIMITER $$

CREATE TRIGGER after_order_cancelled
AFTER UPDATE ON Orders
FOR EACH ROW
BEGIN
    IF NEW.status = 'Cancelled'
       AND OLD.status <> 'Cancelled' THEN

        UPDATE Payment
        SET payment_status = 'Refunded'
        WHERE order_id = NEW.order_id;

    END IF;
END$$

DELIMITER ;


-- Trigger 3: Reject review ratings outside the range 1 to 5
DELIMITER $$

CREATE TRIGGER before_review_insert
BEFORE INSERT ON Review
FOR EACH ROW
BEGIN
    IF NEW.rating < 1 OR NEW.rating > 5 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Review rating must be between 1 and 5';

    END IF;
END$$

DELIMITER ;


-- Create a test order
INSERT INTO Orders
(
    order_id,
    customer_id,
    restaurant_id,
    partner_id,
    order_date,
    order_time,
    delivery_time,
    status,
    total_amount
)
VALUES
(
    9002,
    1,
    101,
    201,
    '2025-06-11',
    '13:00:00',
    '13:30:00',
    'Pending',
    600.00
);


-- Create a test payment
INSERT INTO Payment
(
    payment_id,
    order_id,
    payment_method,
    payment_status,
    payment_date,
    amount
)
VALUES
(
    9002,
    9002,
    'UPI',
    'Pending',
    '2025-06-11',
    600.00
);


-- Test Trigger 1: Pending payment becomes Successful
UPDATE Orders
SET status = 'Delivered'
WHERE order_id = 9002;

SELECT
    payment_id,
    order_id,
    payment_status,
    amount
FROM Payment
WHERE payment_id = 9002;


-- Test Trigger 2: Successful payment becomes Refunded
UPDATE Orders
SET status = 'Cancelled'
WHERE order_id = 9002;

SELECT
    payment_id,
    order_id,
    payment_status,
    amount
FROM Payment
WHERE payment_id = 9002;


-- Display all triggers
SHOW TRIGGERS;


-- Remove the test payment
DELETE FROM Payment
WHERE payment_id = 9002;

-- Remove the test order
DELETE FROM Orders
WHERE order_id = 9002;


-- Verify that the test records were removed
SELECT *
FROM Payment
WHERE payment_id = 9002;

SELECT *
FROM Orders
WHERE order_id = 9002;
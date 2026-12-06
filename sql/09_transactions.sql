USE food_delivery;

-- End any unfinished transaction from an earlier test
ROLLBACK;

-- Remove previous transaction test payment if it exists
DELETE FROM Payment
WHERE payment_id = 9001;

-- Remove previous transaction test order if it exists
DELETE FROM Orders
WHERE order_id = 9001;


-- Create a dedicated test order
-- This order is used only for transaction testing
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
    9001,
    1,
    101,
    201,
    '2025-06-10',
    '12:00:00',
    '12:30:00',
    'Pending',
    500.00
);


-- Check the test order
SELECT
    order_id,
    customer_id,
    restaurant_id,
    status,
    total_amount
FROM Orders
WHERE order_id = 9001;


-- Demonstrate ROLLBACK
-- The status change will be cancelled
START TRANSACTION;

UPDATE Orders
SET status = 'Confirmed'
WHERE order_id = 9001;

-- Check the temporary change
SELECT
    order_id,
    status,
    total_amount
FROM Orders
WHERE order_id = 9001;

-- Undo the transaction
ROLLBACK;


-- Verify that the original status is restored
SELECT
    order_id,
    status,
    total_amount
FROM Orders
WHERE order_id = 9001;


-- Demonstrate COMMIT
-- The status change will be permanently saved
START TRANSACTION;

UPDATE Orders
SET status = 'Confirmed'
WHERE order_id = 9001;

COMMIT;


-- Verify the committed change
SELECT
    order_id,
    status,
    total_amount
FROM Orders
WHERE order_id = 9001;


-- Demonstrate SAVEPOINT
START TRANSACTION;

-- First change
UPDATE Orders
SET status = 'Pending'
WHERE order_id = 9001;

-- Create a savepoint
SAVEPOINT order_change_1;

-- Second change
UPDATE Orders
SET total_amount = 550.00
WHERE order_id = 9001;

-- Check both changes
SELECT
    order_id,
    status,
    total_amount
FROM Orders
WHERE order_id = 9001;


-- Roll back only the second change
ROLLBACK TO SAVEPOINT order_change_1;

-- Check the result
SELECT
    order_id,
    status,
    total_amount
FROM Orders
WHERE order_id = 9001;


-- Roll back the remaining transaction changes
ROLLBACK;


-- Verify that the committed values are restored
SELECT
    order_id,
    status,
    total_amount
FROM Orders
WHERE order_id = 9001;


-- Create a test payment
-- The payment is used to demonstrate transaction control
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
    9001,
    9001,
    'UPI',
    'Pending',
    '2025-06-10',
    500.00
);


-- Check the test payment
SELECT
    payment_id,
    order_id,
    payment_method,
    payment_status,
    amount
FROM Payment
WHERE payment_id = 9001;


-- Demonstrate a payment transaction
START TRANSACTION;

UPDATE Payment
SET payment_status = 'Successful'
WHERE payment_id = 9001;

-- Check the temporary payment change
SELECT
    payment_id,
    order_id,
    payment_status,
    amount
FROM Payment
WHERE payment_id = 9001;

-- Permanently save the payment update
COMMIT;


-- Verify the committed payment change
SELECT
    payment_id,
    order_id,
    payment_status,
    amount
FROM Payment
WHERE payment_id = 9001;


-- Check the transaction isolation level
SELECT @@transaction_isolation;


-- Remove the test payment
DELETE FROM Payment
WHERE payment_id = 9001;


-- Remove the test order
DELETE FROM Orders
WHERE order_id = 9001;


-- Verify that the test payment was removed
SELECT *
FROM Payment
WHERE payment_id = 9001;


-- Verify that the test order was removed
SELECT *
FROM Orders
WHERE order_id = 9001;
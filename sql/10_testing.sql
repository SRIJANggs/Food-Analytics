USE food_delivery;

-- Check that the database is selected correctly
SELECT DATABASE();


-- Check the number of records in each main table
SELECT 'Customer' AS table_name, COUNT(*) AS record_count
FROM Customer

UNION ALL

SELECT 'Restaurant', COUNT(*)
FROM Restaurant

UNION ALL

SELECT 'Menu_Item', COUNT(*)
FROM Menu_Item

UNION ALL

SELECT 'Delivery_Partner', COUNT(*)
FROM Delivery_Partner

UNION ALL

SELECT 'Orders', COUNT(*)
FROM Orders

UNION ALL

SELECT 'Order_Item', COUNT(*)
FROM Order_Item

UNION ALL

SELECT 'Payment', COUNT(*)
FROM Payment

UNION ALL

SELECT 'Review', COUNT(*)
FROM Review;


-- Check for customers with missing names or emails
SELECT *
FROM Customer
WHERE name IS NULL
   OR email IS NULL;


-- Check for restaurants with invalid ratings
SELECT *
FROM Restaurant
WHERE rating < 0
   OR rating > 5;


-- Check for menu items with invalid prices
SELECT *
FROM Menu_Item
WHERE price <= 0;


-- Check for orders with invalid total amounts
SELECT *
FROM Orders
WHERE total_amount < 0;


-- Check for orders with invalid statuses
SELECT *
FROM Orders
WHERE status NOT IN
(
    'Delivered',
    'Cancelled',
    'Pending',
    'Confirmed'
);


-- Check for invalid order customer references
SELECT o.*
FROM Orders o
LEFT JOIN Customer c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;


-- Check for invalid order restaurant references
SELECT o.*
FROM Orders o
LEFT JOIN Restaurant r
    ON o.restaurant_id = r.restaurant_id
WHERE r.restaurant_id IS NULL;


-- Check for invalid delivery partner references
-- NULL partner_id is allowed for orders without a partner
SELECT o.*
FROM Orders o
LEFT JOIN Delivery_Partner d
    ON o.partner_id = d.partner_id
WHERE o.partner_id IS NOT NULL
  AND d.partner_id IS NULL;


-- Check for invalid order item references
SELECT oi.*
FROM Order_Item oi
LEFT JOIN Orders o
    ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;


-- Check for invalid menu item references
SELECT oi.*
FROM Order_Item oi
LEFT JOIN Menu_Item m
    ON oi.item_id = m.item_id
WHERE m.item_id IS NULL;


-- Check for invalid payment order references
SELECT p.*
FROM Payment p
LEFT JOIN Orders o
    ON p.order_id = o.order_id
WHERE o.order_id IS NULL;


-- Check for invalid review order references
SELECT rv.*
FROM Review rv
LEFT JOIN Orders o
    ON rv.order_id = o.order_id
WHERE o.order_id IS NULL;


-- Check for invalid review customer references
SELECT rv.*
FROM Review rv
LEFT JOIN Customer c
    ON rv.customer_id = c.customer_id
WHERE c.customer_id IS NULL;


-- Check for invalid review ratings
SELECT *
FROM Review
WHERE rating < 1
   OR rating > 5;


-- Check whether Order_Item totals match Orders totals
-- This identifies orders where the stored total differs
-- from the calculated item total
SELECT
    o.order_id,
    o.total_amount AS stored_total,
    SUM(oi.quantity * oi.unit_price) AS calculated_total
FROM Orders o
INNER JOIN Order_Item oi
    ON o.order_id = oi.order_id
GROUP BY
    o.order_id,
    o.total_amount
HAVING o.total_amount <> SUM(oi.quantity * oi.unit_price);


-- Check whether any order has no order items
SELECT o.*
FROM Orders o
LEFT JOIN Order_Item oi
    ON o.order_id = oi.order_id
WHERE oi.order_id IS NULL;


-- Check for duplicate customer emails
SELECT
    email,
    COUNT(*) AS email_count
FROM Customer
GROUP BY email
HAVING COUNT(*) > 1;


-- Check for duplicate restaurant names
SELECT
    name,
    COUNT(*) AS restaurant_count
FROM Restaurant
GROUP BY name
HAVING COUNT(*) > 1;


-- Check order status distribution
SELECT
    status,
    COUNT(*) AS total_orders
FROM Orders
GROUP BY status
ORDER BY total_orders DESC;


-- Check payment status distribution
SELECT
    payment_status,
    COUNT(*) AS total_payments
FROM Payment
GROUP BY payment_status
ORDER BY total_payments DESC;


-- Check review rating distribution
SELECT
    rating,
    COUNT(*) AS total_reviews
FROM Review
GROUP BY rating
ORDER BY rating DESC;


-- Verify the customer order view
SELECT *
FROM customer_order_details
LIMIT 10;


-- Verify the restaurant performance view
SELECT *
FROM restaurant_performance
ORDER BY total_revenue DESC
LIMIT 10;


-- Verify the customer spending view
SELECT *
FROM customer_spending
ORDER BY total_spent DESC
LIMIT 10;


-- Verify the delivery partner performance view
SELECT *
FROM delivery_partner_performance
ORDER BY average_delivery_minutes
LIMIT 10;


-- Verify the complete order details view
SELECT *
FROM complete_order_details
LIMIT 10;


-- Verify the order status summary view
SELECT *
FROM order_status_summary;


-- Verify the payment summary view
SELECT *
FROM payment_summary;


-- Verify the restaurant revenue view
SELECT *
FROM restaurant_revenue
ORDER BY total_revenue DESC;


-- Verify the customer order summary view
SELECT *
FROM customer_order_summary
ORDER BY delivered_spending DESC
LIMIT 10;


-- Verify the restaurant review summary view
SELECT *
FROM restaurant_review_summary
ORDER BY average_review_rating DESC;


-- Display indexes created on Orders
SHOW INDEX FROM Orders;


-- Display indexes created on Customer
SHOW INDEX FROM Customer;


-- Display indexes created on Restaurant
SHOW INDEX FROM Restaurant;


-- Display indexes created on Order_Item
SHOW INDEX FROM Order_Item;


-- Display indexes created on Review
SHOW INDEX FROM Review;


-- Check the execution plan for a customer order search
EXPLAIN
SELECT *
FROM Orders
WHERE customer_id = 1;


-- Check the execution plan for a restaurant order search
EXPLAIN
SELECT *
FROM Orders
WHERE restaurant_id = 101;


-- Check the execution plan for delivered orders
EXPLAIN
SELECT *
FROM Orders
WHERE status = 'Delivered';


-- Check the transaction isolation level
SELECT @@transaction_isolation;


-- Check the database engine used by the main tables
SELECT
    TABLE_NAME,
    ENGINE
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'food_delivery'
ORDER BY TABLE_NAME;
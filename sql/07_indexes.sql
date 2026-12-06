USE food_delivery;

-- 1) Create an index on customer email
-- Purpose: Improve searches using customer email
CREATE INDEX idx_customer_email
ON Customer(email);

-- Test customer email index
SELECT *
FROM Customer
WHERE email = 'customer1@gmail.com';


-- 2) Create an index on restaurant location
-- Purpose: Improve restaurant searches by location
CREATE INDEX idx_restaurant_location
ON Restaurant(location);

-- Test restaurant location index
SELECT *
FROM Restaurant
WHERE location = 'Vellore';


-- 3) Create an index on restaurant cuisine
-- Purpose: Improve restaurant searches by cuisine
CREATE INDEX idx_restaurant_cuisine
ON Restaurant(cuisine);

-- Test restaurant cuisine index
SELECT *
FROM Restaurant
WHERE cuisine = 'Indian';


-- 4) Create an index on customer_id in Orders
-- Purpose: Improve queries that find orders of a customer
CREATE INDEX idx_orders_customer
ON Orders(customer_id);

-- Test customer index
SELECT *
FROM Orders
WHERE customer_id = 1;


-- 5) Create an index on restaurant_id in Orders
-- Purpose: Improve queries that find orders for a restaurant
CREATE INDEX idx_orders_restaurant
ON Orders(restaurant_id);

-- Test restaurant index
SELECT *
FROM Orders
WHERE restaurant_id = 101;


-- 6) Create an index on order status
-- Purpose: Improve filtering of orders by status
CREATE INDEX idx_orders_status
ON Orders(status);

-- Test status index
SELECT *
FROM Orders
WHERE status = 'Delivered';


-- 7) Create an index on order date
-- Purpose: Improve date-based queries and analytics
CREATE INDEX idx_orders_date
ON Orders(order_date);

-- Test date index
SELECT *
FROM Orders
WHERE order_date >= '2025-01-01';


-- 8) Create a composite index on customer_id and order_date
-- Purpose: Improve queries that filter by both customer and date
CREATE INDEX idx_orders_customer_date
ON Orders(customer_id, order_date);

-- Test composite index
SELECT *
FROM Orders
WHERE customer_id = 1
AND order_date >= '2025-01-01';


-- 9) Create an index on Order_Item order_id
-- Purpose: Improve retrieval of items belonging to an order
CREATE INDEX idx_order_item_order
ON Order_Item(order_id);

-- Test order item index
SELECT *
FROM Order_Item
WHERE order_id = 5001;


-- 10) Create an index on Review customer_id
-- Purpose: Improve searches for reviews written by a customer
CREATE INDEX idx_review_customer
ON Review(customer_id);

-- Test review index
SELECT *
FROM Review
WHERE customer_id = 1;


-- Display indexes on Customer
SHOW INDEX FROM Customer;

-- Display indexes on Restaurant
SHOW INDEX FROM Restaurant;

-- Display indexes on Orders
SHOW INDEX FROM Orders;

-- Display indexes on Order_Item
SHOW INDEX FROM Order_Item;

-- Display indexes on Review
SHOW INDEX FROM Review;


-- Check the query execution plan
-- Purpose: See how MySQL executes a customer order query
EXPLAIN
SELECT *
FROM Orders
WHERE customer_id = 1;


-- Check the query execution plan for restaurant orders
EXPLAIN
SELECT *
FROM Orders
WHERE restaurant_id = 101;
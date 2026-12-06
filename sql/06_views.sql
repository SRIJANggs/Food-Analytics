USE food_delivery;


-- VIEW 1: Customer Order Details
-- Purpose: Display customer information along with their orders.

CREATE OR REPLACE VIEW customer_order_details AS
SELECT
    o.order_id,
    c.customer_id,
    c.name AS customer_name,
    c.email,
    o.order_date,
    o.order_time,
    o.status,
    o.total_amount
FROM Orders o
INNER JOIN Customer c
    ON o.customer_id = c.customer_id;


-- Test View 1
SELECT * FROM customer_order_details;



-- VIEW 2: Restaurant Performance
-- Purpose: Show order count, revenue and average order value
--          for each restaurant.

CREATE OR REPLACE VIEW restaurant_performance AS
SELECT
    r.restaurant_id,
    r.name AS restaurant_name,
    r.cuisine,
    r.location,
    r.rating,
    COUNT(o.order_id) AS total_orders,
    SUM(o.total_amount) AS total_revenue,
    AVG(o.total_amount) AS average_order_value
FROM Restaurant r
LEFT JOIN Orders o
    ON r.restaurant_id = o.restaurant_id
    AND o.status = 'Delivered'
GROUP BY
    r.restaurant_id,
    r.name,
    r.cuisine,
    r.location,
    r.rating;


-- Test View 2
SELECT * 
FROM restaurant_performance
ORDER BY total_revenue DESC;



-- VIEW 3: Customer Spending Analysis
-- Purpose: Calculate the total amount spent by each customer.

CREATE OR REPLACE VIEW customer_spending AS
SELECT
    c.customer_id,
    c.name AS customer_name,
    COUNT(o.order_id) AS total_orders,
    SUM(o.total_amount) AS total_spent,
    AVG(o.total_amount) AS average_order_value
FROM Customer c
LEFT JOIN Orders o
    ON c.customer_id = o.customer_id
    AND o.status = 'Delivered'
GROUP BY
    c.customer_id,
    c.name;


-- Test View 3
SELECT *
FROM customer_spending
ORDER BY total_spent DESC;



-- VIEW 4: Delivery Partner Performance
-- Purpose: Analyze the performance of delivery partners.

CREATE OR REPLACE VIEW delivery_partner_performance AS
SELECT
    d.partner_id,
    d.name AS partner_name,
    COUNT(o.order_id) AS total_deliveries,
    ROUND(
        AVG(
            TIME_TO_SEC(
                TIMEDIFF(o.delivery_time, o.order_time)
            ) / 60
        ),
        2
    ) AS average_delivery_minutes
FROM Delivery_Partner d
LEFT JOIN Orders o
    ON d.partner_id = o.partner_id
    AND o.status = 'Delivered'
GROUP BY
    d.partner_id,
    d.name;


-- Test View 4
SELECT *
FROM delivery_partner_performance
ORDER BY average_delivery_minutes ASC;



-- VIEW 5: Order Details with Restaurant and Customer
-- Purpose: Create a reusable report containing complete
--          order information.

CREATE OR REPLACE VIEW complete_order_details AS
SELECT
    o.order_id,
    c.name AS customer_name,
    r.name AS restaurant_name,
    r.cuisine,
    o.order_date,
    o.order_time,
    o.status,
    o.total_amount
FROM Orders o
INNER JOIN Customer c
    ON o.customer_id = c.customer_id
INNER JOIN Restaurant r
    ON o.restaurant_id = r.restaurant_id;


-- Test View 5
SELECT *
FROM complete_order_details
ORDER BY order_date DESC;



-- VIEW 6: Order Status Summary
-- Purpose: Summarize the number of orders and total amount
--          for each order status.

CREATE OR REPLACE VIEW order_status_summary AS
SELECT
    status,
    COUNT(*) AS total_orders,
    SUM(total_amount) AS total_amount,
    AVG(total_amount) AS average_order_value
FROM Orders
GROUP BY status;


-- Test View 6
SELECT *
FROM order_status_summary
ORDER BY total_orders DESC;


-- VIEW 7: Payment Summary
-- Purpose: Analyze payments by payment method and status.

CREATE OR REPLACE VIEW payment_summary AS
SELECT
    payment_method,
    payment_status,
    COUNT(*) AS total_payments,
    SUM(amount) AS total_amount,
    AVG(amount) AS average_payment
FROM Payment
GROUP BY
    payment_method,
    payment_status;


-- Test View 7
SELECT *
FROM payment_summary
ORDER BY total_amount DESC;



-- VIEW 8: Restaurant Revenue Ranking
-- Purpose: Create a reusable revenue report for restaurants.


CREATE OR REPLACE VIEW restaurant_revenue AS
SELECT
    r.restaurant_id,
    r.name AS restaurant_name,
    SUM(o.total_amount) AS total_revenue
FROM Restaurant r
INNER JOIN Orders o
    ON r.restaurant_id = o.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY
    r.restaurant_id,
    r.name;


-- Test View 8
SELECT *
FROM restaurant_revenue
ORDER BY total_revenue DESC;


-- VIEW 9: Customer Order Summary
-- Purpose: Show the number of orders and spending
--          for every customer.


CREATE OR REPLACE VIEW customer_order_summary AS
SELECT
    c.customer_id,
    c.name AS customer_name,
    COUNT(o.order_id) AS total_orders,
    SUM(
        CASE
            WHEN o.status = 'Delivered'
            THEN o.total_amount
            ELSE 0
        END
    ) AS delivered_spending
FROM Customer c
LEFT JOIN Orders o
    ON c.customer_id = o.customer_id
GROUP BY
    c.customer_id,
    c.name;


-- Test View 9
SELECT *
FROM customer_order_summary
ORDER BY delivered_spending DESC;



-- VIEW 10: Restaurant Review Summary
-- Purpose: Combine restaurant information with customer
--          review statistics.


CREATE OR REPLACE VIEW restaurant_review_summary AS
SELECT
    r.restaurant_id,
    r.name AS restaurant_name,
    r.rating AS restaurant_rating,
    COUNT(rv.review_id) AS total_reviews,
    AVG(rv.rating) AS average_review_rating
FROM Restaurant r
LEFT JOIN Orders o
    ON r.restaurant_id = o.restaurant_id
LEFT JOIN Review rv
    ON o.order_id = rv.order_id
GROUP BY
    r.restaurant_id,
    r.name,
    r.rating;


-- Test View 10
SELECT *
FROM restaurant_review_summary
ORDER BY average_review_rating DESC;



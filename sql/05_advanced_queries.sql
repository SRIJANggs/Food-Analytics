USE food_delivery;


-- QUERY 1: Restaurants with revenue above average restaurant revenue
-- Purpose: Find restaurants performing better than the average.

WITH restaurant_revenue AS
(
    SELECT
        restaurant_id,
        SUM(total_amount) AS revenue
    FROM Orders
    WHERE status = 'Delivered'
    GROUP BY restaurant_id
)
SELECT
    restaurant_id,
    revenue
FROM restaurant_revenue
WHERE revenue >
(
    SELECT AVG(revenue)
    FROM restaurant_revenue
)
ORDER BY revenue DESC;



-- QUERY 2: Customers who have placed more orders than average
-- Purpose: Identify highly active customers.

WITH customer_orders AS
(
    SELECT
        customer_id,
        COUNT(*) AS total_orders
    FROM Orders
    GROUP BY customer_id
)
SELECT
    customer_id,
    total_orders
FROM customer_orders
WHERE total_orders >
(
    SELECT AVG(total_orders)
    FROM customer_orders
)
ORDER BY total_orders DESC;



-- QUERY 3: Categorize orders based on order value
-- Purpose: Classify orders as Low, Medium or High value.

SELECT
    order_id,
    customer_id,
    total_amount,
    CASE
        WHEN total_amount < 300 THEN 'Low Value'
        WHEN total_amount BETWEEN 300 AND 700 THEN 'Medium Value'
        ELSE 'High Value'
    END AS order_category
FROM Orders
ORDER BY total_amount DESC;



-- QUERY 4: Count orders by order-value category
-- Purpose: Analyze the distribution of low, medium and high-value orders.


SELECT
    CASE
        WHEN total_amount < 300 THEN 'Low Value'
        WHEN total_amount BETWEEN 300 AND 700 THEN 'Medium Value'
        ELSE 'High Value'
    END AS order_category,
    COUNT(*) AS total_orders
FROM Orders
GROUP BY
    CASE
        WHEN total_amount < 300 THEN 'Low Value'
        WHEN total_amount BETWEEN 300 AND 700 THEN 'Medium Value'
        ELSE 'High Value'
    END
ORDER BY total_orders DESC;



-- QUERY 5: Rank restaurants by revenue
-- Purpose: Rank restaurants from highest to lowest revenue.
-- Uses the RANK() window function.

WITH restaurant_revenue AS
(
    SELECT
        r.restaurant_id,
        r.name AS restaurant_name,
        SUM(o.total_amount) AS revenue
    FROM Restaurant r
    INNER JOIN Orders o
        ON r.restaurant_id = o.restaurant_id
    WHERE o.status = 'Delivered'
    GROUP BY r.restaurant_id, r.name
)
SELECT
    restaurant_id,
    restaurant_name,
    revenue,
    RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM restaurant_revenue
ORDER BY revenue_rank;



-- QUERY 6: Rank customers by total spending
-- Purpose: Identify the highest-spending customers.


WITH customer_spending AS
(
    SELECT
        c.customer_id,
        c.name AS customer_name,
        SUM(o.total_amount) AS total_spent
    FROM Customer c
    INNER JOIN Orders o
        ON c.customer_id = o.customer_id
    WHERE o.status = 'Delivered'
    GROUP BY c.customer_id, c.name
)
SELECT
    customer_id,
    customer_name,
    total_spent,
    RANK() OVER (ORDER BY total_spent DESC) AS spending_rank
FROM customer_spending
ORDER BY spending_rank;



-- QUERY 7: Top 3 restaurants by revenue
-- Purpose: Display the three highest-revenue restaurants.


WITH restaurant_revenue AS
(
    SELECT
        r.restaurant_id,
        r.name AS restaurant_name,
        SUM(o.total_amount) AS revenue
    FROM Restaurant r
    INNER JOIN Orders o
        ON r.restaurant_id = o.restaurant_id
    WHERE o.status = 'Delivered'
    GROUP BY r.restaurant_id, r.name
),
ranked_restaurants AS
(
    SELECT
        restaurant_id,
        restaurant_name,
        revenue,
        RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
    FROM restaurant_revenue
)
SELECT
    restaurant_id,
    restaurant_name,
    revenue,
    revenue_rank
FROM ranked_restaurants
WHERE revenue_rank <= 3
ORDER BY revenue_rank;


-- QUERY 8: Running total of daily revenue
-- Purpose: Calculate cumulative revenue over time.

WITH daily_revenue AS
(
    SELECT
        order_date,
        SUM(total_amount) AS daily_revenue
    FROM Orders
    WHERE status = 'Delivered'
    GROUP BY order_date
)
SELECT
    order_date,
    daily_revenue,
    SUM(daily_revenue) OVER
    (
        ORDER BY order_date
    ) AS running_revenue
FROM daily_revenue
ORDER BY order_date;


-- QUERY 9: Average order value for each restaurant
-- Purpose: Compare the average spending per order across restaurants.

SELECT
    r.restaurant_id,
    r.name AS restaurant_name,
    COUNT(o.order_id) AS total_orders,
    AVG(o.total_amount) AS average_order_value
FROM Restaurant r
INNER JOIN Orders o
    ON r.restaurant_id = o.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY r.restaurant_id, r.name
ORDER BY average_order_value DESC;



-- QUERY 10: Customers with their first and last order dates
-- Purpose: Understand customer ordering activity over time.

SELECT
    c.customer_id,
    c.name AS customer_name,
    MIN(o.order_date) AS first_order_date,
    MAX(o.order_date) AS last_order_date,
    COUNT(o.order_id) AS total_orders
FROM Customer c
INNER JOIN Orders o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name
ORDER BY total_orders DESC;



-- QUERY 11: Monthly revenue analysis
-- Purpose: Calculate total delivered revenue for each month.

SELECT
    YEAR(order_date) AS order_year,
    MONTH(order_date) AS order_month,
    SUM(total_amount) AS monthly_revenue,
    COUNT(order_id) AS total_orders
FROM Orders
WHERE status = 'Delivered'
GROUP BY
    YEAR(order_date),
    MONTH(order_date)
ORDER BY
    order_year,
    order_month;



-- QUERY 12: Monthly revenue with month-over-month comparison
-- Purpose: Compare revenue between consecutive months.


WITH monthly_revenue AS
(
    SELECT
        YEAR(order_date) AS order_year,
        MONTH(order_date) AS order_month,
        SUM(total_amount) AS revenue
    FROM Orders
    WHERE status = 'Delivered'
    GROUP BY
        YEAR(order_date),
        MONTH(order_date)
)
SELECT
    order_year,
    order_month,
    revenue,
    LAG(revenue) OVER
    (
        ORDER BY order_year, order_month
    ) AS previous_month_revenue,
    revenue -
    LAG(revenue) OVER
    (
        ORDER BY order_year, order_month
    ) AS revenue_change
FROM monthly_revenue
ORDER BY order_year, order_month;



-- QUERY 13: Restaurant performance with rating
-- Purpose: Compare restaurant revenue, orders and rating.

SELECT
    r.restaurant_id,
    r.name AS restaurant_name,
    r.rating,
    COUNT(o.order_id) AS total_orders,
    SUM(o.total_amount) AS total_revenue,
    AVG(o.total_amount) AS average_order_value
FROM Restaurant r
INNER JOIN Orders o
    ON r.restaurant_id = o.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY
    r.restaurant_id,
    r.name,
    r.rating
ORDER BY total_revenue DESC;



-- QUERY 14: Delivery partner performance ranking
-- Purpose: Rank delivery partners based on number of deliveries.

WITH partner_performance AS
(
    SELECT
        d.partner_id,
        d.name AS partner_name,
        COUNT(o.order_id) AS total_deliveries
    FROM Delivery_Partner d
    INNER JOIN Orders o
        ON d.partner_id = o.partner_id
    WHERE o.status = 'Delivered'
    GROUP BY d.partner_id, d.name
)
SELECT
    partner_id,
    partner_name,
    total_deliveries,
    RANK() OVER
    (
        ORDER BY total_deliveries DESC
    ) AS delivery_rank
FROM partner_performance
ORDER BY delivery_rank;



-- QUERY 15: Delivery time performance
-- Purpose: Calculate average delivery time for each delivery partner.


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
INNER JOIN Orders o
    ON d.partner_id = o.partner_id
WHERE o.status = 'Delivered'
GROUP BY d.partner_id, d.name
ORDER BY average_delivery_minutes ASC;


-- =====================================================================
-- New Wheels - SQL Project Solution Queries
-- Author    : Adeyemi (Jamex2007@gmail.com)
-- Date      : 22 May 2026
-- Database  : new_wheels (MySQL 8.x)
-- Schema    : customer_t, order_t, product_t, shipper_t
-- =====================================================================

USE new_wheels;

-- =====================================================================
-- Q1. Total number of customers who have placed orders and their
--     distribution across states.
-- =====================================================================

-- Q1a) Total number of distinct customers who have placed at least one order
SELECT COUNT(DISTINCT c.customer_id) AS total_customers_with_orders
FROM   customer_t  c
JOIN   order_t     o ON c.customer_id = o.customer_id;

-- Q1b) Distribution of customers across states
SELECT  c.state,
        COUNT(DISTINCT c.customer_id) AS customer_count
FROM    customer_t c
JOIN    order_t    o ON c.customer_id = o.customer_id
GROUP BY c.state
ORDER BY customer_count DESC, c.state;


-- =====================================================================
-- Q2. Top 5 vehicle makers preferred by the customers.
-- =====================================================================

SELECT  p.vehicle_maker,
        COUNT(DISTINCT o.customer_id) AS customer_count
FROM    product_t p
JOIN    order_t   o ON p.product_id = o.product_id
GROUP BY p.vehicle_maker
ORDER BY customer_count DESC
LIMIT 5;


-- =====================================================================
-- Q3. Most preferred vehicle maker in each state (rank-based).
-- =====================================================================

WITH state_maker_counts AS (
    SELECT  c.state,
            p.vehicle_maker,
            COUNT(DISTINCT o.customer_id) AS customer_count
    FROM    customer_t c
    JOIN    order_t    o ON c.customer_id = o.customer_id
    JOIN    product_t  p ON o.product_id  = p.product_id
    GROUP BY c.state, p.vehicle_maker
),
ranked_makers AS (
    SELECT  state,
            vehicle_maker,
            customer_count,
            RANK() OVER (PARTITION BY state
                         ORDER BY customer_count DESC) AS maker_rank
    FROM    state_maker_counts
)
SELECT  state,
        vehicle_maker,
        customer_count
FROM    ranked_makers
WHERE   maker_rank = 1
ORDER BY state;


-- =====================================================================
-- Q4. Overall average customer rating and average rating per quarter.
--     Mapping: Very Bad = 1, Bad = 2, Okay = 3, Good = 4, Very Good = 5
-- =====================================================================

-- Q4a) Overall average rating
SELECT  ROUND(AVG(rating_numeric), 2) AS overall_avg_rating
FROM   (
        SELECT  CASE customer_feedback
                     WHEN 'Very Bad'  THEN 1
                     WHEN 'Bad'       THEN 2
                     WHEN 'Okay'      THEN 3
                     WHEN 'Good'      THEN 4
                     WHEN 'Very Good' THEN 5
                END AS rating_numeric
        FROM    order_t
       ) AS feedback_scored;

-- Q4b) Average rating per quarter
SELECT  quarter_number,
        ROUND(AVG(rating_numeric), 2) AS avg_rating
FROM   (
        SELECT  quarter_number,
                CASE customer_feedback
                     WHEN 'Very Bad'  THEN 1
                     WHEN 'Bad'       THEN 2
                     WHEN 'Okay'      THEN 3
                     WHEN 'Good'      THEN 4
                     WHEN 'Very Good' THEN 5
                END AS rating_numeric
        FROM    order_t
       ) AS feedback_scored
GROUP BY quarter_number
ORDER BY quarter_number;


-- =====================================================================
-- Q5. Percentage distribution of feedback by quarter.
-- =====================================================================

SELECT  quarter_number,
        ROUND(100.0 * SUM(CASE WHEN customer_feedback = 'Very Bad'  THEN 1 ELSE 0 END) / COUNT(*), 2) AS very_bad_pct,
        ROUND(100.0 * SUM(CASE WHEN customer_feedback = 'Bad'       THEN 1 ELSE 0 END) / COUNT(*), 2) AS bad_pct,
        ROUND(100.0 * SUM(CASE WHEN customer_feedback = 'Okay'      THEN 1 ELSE 0 END) / COUNT(*), 2) AS okay_pct,
        ROUND(100.0 * SUM(CASE WHEN customer_feedback = 'Good'      THEN 1 ELSE 0 END) / COUNT(*), 2) AS good_pct,
        ROUND(100.0 * SUM(CASE WHEN customer_feedback = 'Very Good' THEN 1 ELSE 0 END) / COUNT(*), 2) AS very_good_pct,
        COUNT(*)                                                                                       AS total_orders
FROM    order_t
GROUP BY quarter_number
ORDER BY quarter_number;


-- =====================================================================
-- Q6. Trend of the number of orders by quarter.
-- =====================================================================

SELECT  quarter_number,
        COUNT(order_id) AS total_orders
FROM    order_t
GROUP BY quarter_number
ORDER BY quarter_number;


-- =====================================================================
-- Q7. Net revenue generated by the company and the quarter-over-quarter
--     percentage change in net revenue.
--     Net Revenue = SUM(quantity * vehicle_price * (1 - discount))
-- =====================================================================

WITH quarterly_revenue AS (
    SELECT  quarter_number,
            ROUND(SUM(quantity * vehicle_price * (1 - discount)), 2) AS net_revenue
    FROM    order_t
    GROUP BY quarter_number
)
SELECT  quarter_number,
        net_revenue,
        LAG(net_revenue) OVER (ORDER BY quarter_number) AS prev_quarter_revenue,
        ROUND( (net_revenue - LAG(net_revenue) OVER (ORDER BY quarter_number))
               / LAG(net_revenue) OVER (ORDER BY quarter_number) * 100, 2)
                                                       AS qoq_pct_change
FROM    quarterly_revenue
ORDER BY quarter_number;


-- =====================================================================
-- Q8. Trend of net revenue and number of orders by quarter.
-- =====================================================================

SELECT  quarter_number,
        COUNT(order_id)                                            AS total_orders,
        ROUND(SUM(quantity * vehicle_price * (1 - discount)), 2)   AS net_revenue
FROM    order_t
GROUP BY quarter_number
ORDER BY quarter_number;


-- =====================================================================
-- Q9. Average discount offered for different types of credit cards.
-- =====================================================================

SELECT  c.credit_card_type,
        ROUND(AVG(o.discount), 4) AS avg_discount
FROM    customer_t c
JOIN    order_t    o ON c.customer_id = o.customer_id
GROUP BY c.credit_card_type
ORDER BY avg_discount DESC;


-- =====================================================================
-- Q10. Average time (in days) to ship the placed orders for each quarter.
--      MySQL: use DATEDIFF(ship_date, order_date).
--      SQLite playground equivalent shown in comment below.
-- =====================================================================

-- ---- MySQL ----
SELECT  quarter_number,
        ROUND(AVG(DATEDIFF(ship_date, order_date)), 2) AS avg_days_to_ship
FROM    order_t
GROUP BY quarter_number
ORDER BY quarter_number;

-- ---- SQLite Playground equivalent (use julianday) ----
-- SELECT  quarter_number,
--         ROUND(AVG(julianday(ship_date) - julianday(order_date)), 2) AS avg_days_to_ship
-- FROM    order_t
-- GROUP BY quarter_number
-- ORDER BY quarter_number;

-- =====================================================================
-- End of solution file
-- =====================================================================

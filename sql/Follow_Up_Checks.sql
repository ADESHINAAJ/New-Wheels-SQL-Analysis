-- =====================================================================
-- New Wheels - Follow-up Checks
-- Database  : new_wheels (MySQL 8.x)
-- Added after submission. The ten solution queries describe what changed
-- in 2018. These checks test the explanations given for those changes.
-- =====================================================================

USE new_wheels;

-- =====================================================================
-- F1. Did discounts change during the year?
--     Q9 averages discount by credit card type, which hides the change.
-- =====================================================================

SELECT  quarter_number,
        COUNT(*)                                                          AS orders,
        ROUND(100 * AVG(discount), 1)                                     AS avg_discount_pct,
        ROUND(SUM(quantity * vehicle_price) / COUNT(*))                   AS list_value_per_order,
        ROUND(SUM(quantity * vehicle_price * (1 - discount)) / COUNT(*))  AS net_revenue_per_order
FROM    order_t
GROUP BY quarter_number
ORDER BY quarter_number;


-- =====================================================================
-- F2. How much of the revenue fall since Q1 comes from fewer orders,
--     cheaper baskets and deeper discounts?
--     Net revenue = orders x list value per order x share kept after
--     discount. Logs turn that product into a sum, so the three parts
--     add up to 100%.
-- =====================================================================

WITH parts AS (
    SELECT  quarter_number,
            COUNT(*)                                                  AS orders,
            SUM(quantity * vehicle_price) / COUNT(*)                  AS list_per_order,
            SUM(quantity * vehicle_price * (1 - discount))
              / SUM(quantity * vehicle_price)                         AS share_kept,
            SUM(quantity * vehicle_price * (1 - discount))            AS net_revenue
    FROM    order_t
    GROUP BY quarter_number
)
SELECT  q.quarter_number,
        ROUND(100 * (q.net_revenue / q1.net_revenue - 1), 1)                                  AS revenue_change_pct,
        ROUND(100 * LN(q.orders / q1.orders) / LN(q.net_revenue / q1.net_revenue), 1)         AS from_fewer_orders_pct,
        ROUND(100 * LN(q.list_per_order / q1.list_per_order)
                  / LN(q.net_revenue / q1.net_revenue), 1)                                    AS from_basket_value_pct,
        ROUND(100 * LN(q.share_kept / q1.share_kept)
                  / LN(q.net_revenue / q1.net_revenue), 1)                                    AS from_discounts_pct
FROM    parts q
JOIN    parts q1 ON q1.quarter_number = 1
WHERE   q.quarter_number > 1
ORDER BY q.quarter_number;


-- =====================================================================
-- F3. Are slower orders rated lower?
--     MySQL has no CORR(), so the Pearson formula is written out.
--     Quarter 0 is all orders together.
-- =====================================================================

WITH scored AS (
    SELECT  quarter_number,
            DATEDIFF(ship_date, order_date) AS days_to_ship,
            CASE customer_feedback
                 WHEN 'Very Bad'  THEN 1
                 WHEN 'Bad'       THEN 2
                 WHEN 'Okay'      THEN 3
                 WHEN 'Good'      THEN 4
                 WHEN 'Very Good' THEN 5
            END                             AS rating
    FROM    order_t
),
grouped AS (
    SELECT  0 AS quarter_number, days_to_ship, rating FROM scored
    UNION ALL
    SELECT  quarter_number, days_to_ship, rating FROM scored
)
SELECT  quarter_number,
        COUNT(*) AS orders,
        ROUND( (AVG(days_to_ship * rating) - AVG(days_to_ship) * AVG(rating))
               / (STDDEV_POP(days_to_ship) * STDDEV_POP(rating)), 2)      AS correlation
FROM    grouped
GROUP BY quarter_number
ORDER BY quarter_number;


-- =====================================================================
-- F4. Can shippers be compared with each other?
-- =====================================================================

SELECT  COUNT(*)            AS shippers_used,
        MAX(shipper_orders) AS most_orders_for_one_shipper
FROM   (SELECT shipper_id, COUNT(*) AS shipper_orders
        FROM   order_t
        GROUP BY shipper_id) AS per_shipper;


-- =====================================================================
-- F5. In how many states is each maker ranked first (Q3), and in how
--     many is it first without a tie?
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
            RANK() OVER (PARTITION BY state ORDER BY customer_count DESC) AS maker_rank
    FROM    state_maker_counts
),
first_places AS (
    SELECT  state,
            vehicle_maker,
            COUNT(*) OVER (PARTITION BY state) AS makers_in_first_place
    FROM    ranked_makers
    WHERE   maker_rank = 1
)
SELECT  vehicle_maker,
        COUNT(*)                        AS states_ranked_first,
        SUM(makers_in_first_place = 1)  AS states_first_without_tie
FROM    first_places
GROUP BY vehicle_maker
ORDER BY states_ranked_first DESC, vehicle_maker
LIMIT 5;

-- =====================================================================
-- End of follow-up checks
-- =====================================================================

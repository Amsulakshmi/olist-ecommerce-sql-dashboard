-- ============================================================
-- Olist Brazilian E-Commerce: SQL analysis (SQLite)
-- Business question: where does the business make its money, and is
-- delivery performance hurting customer satisfaction?
-- Revenue = item price (freight excluded). Currency: Brazilian Real (R$).
-- ============================================================


-- ------------------------------------------------------------
-- Block 1: Executive KPIs
-- Question: how big is the business?
-- Excludes canceled and unavailable orders.
-- ------------------------------------------------------------
SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue,
    ROUND(SUM(oi.freight_value), 2) AS total_freight,
    ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi
    ON o.order_id = oi.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable');


-- ------------------------------------------------------------
-- Block 2: Monthly revenue trend and month-over-month growth
-- Question: how is revenue changing over time?
-- Uses a CTE and the LAG window function.
-- Limited to Jan 2017 - Aug 2018 (other months have too few orders).
-- ------------------------------------------------------------
WITH monthly AS (
    SELECT
        strftime('%Y-%m', o.order_purchase_timestamp) AS order_month,
        COUNT(DISTINCT o.order_id) AS total_orders,
        ROUND(SUM(oi.price), 2) AS revenue
    FROM olist_orders_dataset o
    JOIN olist_order_items_dataset oi
        ON o.order_id = oi.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp < '2018-09-01'
    GROUP BY order_month
)
SELECT
    order_month,
    total_orders,
    revenue,
    LAG(revenue) OVER (ORDER BY order_month) AS prev_month_revenue,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY order_month))
          / LAG(revenue) OVER (ORDER BY order_month), 2) AS mom_growth_pct
FROM monthly
ORDER BY order_month;


-- ------------------------------------------------------------
-- Block 3: Top 10 categories by revenue, with average review score
-- Question: which categories earn the most, and are customers happy?
-- Reviews are averaged per order first so revenue is not double counted.
-- ------------------------------------------------------------
WITH order_reviews_agg AS (
    SELECT order_id, AVG(review_score) AS avg_review_score
    FROM olist_order_reviews_dataset
    GROUP BY order_id
)
SELECT
    COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
    COUNT(DISTINCT oi.order_id) AS orders,
    ROUND(SUM(oi.price), 2) AS revenue,
    ROUND(AVG(r.avg_review_score), 2) AS avg_review_score
FROM olist_order_items_dataset oi
JOIN olist_orders_dataset o
    ON oi.order_id = o.order_id
LEFT JOIN olist_products_dataset p
    ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name
LEFT JOIN order_reviews_agg r
    ON o.order_id = r.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;


-- ------------------------------------------------------------
-- Block 4: Repeat vs one-time customers (delivered orders only)
-- Question: do customers come back?
-- customer_unique_id identifies the real person; customer_id changes per order.
-- Uses a CTE and window functions over aggregates.
-- ------------------------------------------------------------
WITH customer_summary AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        ROUND(SUM(oi.price + oi.freight_value), 2) AS total_spend
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c
        ON o.customer_id = c.customer_id
    JOIN olist_order_items_dataset oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    CASE WHEN order_count > 1 THEN 'Repeat' ELSE 'One-time' END AS customer_type,
    COUNT(*) AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers,
    ROUND(SUM(total_spend), 2) AS total_spend,
    ROUND(100.0 * SUM(total_spend) / SUM(SUM(total_spend)) OVER (), 2) AS pct_of_spend
FROM customer_summary
GROUP BY customer_type;


-- ------------------------------------------------------------
-- Block 5: Delivery days and late delivery % by customer state
-- Question: where is delivery slow?
-- Late = delivered after the estimated delivery date.
-- States with fewer than 100 delivered orders are excluded.
-- ------------------------------------------------------------
SELECT
    c.customer_state,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(julianday(o.order_delivered_customer_date)
            - julianday(o.order_purchase_timestamp)), 1) AS avg_delivery_days,
    ROUND(100.0 * SUM(CASE WHEN o.order_delivered_customer_date
                                > o.order_estimated_delivery_date
                           THEN 1 ELSE 0 END) / COUNT(*), 1) AS late_pct
FROM olist_orders_dataset o
JOIN olist_customers_dataset c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_customer_date <> ''
GROUP BY c.customer_state
HAVING COUNT(*) >= 100
ORDER BY avg_delivery_days DESC;


-- ------------------------------------------------------------
-- Block 5b: Do late deliveries get worse reviews?
-- Question: what does a late delivery cost in customer satisfaction?
-- Note: this shows an association, not proof of cause.
-- ------------------------------------------------------------
WITH order_reviews_agg AS (
    SELECT order_id, AVG(review_score) AS review_score
    FROM olist_order_reviews_dataset
    GROUP BY order_id
)
SELECT
    CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
         THEN 'Late' ELSE 'On time' END AS delivery_status,
    COUNT(*) AS orders,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM olist_orders_dataset o
JOIN order_reviews_agg r
    ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_customer_date <> ''
GROUP BY delivery_status;

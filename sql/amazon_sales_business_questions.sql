/* =====================================================================
   AMAZON SALES ANALYTICS — SQL BUSINESS ANALYSIS (FY 2024-25)
   Table  : amazon_sales  (import amazon_sales_final.csv)
   Grain  : one row = one product line in an order
   Works in MySQL 8+, PostgreSQL and SQLite (uses CTEs + window functions)

   MySQL import: Workbench → right-click your schema → Table Data Import
   Wizard → choose amazon_sales_final.csv → table name amazon_sales.
   ===================================================================== */

-- Optional: create the table yourself before importing (MySQL)
CREATE TABLE IF NOT EXISTS amazon_sales (
    order_id VARCHAR(25), order_datetime_ist DATETIME, order_date DATE,
    order_year INT, order_month INT, order_month_name VARCHAR(3), order_year_month VARCHAR(7),
    fy_quarter VARCHAR(2), order_weekday VARCHAR(10), order_hour INT,
    sku VARCHAR(20), product_family VARCHAR(2), is_combo INT, pack_size INT,
    quantity INT, weight_kg DECIMAL(8,2), mrp DECIMAL(10,2), gmv DECIMAL(10,2),
    discount DECIMAL(10,2), discount_pct DECIMAL(6,2), is_discounted INT,
    sales DECIMAL(10,2), gst_amount DECIMAL(10,2), gst_rate VARCHAR(4),
    net_revenue DECIMAL(10,2), shipping_price DECIMAL(10,2), shipping_tax DECIMAL(10,2),
    ship_service_level VARCHAR(10), ship_city VARCHAR(20), ship_state VARCHAR(20),
    ship_state_code VARCHAR(2), ship_postal_code INT, user_type VARCHAR(12),
    acquisition_date DATE, acquisition_month VARCHAR(7),
    flag_acq_after_order INT, flag_bulk_qty INT
);


/* ---------------------------------------------------------------------
   LEVEL 1 — BASIC (aggregation, GROUP BY)
   --------------------------------------------------------------------- */

-- Q1. What are the headline KPIs for the year?
--     Note COUNT(DISTINCT order_id): rows are product lines, not orders.
SELECT
    COUNT(DISTINCT order_id)                         AS total_orders,
    SUM(quantity)                                    AS units_sold,
    ROUND(SUM(gmv), 2)                               AS gmv,
    ROUND(SUM(sales), 2)                             AS sales,
    ROUND(SUM(net_revenue), 2)                       AS net_revenue,
    ROUND(SUM(sales) / COUNT(DISTINCT order_id), 2)  AS avg_order_value,
    ROUND(100.0 * SUM(discount) / SUM(gmv), 2)       AS discount_pct
FROM amazon_sales;

-- Q2. Sales by city and each city's share of total sales.
SELECT
    ship_city,
    COUNT(DISTINCT order_id)                                        AS orders,
    ROUND(SUM(sales), 2)                                            AS sales,
    ROUND(100.0 * SUM(sales) / (SELECT SUM(sales) FROM amazon_sales), 2) AS sales_share_pct
FROM amazon_sales
GROUP BY ship_city
ORDER BY sales DESC;

-- Q3. Top 10 products by sales.
SELECT sku, product_family, SUM(quantity) AS units, ROUND(SUM(sales), 2) AS sales
FROM amazon_sales
GROUP BY sku, product_family
ORDER BY sales DESC
LIMIT 10;

-- Q4. New vs repeat customers: orders, sales and average order value.
SELECT
    user_type,
    COUNT(DISTINCT order_id)                         AS orders,
    ROUND(SUM(sales), 2)                             AS sales,
    ROUND(SUM(sales) / COUNT(DISTINCT order_id), 2)  AS avg_order_value
FROM amazon_sales
GROUP BY user_type
ORDER BY sales DESC;

-- Q5. Sales by financial-year quarter (Q1 = Apr–Jun ... Q4 = Jan–Mar).
SELECT fy_quarter, COUNT(DISTINCT order_id) AS orders, ROUND(SUM(sales), 2) AS sales
FROM amazon_sales
GROUP BY fy_quarter
ORDER BY fy_quarter;

-- Q6. Which hours of the day (IST) get the most orders? Top 5.
SELECT order_hour, COUNT(DISTINCT order_id) AS orders
FROM amazon_sales
GROUP BY order_hour
ORDER BY orders DESC
LIMIT 5;


/* ---------------------------------------------------------------------
   LEVEL 2 — INTERMEDIATE (CASE WHEN, HAVING, subqueries)
   --------------------------------------------------------------------- */

-- Q7. Do discounted lines sell more units or higher value?
SELECT
    CASE WHEN is_discounted = 1 THEN 'Discounted' ELSE 'Full price' END AS price_type,
    COUNT(*)                     AS lines,
    ROUND(AVG(quantity), 2)      AS avg_units,
    ROUND(AVG(sales), 2)         AS avg_line_value,
    ROUND(AVG(discount_pct), 2)  AS avg_discount_pct
FROM amazon_sales
GROUP BY price_type;

-- Q8. Product families with more than ₹1 lakh sales, with discount rate.
SELECT
    product_family,
    ROUND(SUM(sales), 2)                        AS sales,
    ROUND(100.0 * SUM(discount) / SUM(gmv), 2)  AS discount_pct
FROM amazon_sales
GROUP BY product_family
HAVING SUM(sales) > 100000
ORDER BY sales DESC;

-- Q9. Monthly new vs repeat sales side by side (conditional aggregation / pivot).
SELECT
    order_year_month,
    ROUND(SUM(CASE WHEN user_type = 'New User'    THEN sales ELSE 0 END), 2) AS new_user_sales,
    ROUND(SUM(CASE WHEN user_type = 'Repeat User' THEN sales ELSE 0 END), 2) AS repeat_user_sales
FROM amazon_sales
GROUP BY order_year_month
ORDER BY order_year_month;

-- Q10. Basket size: how many orders contain 1, 2, 3+ different products?
SELECT
    CASE WHEN lines = 1 THEN '1 product' WHEN lines = 2 THEN '2 products' ELSE '3+ products' END AS basket,
    COUNT(*)                     AS orders,
    ROUND(AVG(order_value), 2)   AS avg_order_value
FROM (
    SELECT order_id, COUNT(*) AS lines, SUM(sales) AS order_value
    FROM amazon_sales
    GROUP BY order_id
) AS o
GROUP BY basket
ORDER BY basket;

-- Q11. For each SKU, how many lines were bigger than that SKU's own average
--      line value? Shows where bulk/premium purchases happen.
--      (A correlated subquery also works but rescans the table per row — slow;
--       a window function computes each SKU's average in one pass.)
WITH t AS (
    SELECT sku, sales, AVG(sales) OVER (PARTITION BY sku) AS sku_avg
    FROM amazon_sales
)
SELECT sku, COUNT(*) AS above_avg_lines
FROM t
WHERE sales > sku_avg
GROUP BY sku
ORDER BY above_avg_lines DESC
LIMIT 5;


/* ---------------------------------------------------------------------
   LEVEL 3 — ADVANCED (CTEs + window functions) — most asked in interviews
   --------------------------------------------------------------------- */

-- Q12. Month-over-month sales growth % (LAG).
WITH monthly AS (
    SELECT order_year_month, SUM(sales) AS sales
    FROM amazon_sales
    GROUP BY order_year_month
)
SELECT
    order_year_month,
    ROUND(sales, 2)                                                    AS sales,
    ROUND(LAG(sales) OVER (ORDER BY order_year_month), 2)                    AS prev_month_sales,
    ROUND(100.0 * (sales - LAG(sales) OVER (ORDER BY order_year_month))
          / LAG(sales) OVER (ORDER BY order_year_month), 2)                  AS mom_growth_pct
FROM monthly
ORDER BY order_year_month;

-- Q13. Running (cumulative) sales through the financial year.
WITH monthly AS (
    SELECT order_year_month, SUM(sales) AS sales FROM amazon_sales GROUP BY order_year_month
)
SELECT
    order_year_month,
    ROUND(sales, 2)                                       AS sales,
    ROUND(SUM(sales) OVER (ORDER BY order_year_month), 2)       AS running_total
FROM monthly
ORDER BY order_year_month;

-- Q14. Pareto (80/20): which SKUs together make up 80% of sales?
WITH sku_sales AS (
    SELECT sku, SUM(sales) AS sales FROM amazon_sales GROUP BY sku
),
ranked AS (
    SELECT
        sku, sales,
        SUM(sales) OVER (ORDER BY sales DESC) * 100.0
            / SUM(sales) OVER ()                          AS cum_share_pct
    FROM sku_sales
)
SELECT sku, ROUND(sales, 2) AS sales, ROUND(cum_share_pct, 2) AS cum_share_pct
FROM ranked
WHERE cum_share_pct - 100.0 * sales / (SELECT SUM(sales) FROM sku_sales) < 80
ORDER BY sales DESC;

-- Q15. Best-selling product in each city (ROW_NUMBER + PARTITION BY).
WITH city_sku AS (
    SELECT
        ship_city, sku, SUM(sales) AS sales,
        ROW_NUMBER() OVER (PARTITION BY ship_city ORDER BY SUM(sales) DESC) AS rn
    FROM amazon_sales
    GROUP BY ship_city, sku
)
SELECT ship_city, sku, ROUND(sales, 2) AS sales
FROM city_sku
WHERE rn = 1;

-- Q16. Top 3 SKUs within each product family (DENSE_RANK).
WITH fam AS (
    SELECT
        product_family, sku, SUM(sales) AS sales,
        DENSE_RANK() OVER (PARTITION BY product_family ORDER BY SUM(sales) DESC) AS rnk
    FROM amazon_sales
    GROUP BY product_family, sku
)
SELECT product_family, sku, ROUND(sales, 2) AS sales, rnk
FROM fam
WHERE rnk <= 3
ORDER BY product_family, rnk;

-- Q17. Which products grew or declined from Q3 (Oct–Dec) to Q4 (Jan–Mar)?
WITH q AS (
    SELECT
        sku,
        SUM(CASE WHEN fy_quarter = 'Q3' THEN sales ELSE 0 END) AS q3_sales,
        SUM(CASE WHEN fy_quarter = 'Q4' THEN sales ELSE 0 END) AS q4_sales
    FROM amazon_sales
    GROUP BY sku
)
SELECT
    sku, ROUND(q3_sales, 2) AS q3_sales, ROUND(q4_sales, 2) AS q4_sales,
    ROUND(100.0 * (q4_sales - q3_sales) / q3_sales, 2) AS growth_pct
FROM q
WHERE q3_sales > 10000
ORDER BY growth_pct;

-- Q18. Customer acquisition cohorts: sales by the month customers were acquired.
SELECT
    acquisition_month,
    COUNT(DISTINCT order_id)  AS orders,
    ROUND(SUM(sales), 2)      AS sales
FROM amazon_sales
WHERE acquisition_month IS NOT NULL AND acquisition_month <> ''
GROUP BY acquisition_month
ORDER BY acquisition_month;

-- Q19. Each month's share of annual sales and its rank.
WITH monthly AS (
    SELECT order_year_month, SUM(sales) AS sales FROM amazon_sales GROUP BY order_year_month
)
SELECT
    order_year_month,
    ROUND(sales, 2)                                   AS sales,
    ROUND(100.0 * sales / SUM(sales) OVER (), 2)      AS share_of_year_pct,
    RANK() OVER (ORDER BY sales DESC)                 AS sales_rank
FROM monthly
ORDER BY order_year_month;

-- Q20. Data-quality check: bulk lines (10+ units) and impossible acquisition dates.
SELECT 'bulk_qty_lines' AS check_name, COUNT(*) AS rows_found FROM amazon_sales WHERE flag_bulk_qty = 1
UNION ALL
SELECT 'acq_after_order', COUNT(*) FROM amazon_sales WHERE flag_acq_after_order = 1
UNION ALL
SELECT 'unknown_user_type', COUNT(*) FROM amazon_sales WHERE user_type = 'Unknown';

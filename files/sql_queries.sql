-- =====================================================================
-- SQL assignment: SQL_Sales_Dataset_200_Rows
-- Dialect: SQLite (also works in MySQL/PostgreSQL with small date changes)
-- Table `sales` is the flat dataset (200 rows). `customers`, `products`
-- and `orders` are split out of it so JOINs can be practised.
-- =====================================================================

-- ---------- SETUP: normalised tables derived from `sales` ----------
CREATE TABLE customers AS
SELECT ROW_NUMBER() OVER (ORDER BY customer_name) AS customer_id,
       customer_name, region
FROM (SELECT DISTINCT customer_name, region FROM sales);

CREATE TABLE products AS
SELECT ROW_NUMBER() OVER (ORDER BY product_name) AS product_id,
       product_name, category, sub_category
FROM (SELECT DISTINCT product_name, category, sub_category FROM sales);

CREATE TABLE orders AS
SELECT s.order_id, c.customer_id, p.product_id,
       s.order_date, s.quantity, s.unit_price, s.total_price
FROM sales s
JOIN customers c ON c.customer_name = s.customer_name AND c.region = s.region
JOIN products  p ON p.product_name  = s.product_name;

-- ---------- 1. BASIC: SELECT, WHERE, ORDER BY ----------
-- Q1. Orders over 20,000 from the West region, biggest first
SELECT order_id, customer_name, category, total_price
FROM sales
WHERE region = 'West' AND total_price > 20000
ORDER BY total_price DESC;

-- ---------- 2. AGGREGATIONS: SUM, AVG, COUNT, GROUP BY ----------
-- Q2. Revenue, order count and average order value by category
SELECT category,
       COUNT(*)                    AS orders,
       SUM(total_price)            AS total_revenue,
       ROUND(AVG(total_price), 2)  AS avg_order_value
FROM sales
GROUP BY category
ORDER BY total_revenue DESC;

-- Q3. Revenue by region (HAVING keeps regions above 500,000)
SELECT region, COUNT(*) AS orders, SUM(total_price) AS total_revenue
FROM sales
GROUP BY region
HAVING SUM(total_price) > 500000
ORDER BY total_revenue DESC;

-- Q4. Monthly revenue trend
SELECT STRFTIME('%Y-%m', order_date) AS month,
       COUNT(*) AS orders,
       SUM(total_price) AS revenue
FROM sales
GROUP BY month
ORDER BY month;

-- ---------- 3. ASSIGNMENT: TOP CUSTOMERS ----------
-- Q5. Top 10 customers by total spend
-- (each customer has exactly one order in this dataset, so spend = order value)
SELECT customer_name, region,
       COUNT(*)         AS orders,
       SUM(total_price) AS total_spent
FROM sales
GROUP BY customer_name, region
ORDER BY total_spent DESC
LIMIT 10;

-- ---------- 4. ASSIGNMENT: AVERAGE ORDER VALUE ----------
-- Q6. Overall average order value
SELECT ROUND(AVG(total_price), 2) AS avg_order_value,
       MIN(total_price) AS smallest_order,
       MAX(total_price) AS largest_order
FROM sales;

-- Q7. Average order value by region
SELECT region, ROUND(AVG(total_price), 2) AS avg_order_value
FROM sales
GROUP BY region
ORDER BY avg_order_value DESC;

-- ---------- 5. JOINS ----------
-- Q8. Top 5 customers with their category (3-table JOIN)
SELECT c.customer_name, c.region, p.category, p.product_name, o.total_price
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN products  p ON p.product_id  = o.product_id
ORDER BY o.total_price DESC
LIMIT 5;

-- Q9. Revenue by category and sub-category using JOINs
SELECT p.category, p.sub_category,
       COUNT(*) AS orders, SUM(o.total_price) AS revenue
FROM orders o
JOIN products p ON p.product_id = o.product_id
GROUP BY p.category, p.sub_category
ORDER BY revenue DESC
LIMIT 8;

-- Q10. LEFT JOIN: products that were never ordered (0 expected)
SELECT p.product_name
FROM products p
LEFT JOIN orders o ON o.product_id = p.product_id
WHERE o.order_id IS NULL;

-- ---------- 6. SUBQUERIES ----------
-- Q11. Orders above the overall average order value
SELECT COUNT(*) AS orders_above_average
FROM sales
WHERE total_price > (SELECT AVG(total_price) FROM sales);

-- Q12. Highest-value order in each category (correlated subquery)
SELECT s.category, s.order_id, s.customer_name, s.total_price
FROM sales s
WHERE s.total_price = (SELECT MAX(total_price) FROM sales WHERE category = s.category)
ORDER BY s.total_price DESC;

-- Q13. Categories whose average order value beats the overall average
SELECT category, ROUND(AVG(total_price), 2) AS avg_order_value
FROM sales
GROUP BY category
HAVING AVG(total_price) > (SELECT AVG(total_price) FROM sales);

-- ---------- 7. CASE STATEMENTS ----------
-- Q14. Order size bands
SELECT CASE
         WHEN total_price < 5000  THEN '1-Small (<5k)'
         WHEN total_price < 20000 THEN '2-Medium (5k-20k)'
         ELSE                          '3-Large (20k+)'
       END AS order_size,
       COUNT(*) AS orders,
       SUM(total_price) AS revenue,
       ROUND(100.0 * SUM(total_price) / (SELECT SUM(total_price) FROM sales), 1) AS pct_of_revenue
FROM sales
GROUP BY order_size
ORDER BY order_size;

-- Q15. Customer tiers (CASE inside a subquery)
SELECT tier, COUNT(*) AS customers
FROM (SELECT CASE WHEN total_price >= 30000 THEN 'Platinum'
                  WHEN total_price >= 15000 THEN 'Gold'
                  ELSE 'Standard' END AS tier
      FROM sales)
GROUP BY tier
ORDER BY customers DESC;

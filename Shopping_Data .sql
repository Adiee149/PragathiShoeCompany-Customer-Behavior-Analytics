SELECT DB_NAME() AS CurrentDatabase;

SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'customer_shopping_behavior';

SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME LIKE '%shopping%'
   OR TABLE_NAME LIKE '%customer%';

SELECT TOP 10 *
FROM [dbo].[customer_shopping_behavior];

SELECT TOP 10 *
FROM Shopping.dbo.customer_shopping_behavior;

SELECT @@SERVERNAME;

SELECT name
FROM sys.databases;

USE Shopping;

SELECT *
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'ShoppingData';

SELECT TOP 10 * FROM [dbo].[ShoppingData];

SELECT customer_id, age, review_rating
FROM ShoppingData
WHERE review_rating IS NULL;

-- Find all customers who are Young Adults and have made a purchase amount greater than 50.

SELECT customer_id, age_group, purchase_amount
FROM ShoppingData
WHERE age_group = 'Young Adult' AND 
purchase_amount > 50
ORDER BY purchase_amount ASC;

SELECT COUNT(*) AS 'no of customers' FROM (SELECT customer_id, age_group, purchase_amount
FROM ShoppingData
WHERE age_group = 'Young Adult' AND purchase_amount > 50
)
AS t;

SELECT COUNT(customer_id) AS 'no.of customers', age_group
FROM ShoppingData
WHERE age_group = 'Young Adult' AND purchase_amount > 50
GROUP BY age_group;

SELECT 
    age_group,
    purchase_amount,
    COUNT(customer_id) AS [No. of Customers]
FROM dbo.ShoppingData
WHERE age_group = 'Young Adult'
  AND purchase_amount > 50
GROUP BY age_group, purchase_amount;

SELECT category, SUM(purchase_amount) AS 'revenue'
FROM ShoppingData
WHERE previous_purchases > 1
GROUP BY category;

-- 1. Top 5 customers by total spending

SELECT TOP 5 customer_id, SUM(purchase_amount) AS total_spent, COUNT(*) AS purchase_count, AVG(purchase_amount) AS avg_spent
FROM ShoppingData
GROUP BY customer_id
ORDER BY SUM(purchase_amount) DESC;

--2. Revenue and customer count by category, with category ranking

WITH category_stats AS (
SELECT category, COUNT(DISTINCT customer_id) AS no_of_customers, SUM(purchase_amount) AS total_rev, AVG(purchase_amount) AS avg_purchase
FROM ShoppingData
GROUP BY category
)
SELECT category, no_of_customers, total_rev,avg_purchase, RANK() OVER(ORDER BY total_rev DESC) AS revenue_rank
FROM category_stats
ORDER BY revenue_rank;

--3. Find customers whose spending is above the overall average
SELECT customer_id, SUM(purchase_amount) AS total_spent
FROM ShoppingData
GROUP BY customer_id
HAVING SUM(purchase_amount) > (SELECT AVG(total_spent) FROM(
SELECT customer_id, SUM(purchase_amount) total_spent
FROM ShoppingData
GROUP BY customer_id)
AS CustomerTotals
)
ORDER BY total_spent;

--4. Find the highest-spending customer in each category
WITH customer_category AS (
SELECT 
    category, customer_id, SUM(purchase_amount) AS total_Spent
    FROM ShoppingData
    GROUP BY category, customer_id
),
Ranked AS ( 
SELECT *, 
    ROW_NUMBER() OVER(
    PARTITION BY category ORDER BY total_spent DESC) AS rnk
    FROM customer_category
)
SELECT category, customer_id, total_spent
FROM Ranked
WHERE rnk = 1
ORDER BY category;

--5. Compare subscribed vs non-subscribed customers
SELECT
    subscription_status,
    COUNT(DISTINCT customer_id) AS customers,
    SUM(purchase_amount) AS revenue,
    AVG(purchase_amount) AS avg_purchase,
    SUM(purchase_amount) * 100/
        SUM(SUM(purchase_amount)) OVER () AS revenue_percentage
FROM ShoppingData
GROUP BY subscription_status;

-- 6. Find products generating the most revenue
SELECT TOP 10
    item_purchased,
    category,
    COUNT(*) AS purchases,
    SUM(purchase_amount) AS revenue,
    AVG(purchase_amount) AS avg_purchase
FROM dbo.ShoppingData
GROUP BY item_purchased, category
ORDER BY revenue DESC;

--7.Analyze discount effectiveness
SELECT
    discount_applied,
    COUNT(*) AS purchases,
    SUM(purchase_amount) AS revenue,
    AVG(purchase_amount) AS avg_purchase,
    AVG(review_rating) AS avg_rating
FROM dbo.ShoppingData
GROUP BY discount_applied
ORDER BY revenue DESC;

-- 8. Find customers with frequent purchases and high spending
SELECT
    customer_id,
    COUNT(*) AS purchase_count,
    SUM(purchase_amount) AS total_spent,
    AVG(purchase_amount) AS avg_purchase
FROM dbo.ShoppingData
GROUP BY customer_id
HAVING SUM(purchase_amount) > 99
ORDER BY total_spent DESC;

-- 9. Find the best-performing payment method within each category
WITH PaymentStats AS (
    SELECT
        category,
        payment_method,
        COUNT(*) AS transactions,
        SUM(purchase_amount) AS revenue
    FROM dbo.ShoppingData
    GROUP BY category, payment_method
),
Ranked AS (
    SELECT *,
           RANK() OVER (
               PARTITION BY category
               ORDER BY revenue DESC
           ) AS rnk
    FROM PaymentStats
)
SELECT
    category,
    payment_method,
    transactions,
    revenue
FROM Ranked
WHERE rnk = 1
ORDER BY category;

-- 10. Customer segmentation — classify customers by spending
WITH CustomerSpend AS (
    SELECT
        customer_id,
        SUM(purchase_amount) AS total_spent
    FROM dbo.ShoppingData
    GROUP BY customer_id
)
SELECT
    customer_id,
    total_spent,
    CASE
        WHEN total_spent >= 90 THEN 'High Value'
        WHEN total_spent >= 50 THEN 'Medium Value'
        ELSE 'Low Value'
    END AS customer_segment
FROM CustomerSpend
ORDER BY total_spent DESC;
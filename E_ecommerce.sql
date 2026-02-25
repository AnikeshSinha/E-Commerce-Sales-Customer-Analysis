/*
=======================================================================
Project: E-Commerce Data Analysis
Author: [Anikesh Sinha]
Description: Creating a dedicated database for the E-Commerce project.
Purpose: This database will store all tables related to customers,
         orders, Orderdetails, products.
=======================================================================
*/

-- Create a new database to store all ecommerce related tables and data
CREATE DATABASE ecommerce;

-- Switch to the newly created ecommerce database
use ecommerce;

/*
=========================================================================
Section: Table Structure Inspection
Purpose: To understand the schema (columns, datatypes, constraints)
         before performing any analysis or writing joins.
Why Important:
	- Helps in understanding primary & foreign keys
	- Identifies column data types
	- Avoids errors during joins and aggregations
=========================================================================
*/

-- View structure of Customers table
-- Used to understand customer attributes like customer_ID, name, contact details, etc.
DESC Customers;

-- View structure of Orders table
-- Helps identify order-related fields like OrderID, OrderDate, CustomerID (FK), total_amount, etc.
DESC Orders;

-- View structure of OrderDetails table
-- Important for understanding product-level transactional data
-- Contains OrderID, ProductID, Quantity, Price_per_unit
DESC OrderDetails;

-- View structure of Products table
-- Used to examine product information such as ProductID, Name, Category, Price
DESC Products;

/*
=========================================================================
Section: Initial Data Exploration
Purpose: To preview raw data from each table before analysis.
Why Important:
	- Understand data distribution
	- Identify NULL values
	- Verify foreign key relationships
	- Check for duplicates or anomalies
	- Get familiar with actual dataset
=========================================================================
*/

-- Preview first 10 rows for quick inspection

-- Preview all records from Customers table
-- Helps understand customer base and available attributes
SELECT * 
FROM Customers
LIMIT 10;

-- Preview all records from Orders table
-- Used to analyze order dates, customer mapping, and order status
SELECT * 
FROM Orders
LIMIT 10;

-- Preview all records from OrderDetails table
-- Important for understanding product-level transaction data
-- Used later for revenue and quantity analysis
SELECT * 
FROM OrderDetails
LIMIT 10;

-- Preview all records from Products table
-- Helps examine product categories, pricing, and inventory-related data
SELECT * 
FROM Products
LIMIT 10;


/*
=============================================================================
Business Question:
	Which top 3 locations have the highest number of customers?

Objective:
	Identify high customer concentration areas to support
	marketing campaigns, logistics planning, and expansion strategy.

My Logic:
	1. Group customers by location
	2. Count number of customers in each location
	3. Sort in descending order
	4. Return top 3 locations

Query Approach 1 – Using GROUP BY + ORDER BY + LIMIT
=============================================================================
*/

SELECT 
    location,
    COUNT(*) AS Total_customers_per_location    -- Count customers per location
FROM customers
GROUP BY location                     			-- Group records by city/location
ORDER BY Total_customers_per_location DESC      -- Sort highest to lowest
LIMIT 3;                              			-- Return top 3 results

/*
=============================================================================
-- Query Approach 2 – Using Window Function (More Advanced Approach)
=============================================================================

Using Window Function (RANK) to identify Top 3 locations.

Why I Use This?
	- More flexible than LIMIT
	- Useful when handling ties
=============================================================================
*/

SELECT location, 
	Total_customers_per_location
FROM (
    SELECT 
        location,
        COUNT(*) AS Total_customers_per_location,
        RANK() OVER (ORDER BY COUNT(*) DESC) AS location_rank
    FROM customers
    GROUP BY location
) ranked_locations
WHERE location_rank <= 3;

/* ========================= Insights ===================================
Insight 1: Highest Customer Concentration
	Delhi (16 customers) has the highest customer base, indicating strong market presence in this region.

Insight 2: Competitive Secondary Markets
	Chennai (15 customers) is very close to Delhi, showing comparable customer density and strong growth potential.

Insight 3: Emerging Opportunity
	Jaipur (11 customers) ranks third, suggesting a growing but slightly smaller 
	customer cluster compared to the top two cities.
=========================================================================
*/
/*
=========================================================================
Business Question:
	What is the distribution of customers based on 
	the number of orders they have placed?

Objective:
	Understand customer purchase frequency to analyze:
		- Repeat customer behavior
		- Loyalty trends
		- One-time vs returning customers

My Logic:
	1. Count number of orders per customer
	2. Group those counts
	3. Count how many customers fall into each order category

Query Approach 1 : Using Subquery
=========================================================================
*/

SELECT 
    NumberOfOrders,
    COUNT(*) AS CustomerCount  -- Number of customers in each order bucket
FROM
(
    -- Step 1: Count orders per customer
    SELECT 
        customer_id,
        COUNT(*) AS NumberOfOrders
    FROM orders
    GROUP BY customer_id
) AS order_count
GROUP BY NumberOfOrders         -- Step 2: Group by order frequency
ORDER BY NumberOfOrders;        -- Step 3: Sort in ascending order

/*
=========================================================================
Query Approach 2:
	Using CTE (Common Table Expression)

Why Use CTE?
	- Improves readability
	- Easier to extend (e.g., add revenue later)
	- Preferred in large production queries
=========================================================================
*/

WITH customer_order_count AS (
    SELECT 
        customer_id,
        COUNT(*) AS NumberOfOrders
    FROM orders
    GROUP BY customer_id
)
SELECT 
    NumberOfOrders,
    COUNT(*) AS CustomerCount
FROM customer_order_count
GROUP BY NumberOfOrders
ORDER BY NumberOfOrders;

/* ========================= Insights ===================================
26 customers placed only 1 order - High proportion of one-time buyers.

26 customers placed 2 orders - Strong repeat purchase potential.

Very few customers (6+ orders) - Indicates limited high-loyalty customers.

There is opportunity to convert 1-time buyers into repeat customers 
using retention strategies (discounts, loyalty programs).
=========================================================================
*/


/*
=========================================================================
Business Question:
	Identify products where the average ordered quantity is exactly 2,
	and calculate their total revenue.

Objective:
	- Understand consistent ordering behavior
	- Identify revenue contribution of such products
	- Detect mid-volume products with stable demand

Logic:
	1. Group records by product_id
	2. Calculate average quantity per product
	3. Calculate total revenue per product
	4. Filter products where average quantity = 2
    
Approach 1 – Using GROUP BY + HAVING
=========================================================================
*/

SELECT 
    product_id,
    AVG(quantity) AS AvgQuantity,                     -- Average quantity per order
    SUM(quantity * price_per_unit) AS TotalRevenue    -- Total revenue per product
FROM orderdetails
GROUP BY product_id
HAVING AVG(quantity) = 2                              -- Filter products with avg quantity exactly 2
ORDER BY TotalRevenue DESC;                           -- Sort by revenue (highest first)

/*
=========================================================================
Approach 2 – Using CTE:
	Using CTE for better readability and scalability.
=========================================================================
*/

WITH product_metrics AS (
    SELECT 
        product_id,
        AVG(quantity) AS AvgQuantity,
        SUM(quantity * price_per_unit) AS TotalRevenue
    FROM orderdetails
    GROUP BY product_id
)
SELECT 
    product_id,
    AvgQuantity,
    TotalRevenue
FROM product_metrics
WHERE AvgQuantity = 2
ORDER BY TotalRevenue DESC;

/* ========================= Insights ===================================
Product 1 generates significantly higher revenue (1,620,000) 
despite having the same average quantity (2) as Product 8.

This suggests Product 1 premium product has higher price.

Products with stable average quantities can indicate predictable demand patterns.

Product 1 is a stronger revenue contributor and may deserve 
priority in promotions or inventory planning.
=========================================================================
*/

/*
=========================================================================
Business Question:
	For each product category, how many unique customers
	have purchased from it?

Objective:
	- Measure category popularity
	- Identify categories with wider customer appeal
	- Support category-level marketing and inventory decisions

My Logic:
	1. Join Products -> OrderDetails -> Orders
	2. Get customer_id for each purchase
	3. Count DISTINCT customers per category
	4. Sort by highest reach

Approach 1 – Using JOIN + COUNT(DISTINCT)
=========================================================================
*/

SELECT 
    p.category,
    COUNT(DISTINCT o.customer_id) AS unique_customers  -- Count unique buyers per category
FROM products p
JOIN orderdetails od 
    ON od.product_id = p.product_id
JOIN orders o 
    ON o.order_id = od.order_id
GROUP BY p.category
ORDER BY unique_customers DESC;  -- Highest customer reach first

/*
=========================================================================
Approach 2:
	Using CTE for better readability and scalability
=========================================================================
*/

WITH category_customers AS (
    SELECT 
        p.category,
        o.customer_id
    FROM products p
    JOIN orderdetails od 
        ON od.product_id = p.product_id
    JOIN orders o 
        ON o.order_id = od.order_id
)
SELECT 
    category,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM category_customers
GROUP BY category
ORDER BY unique_customers DESC;

/* ========================= Insights ===================================
Electronics (79 customers) has the widest customer reach, 
	indicating strong overall demand and mass appeal.

Wearable Tech (61 customers) also shows strong adoption, 
	suggesting growth potential.

Photography (45 customers) has comparatively narrower appeal, 
	possibly targeting a niche audience.

Electronics category may benefit most from retention 
	strategies due to its broad customer base.
=========================================================================

/*
=========================================================================
Business Question:
	Analyze Month-on-Month (MoM) percentage change in total sales 
	to identify revenue growth trends.

Objective:
	- Track sales performance over time
	- Detect growth spikes and decline periods
	- Support forecasting and business strategy

My Logic:
	1. Convert order_date into Year-Month format
	2. Aggregate total sales per month
	3. Use LAG() window function to get previous month sales
	4. Calculate percentage change
    
Approach 1 – Using CTE + LAG()
=========================================================================
*/

WITH monthly_sales AS (
    SELECT 
        DATE_FORMAT(STR_TO_DATE(order_date,'%Y-%m-%d'),'%Y-%m') AS Month,
        SUM(total_amount) AS TotalSales
    FROM orders
    GROUP BY Month
)
SELECT 
    Month,
    TotalSales,
    ROUND(
        ((TotalSales - LAG(TotalSales) OVER (ORDER BY Month)) 
			/ LAG(TotalSales) OVER (ORDER BY Month)) * 100
		, 2) AS PercentChange
FROM monthly_sales;

/*
=========================================================================
Approach 2:
	Using Subquery instead of CTE
=========================================================================
*/

SELECT 
    Month,
    TotalSales,
    ROUND(
        ((TotalSales - LAG(TotalSales) OVER (ORDER BY Month)) 
        / LAG(TotalSales) OVER (ORDER BY Month)) * 100,
        2 ) AS PercentChange
FROM
(
    SELECT 
        DATE_FORMAT(STR_TO_DATE(order_date,'%Y-%m-%d'),'%Y-%m') AS Month,
        SUM(total_amount) AS TotalSales
    FROM orders
    GROUP BY Month
) AS monthly_sales;

/* ========================= Insights ===================================
April 2023 showed strong growth (+115.97%), 
	indicating successful sales push or seasonal impact.

July 2023 (+146.92%) and December 2023 (+141.01%) 
	show major revenue spikes - possibly festival or promotional seasons.

Significant declines in October (-48.86%) and February 2024 (-74.53%) 
	indicate demand drop or incomplete month data.

Sales trend appears volatile, suggesting strong seasonal influence.
=========================================================================
*/

/*
=========================================================================
Business Question:
	Analyze Month-on-Month change in Average Order Value (AOV).

Objective:
	- Measure how much customers spend per order each month
	- Detect impact of pricing, promotions, or bundling strategies
	- Identify months with high-value purchasing behavior

My Logic:
	1. Extract Year-Month from order_date
	2. Calculate average order value per month
	3. Use LAG() to compare with previous month
	4. Compute month-on-month change
    
Approach 1 – Using CTE + LAG()
=========================================================================
*/
SELECT * FROM orders LIMIT 10; 


WITH avg_sales AS (
    SELECT 
        DATE_FORMAT(order_date, '%Y-%m') AS Month,
        AVG(total_amount) AS AvgOrderValue
    FROM orders
    GROUP BY Month
)
SELECT 
    Month,
    AvgOrderValue,
    ROUND(AvgOrderValue - LAG(AvgOrderValue) OVER (ORDER BY Month),
        2) AS ChangeInValue
FROM avg_sales
ORDER BY Month;   -- Chronological order is better for trend analysis

/*
============================================================
Approach 2: Using Subquery + Percentage Change
	Calculate Month-on-Month Percentage Change in AOV
============================================================
*/

SELECT 
    Month,
    AvgOrderValue,
    ROUND((
            (AvgOrderValue 
            - LAG(AvgOrderValue) OVER (ORDER BY Month))
            / LAG(AvgOrderValue) OVER (ORDER BY Month)
        ) * 100, 
	2 ) AS PercentChange
FROM
(
    SELECT 
        DATE_FORMAT(order_date, '%Y-%m') AS Month,
        AVG(total_amount) AS AvgOrderValue
    FROM orders
    GROUP BY Month
) AS avg_sales
ORDER BY Month;

/* ========================= Insights ===================================
December 2023 recorded the highest increase in AOV, indicating premium or bulk purchases.

Several months show strong volatility, suggesting seasonal buying behavior.

February 2024 shows a sharp decline, possibly due to partial month data or reduced demand.

Promotions and bundling strategies appear to influence AOV fluctuations significantly.
=========================================================================
*/

/*
=========================================================================
Business Question:
	Which products have the highest turnover rate
	(based on order frequency)?

Objective:
	- Identify high-demand products
	- Support inventory restocking strategy
	- Detect fast-moving SKUs

My Logic:
	1. Group orderdetails by product_id
	2. Count number of order occurrences per product
	3. Sort in descending order
	4. Select top 5 fast-moving products
    
Approach 1 – Using COUNT(*)
=========================================================================
*/
SELECT * FROM orderdetails LIMIT 10;

SELECT 
    product_id,
    COUNT(*) AS SalesFrequency   -- Number of times product appears in orders
FROM orderdetails
GROUP BY product_id
ORDER BY SalesFrequency DESC
LIMIT 5;

/*
=========================================================================
Approach 2: Using SUM(quantity)
	Calculate turnover using total quantity sold
	instead of order frequency.

Why Better?
	- Reflects actual units sold
	- More accurate for inventory planning
=========================================================================
*/

SELECT 
    product_id,
    SUM(quantity) AS TotalUnitsSold   -- Total units sold per product
FROM orderdetails
GROUP BY product_id
ORDER BY TotalUnitsSold DESC
LIMIT 5;


/* ========================= Insights ===================================
Product 7 has the highest turnover frequency (78 orders), indicating strongest demand.

Products 3 and 4 show similar demand levels (68 orders each).

These products likely require frequent restocking.

They may also represent key revenue-driving SKUs.
=========================================================================
*/

/*
=========================================================================
Business Question:
	Identify products purchased by less than 40% of the total
	customer base (Low Engagement Products).

Objective:
	- Detect products with limited customer reach
	- Identify inventory mismatch risks
	- Support product repositioning or promotional strategy

My Logic:
	1. Join Products -> OrderDetails -> Orders -> Customers
	2. Count DISTINCT customers per product
	3. Compare against 40% of total customer base
	4. Filter products below threshold
    
Approach 1 – Using HAVING + Subquery
=========================================================================
*/

SELECT * FROM products LIMIT 10;
SELECT * FROM orders LIMIT 10;
SELECT * FROM orderdetails LIMIT 10;
SELECT * FROM customers LIMIT 10;

SELECT 
    p.product_id,
    p.name AS ProductName,
    COUNT(DISTINCT c.customer_id) AS UniqueCustomerCount
FROM products p
JOIN orderdetails od 
    ON od.product_id = p.product_id
JOIN orders o 
    ON o.order_id = od.order_id
JOIN customers c 
    ON c.customer_id = o.customer_id
GROUP BY p.product_id, p.name
HAVING COUNT(DISTINCT c.customer_id) < 
       0.4 * (SELECT COUNT(DISTINCT customer_id) FROM customers);

/*
=========================================================================
Approach 2:
	Using CTE to calculate total customers first
=========================================================================
*/

WITH total_customers AS (
    SELECT COUNT(DISTINCT customer_id) AS total_count
    FROM customers
),
product_engagement AS (
    SELECT 
        p.product_id,
        p.name,
        COUNT(DISTINCT o.customer_id) AS UniqueCustomerCount
    FROM products p
    JOIN orderdetails od 
        ON od.product_id = p.product_id
    JOIN orders o 
        ON o.order_id = od.order_id
    GROUP BY p.product_id, p.name
)
SELECT 
    pe.product_id,
    pe.name,
    pe.UniqueCustomerCount
FROM product_engagement pe
CROSS JOIN total_customers tc
WHERE pe.UniqueCustomerCount < 0.4 * tc.total_count;

/* ========================= Insights ===================================
Smartphone 6" and Wireless Earbuds were purchased by less than 40% of the total customer base.

These products show limited customer penetration compared to others.

Possible reasons:
	Niche pricing
	High competition
	Insufficient marketing

These SKUs may require promotional campaigns or pricing adjustments to improve engagement.
=========================================================================
*/

/*
=========================================================================
Business Question:
	Analyze month-on-month new customer acquisition.

Objective:
	- Measure customer base growth over time
	- Evaluate marketing effectiveness
	- Identify expansion or slowdown periods

My Logic:
	1. Find each customer's first purchase date
	2. Extract Year-Month of first purchase
	3. Count new customers per month
    
Approach 1 – Using CTE
=========================================================================
*/

SELECT * 
FROM orders 
LIMIT 10;
-- -----------------------------

WITH first_purchase AS (
    SELECT 
        customer_id,
        DATE_FORMAT(MIN(order_date), '%Y-%m') AS FirstPurchaseMonth
    FROM orders
    GROUP BY customer_id
)
SELECT 
    FirstPurchaseMonth,
    COUNT(*) AS TotalNewCustomers
FROM first_purchase
GROUP BY FirstPurchaseMonth
ORDER BY FirstPurchaseMonth;

/*
=========================================================================
Approach 2:
	Using Subquery to calculate first purchase month
=========================================================================
*/

SELECT 
    FirstPurchaseMonth,
    COUNT(*) AS TotalNewCustomers
FROM
(
    SELECT 
        customer_id,
        DATE_FORMAT(MIN(order_date), '%Y-%m') AS FirstPurchaseMonth
    FROM orders
    GROUP BY customer_id
) AS first_purchase
GROUP BY FirstPurchaseMonth
ORDER BY FirstPurchaseMonth;

/* ========================= Insights ===================================
April 2023 recorded the highest customer acquisition (18 new customers), 
	indicating a strong marketing or launch period.

Customer growth declines steadily after mid-2023, 
	suggesting reduced marketing effectiveness or market saturation.

Very low acquisition in late 2023 and early 2024 indicates potential slowdown.

Business may need renewed acquisition campaigns to sustain growth momentum.
=========================================================================
*/

/*
=========================================================================
Business Question:
	Identify top 3 peak sales months based on total revenue.

Objective:
	- Detect high-demand periods
	- Support inventory & workforce planning
	- Prepare marketing campaigns around peak months

My Logic:
	1. Extract Year-Month from order_date
	2. Calculate total revenue per month
	3. Sort months by highest revenue
	4. Select top 3 peak months
    
Approach 1 – Using GROUP BY + ORDER BY + LIMIT
=========================================================================
*/

SELECT * 
FROM orders 
LIMIT 10;
-- -----------------------------

SELECT 
    DATE_FORMAT(order_date, '%Y-%m') AS Month,
    SUM(total_amount) AS TotalSales
FROM orders
GROUP BY Month
ORDER BY TotalSales DESC
LIMIT 3;

/*
=========================================================================
Approach 2:
	Use RANK() to identify peak months.
	This handles ties and is more flexible than LIMIT.
=========================================================================
*/

WITH monthly_sales AS (
    SELECT 
        DATE_FORMAT(order_date, '%Y-%m') AS Month,
        SUM(total_amount) AS TotalSales
    FROM orders
    GROUP BY Month
)
SELECT 
    Month,
    TotalSales
FROM
(
    SELECT 
        Month,
        TotalSales,
        RANK() OVER (ORDER BY TotalSales DESC) AS SalesRank
    FROM monthly_sales
) ranked_sales
WHERE SalesRank <= 3;

/* ========================= Insights ===================================
September 2023 recorded the highest revenue, indicating a major sales spike.

December 2023 also shows strong performance, likely due to seasonal/festive demand.

July 2023 ranks third, suggesting mid-year sales push or promotional campaigns.

These months should be prioritized for inventory stocking and marketing investments.
=========================================================================
*/


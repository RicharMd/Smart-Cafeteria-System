-- 1. Time-Based Sales & Rating Analysis
SELECT 
  t.year,
  t.month,
  SUM(fs.total_sales) AS total_sales,
  AVG(fs.feedback_rating) AS avg_rating
FROM Fact_Sales fs
JOIN Dim_Time t ON fs.time_id = t.time_id
GROUP BY t.year, t.month
ORDER BY t.year, t.month;

-- Adds WITH ROLLUP to generate subtotals for each year and a grand total (NULL values in year/month indicate aggregated totals).
SELECT 
  t.year,
  t.month,
  SUM(fs.total_sales) AS total_sales,
  AVG(fs.feedback_rating) AS avg_rating
FROM Fact_Sales fs
JOIN Dim_Time t ON fs.time_id = t.time_id
GROUP BY t.year, t.month WITH ROLLUP
ORDER BY t.year, t.month;

-- 2. Cafeteria Location Metrics
SELECT 
  c.location,
  SUM(fs.total_sales) AS total_sales,
  COUNT(DISTINCT fs.stall_id) AS active_stalls,
  AVG(s.stall_rating) AS avg_stall_rating
FROM Fact_Sales fs
JOIN Dim_Stall s ON fs.stall_id = s.stall_id
JOIN Dim_Cafeteria c ON s.cafeteria_id = c.cafeteria_id
GROUP BY c.location;

-- 3. Service Type & Dish Category Analysis
SELECT 
  s.service_type,
  d.category,
  SUM(fs.quantity) AS total_quantity,
  SUM(fs.total_sales) AS total_revenue
FROM Fact_Sales fs
JOIN Dim_Stall s ON fs.stall_id = s.stall_id
JOIN Dim_Dish d ON fs.dish_id = d.dish_id
GROUP BY s.service_type, d.category;

-- 4. Top 10 High-Rated Dishes by Revenue Top 10 High-Rated Dishes by Revenue
SELECT 
  d.dish_name,
  d.category,
  SUM(fs.quantity) AS total_sold,
  SUM(fs.total_sales) AS total_revenue,
  d.dish_rating
FROM Fact_Sales fs
JOIN Dim_Dish d ON fs.dish_id = d.dish_id
WHERE d.dish_rating >= 4
GROUP BY d.dish_name, d.category, d.dish_rating
ORDER BY total_revenue DESC
LIMIT 10;

-- 5. Payment Method & Day of Week Trends
SELECT 
  p.payment_method,
  t.day_of_week,
  SUM(fs.total_sales) AS total_sales,
  COUNT(*) AS transactions 
FROM Fact_Sales fs
JOIN Dim_Payment p ON fs.payment_id = p.payment_id
JOIN Dim_Time t ON fs.time_id = t.time_id
GROUP BY p.payment_method, t.day_of_week;

-- 6. Monthly Financial Summary
SELECT 
  c.location,
  t.year,
  t.month,
  SUM(ff.daily_income) AS monthly_income,
  SUM(ff.daily_expenditure) AS monthly_expense,
  SUM(ff.net_profit) AS monthly_profit
FROM Fact_Finance ff
JOIN Dim_Cafeteria c ON ff.cafeteria_id = c.cafeteria_id
JOIN Dim_Time t ON ff.time_id = t.time_id
GROUP BY c.location, t.year, t.month
ORDER BY t.year, t.month, monthly_profit;

-- 7. Sales vs. Cafeteria Capacity
SELECT 
  c.location,
  c.seating_capacity,
  COUNT(DISTINCT fs.time_id) AS operating_days,
  SUM(fs.total_sales)/c.seating_capacity AS sales_per_seat
FROM Fact_Sales fs
JOIN Dim_Stall s ON fs.stall_id = s.stall_id
JOIN Dim_Cafeteria c ON s.cafeteria_id = c.cafeteria_id
GROUP BY c.location, c.seating_capacity;





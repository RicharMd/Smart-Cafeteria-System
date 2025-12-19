-- Dim_Time
INSERT INTO Dim_Time (date, day_of_week, month, year)
SELECT 
  dates.date,
  DAYNAME(dates.date),
  MONTH(dates.date),
  YEAR(dates.date)
FROM (
  SELECT DISTINCT record_date AS date FROM Finance
  UNION
  SELECT DISTINCT DATE(order_time) FROM `Order`
) dates
WHERE NOT EXISTS (
  SELECT 1 FROM Dim_Time dt 
  WHERE dt.date = dates.date
);

-- Dim_Cafeteria
INSERT INTO Dim_Cafeteria (cafeteria_id, location, seating_capacity, opening_hours, cafeteria_rating)
SELECT cafeteria_id, location, seating_capacity, opening_hours, cafeteria_rating
FROM Cafeteria
ON DUPLICATE KEY UPDATE
  location = VALUES(location),
  seating_capacity = VALUES(seating_capacity),
  opening_hours = VALUES(opening_hours),
  cafeteria_rating = VALUES(cafeteria_rating);

-- Dim_Stall
INSERT INTO Dim_Stall
SELECT 
  s.stall_id,
  s.cafeteria_id,
  s.stall_name,
  s.service_type,
  s.stall_rating
FROM Stall s
ON DUPLICATE KEY UPDATE
  stall_name = VALUES(stall_name),
  service_type = VALUES(service_type),
  stall_rating = VALUES(stall_rating);

-- Dim_Dish
INSERT INTO Dim_Dish
SELECT 
  dish_id,
  dish_name,
  category,
  dish_rating
FROM Dish
ON DUPLICATE KEY UPDATE
  dish_rating = VALUES(dish_rating);

-- Dim_Payment
INSERT IGNORE INTO Dim_Payment (payment_method)
SELECT DISTINCT payment FROM Order_Payment;


-- Fact_Sales （include calculation）
INSERT INTO Fact_Sales (
  time_id, stall_id, dish_id, payment_id, 
  quantity, unit_price, total_sales, feedback_rating
)
SELECT
  dt.time_id,
  ds.stall_id,
  dd.dish_id,
  dp.payment_id,
  od.quantity,
  CAST(od.unit_price AS DECIMAL(10,2)),
  CAST(od.quantity * od.unit_price AS DECIMAL(10,2)),
  o.Feedback
FROM OrderDishes od
JOIN `Order` o ON od.order_id = o.order_id
JOIN Order_Payment op ON o.order_id = op.order_id
JOIN Dim_Time dt ON DATE(o.order_time) = dt.date
JOIN Dim_Stall ds ON o.stall_id = ds.stall_id
JOIN Dim_Dish dd ON od.dish_id = dd.dish_id
JOIN Dim_Payment dp ON op.payment = dp.payment_method
WHERE o.order_time > COALESCE(                  -- add new record logic
  (SELECT MAX(etl_time) FROM Fact_Sales), 
  '1970-01-01'  --  set default value for NULL
);

-- Fact_Finance（include calculation）
INSERT INTO Fact_Finance (time_id, cafeteria_id, daily_income, daily_expenditure)
SELECT
  dt.time_id,
  f.cafeteria_id,
  CAST(SUM(f.income) AS DECIMAL(15,2)),
  CAST(SUM(f.expenditure) AS DECIMAL(15,2))
FROM Finance f
JOIN Dim_Time dt ON f.record_date = dt.date
WHERE f.record_date > COALESCE(
  (SELECT MAX(etl_time) FROM Fact_Finance), 
  '1970-01-01'
)
GROUP BY dt.time_id, f.cafeteria_id;
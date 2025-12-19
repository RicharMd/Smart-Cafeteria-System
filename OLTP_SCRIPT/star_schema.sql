-- 时间维度表（核心维度）
CREATE TABLE Dim_Time (
  time_id INT PRIMARY KEY AUTO_INCREMENT,
  date DATE NOT NULL UNIQUE,
  day_of_week VARCHAR(9),
  month TINYINT,
  year INT,
);

-- 食堂维度表
CREATE TABLE Dim_Cafeteria (
  cafeteria_id INT PRIMARY KEY,
  location VARCHAR(255), 
  seating_capacity INT, 
  opening_hours INT,
  cafeteria_rating INT
);

-- 摊位维度表（包含食堂信息）
CREATE TABLE Dim_Stall (
  stall_id INT PRIMARY KEY,
  cafeteria_id INT,
  stall_name VARCHAR(255),
  service_type VARCHAR(255),
  stall_rating INT
);

-- 菜品维度表（包含营养信息）
CREATE TABLE Dim_Dish (
  dish_id INT PRIMARY KEY,
  dish_name VARCHAR(255),
  category VARCHAR(255),
  dish_rating INT,
);

-- 支付方式维度表
CREATE TABLE Dim_Payment (
  payment_id INT PRIMARY KEY AUTO_INCREMENT,
  payment_method VARCHAR(50) UNIQUE
);

-- 销售事实表（核心事实表）
CREATE TABLE Fact_Sales (
  time_id INT,
  stall_id INT,
  dish_id INT,
  payment_id INT,
  quantity INT,
  unit_price DECIMAL(10,2),
  total_sales DECIMAL(10,2),
  feedback_rating INT,
  elt_time DATE CURRENT_TIMESTAMP,
  FOREIGN KEY (time_id) REFERENCES Dim_Time(time_id),
  FOREIGN KEY (stall_id) REFERENCES Dim_Stall(stall_id),
  FOREIGN KEY (dish_id) REFERENCES Dim_Dish(dish_id),
  FOREIGN KEY (payment_id) REFERENCES Dim_Payment(payment_id)
);

-- 财务事实表
CREATE TABLE Fact_Finance (
  time_id INT,
  cafeteria_id INT,
  daily_income DECIMAL(15,2),
  daily_expenditure DECIMAL(15,2),
  net_profit DECIMAL(15,2) GENERATED ALWAYS AS (daily_income - daily_expenditure),
  elt_time DATE CURRENT_TIMESTAMP,
  FOREIGN KEY (time_id) REFERENCES Dim_Time(time_id),
  FOREIGN KEY (cafeteria_id) REFERENCES Dim_Cafeteria(cafeteria_id)
);
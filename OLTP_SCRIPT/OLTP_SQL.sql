DELIMITER $$

CREATE PROCEDURE GenerateCompleteTransaction()
BEGIN

DECLARE v_stall_id INT;
DECLARE v_order_time DATETIME;
DECLARE v_feedback INT;
DECLARE v_order_id INT;
DECLARE v_order_amount DECIMAL(10,2);
DECLARE v_cafeteria_id INT;
DECLARE v_dish_count INT;
DECLARE v_payment_method CHAR(50);

-- 声明异常处理器
DECLARE EXIT HANDLER FOR SQLEXCEPTION 
BEGIN
    ROLLBACK;
    RESIGNAL;
END;

START TRANSACTION;

-- 1. 随机选择有效摊位
SELECT stall_id, cafeteria_id 
  INTO v_stall_id, v_cafeteria_id
  FROM Stall 
 WHERE cafeteria_id IS NOT NULL 
 ORDER BY RAND()
 LIMIT 1
 FOR SHARE;

-- 生成订单时间和反馈
SET v_order_time = NOW() - INTERVAL FLOOR(RAND() * 24 * 7) HOUR;
SET v_feedback = FLOOR(1 + RAND() * 5);

-- 插入订单
INSERT INTO `Order` (stall_id, order_time, total_price, Feedback)
VALUES (v_stall_id, v_order_time, 0, v_feedback);
SET v_order_id = LAST_INSERT_ID();

-- 随机插入1-3条明细
SET v_dish_count = FLOOR(1 + RAND() * 3);

INSERT INTO OrderDishes (order_id, dish_id, quantity, unit_price, is_completed)
SELECT v_order_id, m.dish_id, FLOOR(1 + RAND() * 3),
       d.price, TRUE
  FROM (
        SELECT dish_id FROM Menu
         WHERE stall_id = v_stall_id
         ORDER BY RAND()
         LIMIT v_dish_count
       ) m
  JOIN Dish d ON d.dish_id = m.dish_id
FOR UPDATE;


-- 插入`Order_Payment`
IF MOD(v_order_id, 3) = 0 THEN
      SET v_payment_method = 'WeChat Pay';
  ELSEIF MOD(v_order_id, 3) = 1 THEN
      SET v_payment_method = 'Alipay';
  ELSE
      SET v_payment_method = 'Cash';
  END IF;

INSERT INTO Order_Payment (order_id, payment)
VALUES (v_order_id, v_payment_method);

-- 计算订单总金额
UPDATE `Order`
   SET total_price = (
        SELECT SUM(quantity * unit_price)
          FROM OrderDishes
         WHERE order_id = v_order_id
   )
 WHERE order_id = v_order_id;

-- 获取订单金额（排他锁）
SELECT total_price INTO v_order_amount
  FROM `Order`
 WHERE order_id = v_order_id
 FOR UPDATE;

-- 记录收入
INSERT INTO Finance (cafeteria_id, record_date, income)
VALUES (v_cafeteria_id, DATE(v_order_time), v_order_amount);

-- 记录运营成本
INSERT INTO Finance (cafeteria_id, record_date, expenditure)
VALUES (v_cafeteria_id, DATE(v_order_time), v_order_amount * 0.1);

-- 记录工资支出
INSERT INTO Finance (cafeteria_id, record_date, expenditure)
SELECT v_cafeteria_id, DATE(v_order_time), SUM(st.salary)/30
  FROM Staff st
 WHERE st.cafeteria_id = v_cafeteria_id
 GROUP BY st.cafeteria_id;

-- 更新摊位评分（近7天）
UPDATE Stall s
   SET s.stall_rating = (
        SELECT AVG(o.Feedback)
          FROM `Order` o
         WHERE o.stall_id = s.stall_id
           AND o.order_time >= NOW() - INTERVAL 7 DAY
   )
 WHERE s.stall_id = v_stall_id;

-- 更新菜品评分（近7天）
 UPDATE Dish d
   SET d.dish_rating = (
        SELECT AVG(o.Feedback)
          FROM `OrderDishes` od join `Order` o on od.order_id = o.order_id
         WHERE od.dish_id = d.dish_id
           AND o.order_time >= NOW() - INTERVAL 7 DAY
   );

-- 更新餐厅评分
UPDATE Cafeteria c
   SET c.cafeteria_rating = (
        SELECT AVG(s2.stall_rating)
          FROM Stall s2
         WHERE s2.cafeteria_id = c.cafeteria_id
   )
 WHERE c.cafeteria_id = v_cafeteria_id;

-- 更新餐厅利润和菜品销量
UPDATE Cafeteria c
SET c.profit = COALESCE(
(
SELECT SUM(income) - SUM(expenditure)
FROM Finance
WHERE cafeteria_id = c.cafeteria_id
),
0
);


UPDATE Dish d
SET d.sales_volume = COALESCE(
    (
        SELECT SUM(od.quantity) 
        FROM `Order` o Join OrderDishes od on o.order_id = od.order_id
        WHERE od.dish_id = d.dish_id
    ),
    0  
);



-- 提交事务
COMMIT;
END $$
DELIMITER ;
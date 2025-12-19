CREATE TABLE `Cafeteria` (
  `cafeteria_id` integer PRIMARY KEY,
  `location` varchar(255),
  `seating_capacity` integer,
  `opening_hours` integer NOT NULL,
  `cafeteria_rating` integer DEFAULT 5 COMMENT 'CHECK (cafeteria_rating <=5)'
);

CREATE TABLE `Finance` (
  `record_id` integer PRIMARY KEY,
  `cafeteria_id` integer NOT NULL,
  `record_date` date,
  `income` integer,
  `expenditure` integer
);

CREATE TABLE `Staff` (
  `staff_id` integer PRIMARY KEY,
  `cafeteria_id` integer NOT NULL,
  `first_name` varchar(255),
  `middle_name` varchar(255),
  `last_name` varchar(255),
  `salary` integer,
  `position` varchar(255),
  `date_of_joining` time NOT NULL
);

CREATE TABLE `Staff_PhoneNum` (
  `staff_id` integer NOT NULL,
  `phone_num` varchar(13),
  PRIMARY KEY (`staff_id`, `phone_num`)
);

CREATE TABLE `Stall` (
  `stall_id` integer PRIMARY KEY,
  `cafeteria_id` integer NOT NULL,
  `stall_name` varchar(255),
  `service_type` varchar(255),
  `salary` integer,
  `stall_rating` integer DEFAULT 5 COMMENT 'CHECK (age <=5)'
);

CREATE TABLE `Menu` (
  `stall_id` integer NOT NULL,
  `dish_id` integer NOT NULL,
  PRIMARY KEY (`stall_id`, `dish_id`)
);

CREATE TABLE `Dish` (
  `dish_id` integer PRIMARY KEY,
  `dish_name` varchar(255),
  `category` varchar(255),
  `sales_volume` integer DEFAULT 0,
  `dish_rating` integer DEFAULT 5 COMMENT 'CHECK (age <=5)'
);

CREATE TABLE `Dish_Nutrition` (
  `dish_id` integer NOT NULL,
  `nutrition_info` varchar(255),
  PRIMARY KEY (`nutrition_info`, `dish_id`)
);

CREATE TABLE `Order` (
  `order_id` integer PRIMARY KEY,
  `stall_id` integer NOT NULL,
  `order_time` timestamp,
  `total_price` integer,
  `Feedback` integer DEFAULT 5 COMMENT 'CHECK (age <=5)'
);

CREATE TABLE `Order_Payment` (
  `order_id` INTEGER PRIMARY KEY NOT NULL,
  `payment` VARCHAR(255) DEFAULT 'Wechat Pay'
);

CREATE TABLE `OrderDishes` (
  `order_id` integer NOT NULL,
  `dish_id` integer NOT NULL,
  `quantity` integer,
  `unit_price` integer,
  `is_completed` bool,
  PRIMARY KEY (`order_id`, `dish_id`)
);

ALTER TABLE `Finance` ADD CONSTRAINT `Revenue` FOREIGN KEY (`cafeteria_id`) REFERENCES `Cafeteria` (`cafeteria_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Stall` ADD CONSTRAINT `FoodCourt` FOREIGN KEY (`cafeteria_id`) REFERENCES `Cafeteria` (`cafeteria_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Staff` ADD CONSTRAINT `Workplace` FOREIGN KEY (`cafeteria_id`) REFERENCES `Cafeteria` (`cafeteria_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Staff_PhoneNum` ADD FOREIGN KEY (`staff_id`) REFERENCES `Staff` (`staff_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Menu` ADD CONSTRAINT `Menu` FOREIGN KEY (`stall_id`) REFERENCES `Stall` (`stall_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Menu` ADD CONSTRAINT `Menu` FOREIGN KEY (`dish_id`) REFERENCES `Dish` (`dish_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Dish_Nutrition` ADD FOREIGN KEY (`dish_id`) REFERENCES `Dish` (`dish_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Order` ADD CONSTRAINT `Ordering` FOREIGN KEY (`stall_id`) REFERENCES `Stall` (`stall_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `OrderDishes` ADD FOREIGN KEY (`dish_id`) REFERENCES `Dish` (`dish_id`) ON DELETE NO ACTION ON UPDATE CASCADE;

ALTER TABLE `OrderDishes` ADD FOREIGN KEY (`order_id`) REFERENCES `Order` (`order_id`) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE `Order_Payment` ADD FOREIGN KEY (`order_id`) REFERENCES `Order` (`order_id`) ON DELETE CASCADE ON UPDATE CASCADE;

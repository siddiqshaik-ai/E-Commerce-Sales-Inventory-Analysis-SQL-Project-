CREATE DATABASE IF NOT EXISTS ecommerce_sql_project;
USE ecommerce_sql_project;

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS inventory_movements;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
  customer_id INT PRIMARY KEY AUTO_INCREMENT,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(120) UNIQUE,
  city VARCHAR(60),
  created_at DATE NOT NULL
);

CREATE TABLE categories (
  category_id INT PRIMARY KEY AUTO_INCREMENT,
  category_name VARCHAR(60) UNIQUE NOT NULL
);

CREATE TABLE products (
  product_id INT PRIMARY KEY AUTO_INCREMENT,
  product_name VARCHAR(120) NOT NULL,
  category_id INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  is_active TINYINT NOT NULL DEFAULT 1,
  FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE orders (
  order_id INT PRIMARY KEY AUTO_INCREMENT,
  customer_id INT NOT NULL,
  order_date DATE NOT NULL,
  status VARCHAR(20) NOT NULL,         -- placed, shipped, delivered, cancelled
  payment_method VARCHAR(30) NOT NULL, -- upi, card, cod
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
  order_item_id INT PRIMARY KEY AUTO_INCREMENT,
  order_id INT NOT NULL,
  product_id INT NOT NULL,
  quantity INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,   -- price at time of purchase
  discount_pct DECIMAL(5,2) NOT NULL DEFAULT 0,
  FOREIGN KEY (order_id) REFERENCES orders(order_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- Inventory tracking (stock in / stock out)
CREATE TABLE inventory_movements (
  movement_id INT PRIMARY KEY AUTO_INCREMENT,
  product_id INT NOT NULL,
  movement_date DATE NOT NULL,
  movement_type VARCHAR(10) NOT NULL,  -- IN / OUT
  quantity INT NOT NULL,
  reason VARCHAR(50),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);
INSERT INTO customers (full_name, email, city, created_at) VALUES
('Aman Verma','aman@gmail.com','Mumbai','2025-12-15'),
('Riya Singh','riya@gmail.com','Delhi','2025-12-21'),
('Naveen Kumar','naveen@gmail.com','Bengaluru','2026-01-05'),
('Sara Khan','sara@gmail.com','Hyderabad','2026-01-12');

INSERT INTO categories (category_name) VALUES
('Electronics'),('Fashion'),('Home'),('Grocery');

INSERT INTO products (product_name, category_id, unit_price) VALUES
('Wireless Mouse', 1, 799.00),
('Bluetooth Headphones', 1, 2499.00),
('Men T-Shirt', 2, 499.00),
('Women Kurti', 2, 899.00),
('LED Bulb 9W', 3, 149.00),
('Coffee Powder 250g', 4, 299.00);

INSERT INTO orders (customer_id, order_date, status, payment_method) VALUES
(1,'2026-01-10','delivered','upi'),
(2,'2026-01-11','delivered','card'),
(1,'2026-01-18','cancelled','cod'),
(3,'2026-01-20','shipped','upi'),
(4,'2026-01-22','placed','card');

INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_pct) VALUES
(1,1,1,799.00,0),
(1,5,4,149.00,5),
(2,2,1,2499.00,10),
(2,3,2,499.00,0),
(3,4,1,899.00,0),
(4,6,3,299.00,0),
(5,1,2,799.00,0);

INSERT INTO inventory_movements (product_id, movement_date, movement_type, quantity, reason) VALUES
(1,'2026-01-01','IN',50,'opening_stock'),
(2,'2026-01-01','IN',30,'opening_stock'),
(3,'2026-01-01','IN',80,'opening_stock'),
(4,'2026-01-01','IN',40,'opening_stock'),
(5,'2026-01-01','IN',100,'opening_stock'),
(6,'2026-01-01','IN',60,'opening_stock'),

(1,'2026-01-10','OUT',1,'order'),
(5,'2026-01-10','OUT',4,'order'),
(2,'2026-01-11','OUT',1,'order'),
(3,'2026-01-11','OUT',2,'order'),
(6,'2026-01-20','OUT',3,'order'),
(1,'2026-01-22','OUT',2,'order');
SELECT
  ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)), 2) AS total_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status IN ('shipped','delivered','placed');
SELECT
  c.category_name,
  ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)), 2) AS revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN categories c ON c.category_id = p.category_id
WHERE o.status IN ('shipped','delivered','placed')
GROUP BY c.category_name
ORDER BY revenue DESC;
SELECT
  p.product_name,
  SUM(oi.quantity) AS total_qty
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE o.status IN ('shipped','delivered','placed')
GROUP BY p.product_name
ORDER BY total_qty DESC
LIMIT 5;
SELECT
  ROUND(AVG(order_total), 2) AS avg_order_value
FROM (
  SELECT
    o.order_id,
    SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)) AS order_total
  FROM orders o
  JOIN order_items oi ON o.order_id = oi.order_id
  WHERE o.status IN ('shipped','delivered','placed')
  GROUP BY o.order_id
) x;
SELECT
  p.product_name,
  SUM(CASE WHEN im.movement_type='IN' THEN im.quantity ELSE -im.quantity END) AS current_stock
FROM inventory_movements im
JOIN products p ON p.product_id = im.product_id
GROUP BY p.product_name
ORDER BY current_stock ASC;
SELECT product_name, current_stock
FROM (
  SELECT
    p.product_name,
    SUM(CASE WHEN im.movement_type='IN' THEN im.quantity ELSE -im.quantity END) AS current_stock
  FROM inventory_movements im
  JOIN products p ON p.product_id = im.product_id
  GROUP BY p.product_name
) s
WHERE current_stock < 10
ORDER BY current_stock ASC;
CREATE OR REPLACE VIEW vw_order_totals AS
SELECT
  o.order_id,
  o.order_date,
  o.status,
  o.customer_id,
  ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)), 2) AS order_total
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_id, o.order_date, o.status, o.customer_id;
SELECT
  DATE_FORMAT(order_date, '%Y-%m') AS month,
  ROUND(SUM(order_total), 2) AS revenue
FROM vw_order_totals
WHERE status IN ('shipped','delivered','placed')
GROUP BY month
ORDER BY month;
USE ecommerce_sql_project;
SHOW TABLES;
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM order_items;
SELECT COUNT(*) FROM inventory_movements;
SELECT
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS revenue_without_discount,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)), 2) AS revenue_with_discount,
    ROUND(
        SUM(oi.quantity * oi.unit_price) -
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount_pct/100)), 
    2) AS discount_loss
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.status IN ('shipped', 'delivered', 'placed');
SELECT
    p.product_name,
    SUM(CASE WHEN im.movement_type = 'IN' THEN im.quantity ELSE 0 END) AS stock_in,
    SUM(CASE WHEN im.movement_type = 'OUT' THEN im.quantity ELSE 0 END) AS stock_out,
    SUM(CASE WHEN im.movement_type = 'IN' THEN im.quantity ELSE 0 END) -
    SUM(CASE WHEN im.movement_type = 'OUT' THEN im.quantity ELSE 0 END) AS current_stock
FROM inventory_movements im
JOIN products p ON p.product_id = im.product_id
GROUP BY p.product_name;
SELECT COUNT(*) FROM orders;
SELECT DISTINCT DATE_FORMAT(order_date, '%Y-%m')
FROM orders;
UPDATE orders
SET order_date = '2026-02-05'
WHERE order_id IN (3,4);

UPDATE orders
SET order_date = '2026-03-10'
WHERE order_id IN (5,6);
SELECT DATE_FORMAT(order_date, '%Y-%m') AS order_month, COUNT(*) AS orders_count
FROM orders
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY order_month;
UPDATE orders
SET order_date = '2026-02-05'
WHERE order_id IN (3, 4);
UPDATE orders
SET order_date = '2026-03-10'
WHERE order_id IN (5, 6);
SELECT DATE_FORMAT(order_date, '%Y-%m') AS order_month, COUNT(*) AS orders_count
FROM orders
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY order_month;




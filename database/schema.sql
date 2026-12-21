CREATE DATABASE IF NOT EXISTS brewflow;
USE brewflow;
CREATE TABLE categories(id INT AUTO_INCREMENT PRIMARY KEY,name VARCHAR(100) NOT NULL UNIQUE);
CREATE TABLE products(id INT AUTO_INCREMENT PRIMARY KEY,category_id INT NOT NULL,name VARCHAR(100) NOT NULL,price DECIMAL(10,2) NOT NULL,description VARCHAR(255),FOREIGN KEY(category_id) REFERENCES categories(id));
CREATE TABLE orders(id INT AUTO_INCREMENT PRIMARY KEY,product_id INT NOT NULL,quantity INT NOT NULL,unit_price DECIMAL(10,2) NOT NULL,total_price DECIMAL(10,2) NOT NULL,status ENUM('Pending','Preparing','Completed') DEFAULT 'Pending',created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(product_id) REFERENCES products(id));
INSERT INTO categories(name) VALUES ('Coffee'),('Tea'),('Pastries');
INSERT INTO products(category_id,name,price,description) VALUES (1,'Iced Latte',2.50,'Milk and espresso'),(1,'Americano',1.75,'Black coffee'),(2,'Matcha Latte',3.00,'Green tea'),(3,'Croissant',1.50,'Butter pastry');

create database products_management;
use products_management;

create table products(
	pro_id char(5) primary key,
    pro_name varchar(100) not null,
    pro_price decimal(10, 2) not null,
    pro_stock int default 0
);

create table orders(
	or_id int primary key auto_increment,
    or_quantity int,
    or_date datetime default current_timestamp,
    pro_id char(5),
    foreign key (pro_id) references products(pro_id)
);

insert into products
values('p001', 'Ao so mi', 10000, 5),
('p002', 'Ao thun', 17000, 7),
('p003', 'Ao khoac', 15000, 10),
('p004', 'Quan tay', 30000, 8),
('p005', 'Quan short', 20000, 12);

-- Áp dụng trigger vào bài, Tạo trigger để xử lý việc sau
-- Yêu cầu 1: Trước khi thêm 1 sản phẩm mới, Hãy in hoa tên sản phẩm đó và lưu vào bảng
DELIMITER //
	CREATE TRIGGER trigger_before_insert_products 
    BEFORE INSERT ON products
    FOR EACH ROW -- Áp dụng cho từng bảng ghi
    BEGIN
		-- Logic xử lý: In hoa tên sản phẩm
        SET NEW.pro_name = UPPER(NEW.pro_name);
    END //
DELIMITER ;

insert into products
values('p006', 'Ao ba lo', 13000, 8);

insert into products
values('p007', 'Ao len co lo', 19000, 10);
-- Yêu cầu 2: Trước khi tạo đơn hàng, phải kiểm tra số lượng tồn kho có lớn hơn
-- Số lương được mua hay không
DELIMITER //
	CREATE TRIGGER trigger_before_insert_orders
    BEFORE INSERT ON orders
    FOR EACH ROW 
    BEGIN
		-- B1: Truy cập vào bảng products để lấy ra số lượng tồn kho
        -- B2: Lưu Số lượng tồn kho đó vào 1 biến cục bộ
        DECLARE stock_product INT DEFAULT 0;
        SET stock_product = (SELECT pro_stock FROM products WHERE pro_id = NEW.pro_id); -- 7
        -- B3: Kiểm tra xem số lượng mua có lơn hơn số lượng tồn kho không ?
        IF NEW.or_quantity > stock_product
			THEN SIGNAL SQLSTATE '45000'
				SET MESSAGE_TEXT =  'Không đủ hàng trong kho!';
		END IF;
        -- B4: Trả ra lỗi
    END //
DELIMITER ;
insert into orders
values(null, 5, default, 'p002');
-- Yêu cầu 3: Sau khi tạo đơn hàng thành công, giảm đi số lượng tồn kho 
DROP TRIGGER tg_after_insert_order;
DELIMITER //
    CREATE TRIGGER tg_after_insert_order
    AFTER INSERT ON orders
    FOR EACH ROW
    BEGIN
        UPDATE products
        SET pro_stock = pro_stock - NEW.or_quantity
        WHERE pro_id = NEW.pro_id;
    END //
DELIMITER ;

INSERT INTO orders
VALUES (NULL, 6, DEFAULT, 'p005');
-- YÊU CẦU 4: Trước khi cập nhật số lượng đơn hàng, yêu cầu 
-- số lượng mới không được phép nhỏ hơn số lượng ban đầu
DELIMITER //
    CREATE TRIGGER tg_before_update_order
    BEFORE UPDATE ON orders
    FOR EACH ROW
    BEGIN
       IF NEW.or_quantity < OLD.or_quantity THEN
			SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'số lượng mới ko được nhỏ hơn số lượng ban đầu';
       END IF;
    END //
DELIMITER ;
UPDATE orders
SET or_quantity = 10
WHERE or_id = 3;

-- Yêu cầu 5: Sau khi xóa đơn hàng, hãy lưu thông tin đơn hàng vừa xóa vào bảng history_logs
CREATE TABLE history_logs(
	id_log INT PRIMARY KEY auto_increment,
    event_log VARCHAR(100) NOT NULL, -- Ví dụ: Delete
    descripstion TEXT, -- Ví dụ: 'Đơn hàng 01' - 'Sản phẩm p001' - 'Số lượng 10' CONCAT()
    date_log DATETIME DEFAULT current_timestamp -- Ví dụ: '2026-07-30'
);

DELIMITER //
    CREATE TRIGGER tg_after_delete_order
    AFTER DELETE ON orders
    FOR EACH ROW
    BEGIN
      INSERT INTO history_logs(event_log, descripstion)
      VALUES ('delete', CONCAT('Đơn hàng', OLD.or_id,
								'Sản phẩm', OLD.pro_id,
                                'Số lượng', OLD.or_quantity));
    END //
DELIMITER ;

drop trigger tg_after_delete_order;

DELETE FROM orders
WHERE or_id = 1;

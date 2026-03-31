/*
 * PROJECT: FIXED SEED DATA (SAFE MODE)
 * DATABASE: MICROSOFT SQL SERVER (T-SQL)
 * NOTE: Sử dụng IDENTITY_INSERT để đảm bảo ID khớp tuyệt đối giữa các bảng.
 */

USE ElectricStore;
GO

-- =============================================
-- 1. CLEANUP (Xóa sạch dữ liệu cũ)
-- =============================================
EXEC sp_msforeachtable "ALTER TABLE ? NOCHECK CONSTRAINT all"
DELETE FROM voucher_usages;
DELETE FROM vouchers;
DELETE FROM order_item_serials;
DELETE FROM order_items;
DELETE FROM orders;
DELETE FROM stock_movements;
DELETE FROM product_serials;
DELETE FROM inventories;
DELETE FROM product_variants;
DELETE FROM products;
DELETE FROM brands;
DELETE FROM categories;
DELETE FROM warehouses;
DELETE FROM users;
EXEC sp_msforeachtable "ALTER TABLE ? WITH CHECK CHECK CONSTRAINT all"
GO

-- =============================================
-- 2. INSERT USERS (Ép buộc ID)
-- =============================================
SET IDENTITY_INSERT users ON;
INSERT INTO users (id, full_name, email, phone, password_hash, role, status) VALUES 
(1, N'Nguyễn Minh Trí', 'admin@huit.edu.vn', '0909000001', 'hash_admin_123', 'ADMIN', 'ACTIVE'),
(2, N'Trần Văn Nhân Viên', 'staff@huit.edu.vn', '0909000002', 'hash_staff_123', 'STAFF', 'ACTIVE'),
(3, N'Lê Thủ Kho', 'warehouse@huit.edu.vn', '0909000003', 'hash_warehouse_123', 'WAREHOUSE', 'ACTIVE'),
(4, N'Phạm Khách Hàng A', 'customerA@gmail.com', '0909000004', 'hash_customer_123', 'CUSTOMER', 'ACTIVE'),
(5, N'Hoàng Khách Hàng B', 'customerB@gmail.com', '0909000005', 'hash_customer_123', 'CUSTOMER', 'BANNED');
SET IDENTITY_INSERT users OFF;

-- =============================================
-- 3. INSERT CATEGORIES & BRANDS & WAREHOUSES
-- =============================================
SET IDENTITY_INSERT categories ON;
INSERT INTO categories (id, name, slug, description) VALUES 
(1, N'Laptop Gaming', 'laptop-gaming', N'Máy tính xách tay cấu hình cao'),
(2, N'Laptop Văn Phòng', 'laptop-office', N'Mỏng nhẹ, pin trâu'),
(3, N'Điện Thoại', 'smart-phone', N'Smartphone đời mới nhất'),
(4, N'Máy Tính Bảng', 'tablet', N'iPad, Android Tablet'),
(5, N'Phụ Kiện', 'accessories', N'Tai nghe, Chuột, Bàn phím');
SET IDENTITY_INSERT categories OFF;

SET IDENTITY_INSERT brands ON;
INSERT INTO brands (id, name, origin) VALUES 
(1, 'Apple', 'USA'),
(2, 'Samsung', 'Korea'),
(3, 'Dell', 'USA'),
(4, 'Asus', 'Taiwan'),
(5, 'Sony', 'Japan');
SET IDENTITY_INSERT brands OFF;

SET IDENTITY_INSERT warehouses ON;
INSERT INTO warehouses (id, name, address, type) VALUES 
(1, N'Kho Tổng HUIT', N'140 Lê Trọng Tấn, Tân Phú', 'PHYSICAL'),
(2, N'Showroom Quận 1', N'Nguyễn Huệ, Q1', 'PHYSICAL'),
(3, N'Showroom Thủ Đức', N'Võ Văn Ngân, TP. Thủ Đức', 'PHYSICAL'),
(4, N'Kho Bảo Hành', N'Lý Thường Kiệt, Q10', 'PHYSICAL'),
(5, N'Kho Hàng Đang Về', N'Cảng Cát Lái', 'VIRTUAL');
SET IDENTITY_INSERT warehouses OFF;

-- =============================================
-- 4. INSERT PRODUCTS & VARIANTS
-- =============================================
SET IDENTITY_INSERT products ON;
INSERT INTO products (id, name, slug, brand_id, category_id, specifications, status) VALUES 
(1, N'iPhone 15 Pro Max', 'iphone-15-pro-max', 1, 3, N'{"screen": "6.7 inch", "chip": "A17 Pro", "ram": "8GB", "battery": "4422 mAh"}', 'ACTIVE'),
(2, N'Samsung Galaxy S24 Ultra', 'samsung-s24-ultra', 2, 3, N'{"screen": "6.8 inch", "chip": "Snapdragon 8 Gen 3", "ram": "12GB", "pen": "S-Pen"}', 'ACTIVE'),
(3, N'Dell XPS 13 Plus', 'dell-xps-13-plus', 3, 2, N'{"screen": "13.4 inch OLED", "cpu": "Intel Core i7 1360P", "ram": "16GB", "weight": "1.23 kg"}', 'ACTIVE'),
(4, N'Asus ROG Strix G16', 'asus-rog-strix-g16', 4, 1, N'{"screen": "16 inch 165Hz", "cpu": "Intel Core i9", "gpu": "RTX 4060", "ram": "16GB"}', 'ACTIVE'),
(5, N'Sony WH-1000XM5', 'sony-wh-1000xm5', 5, 5, N'{"type": "Over-ear", "anc": "Yes", "battery": "30 hours"}', 'ACTIVE');
SET IDENTITY_INSERT products OFF;

SET IDENTITY_INSERT product_variants ON;
INSERT INTO product_variants (id, product_id, sku, variant_name, price, original_price, cost_price) VALUES 
(1, 1, 'IP15PM-256-TI', N'256GB - Titan Tự Nhiên', 28990000, 34990000, 26000000),
(2, 1, 'IP15PM-512-BL', N'512GB - Xanh Titan', 34990000, 40990000, 31000000),
(3, 2, 'SS-S24U-256-GR', N'256GB - Xám Titan', 26990000, 31990000, 24000000),
(4, 3, 'DELL-XPS13-16-512', N'i7/16GB/512GB', 45000000, 48000000, 40000000),
(5, 4, 'ASUS-ROG-G16', N'i9/RTX4060', 32000000, 35000000, 29000000),
(6, 5, 'SONY-XM5-BLK', N'Màu Đen', 6990000, 8490000, 5500000);
SET IDENTITY_INSERT product_variants OFF;

-- =============================================
-- 5. INSERT INVENTORY & SERIALS
-- =============================================
INSERT INTO inventories (warehouse_id, variant_id, quantity_on_hand, quantity_reserved) VALUES 
(1, 1, 10, 0), 
(1, 2, 5, 1),  
(1, 3, 20, 0), 
(1, 4, 2, 0),  
(1, 6, 15, 0); 

INSERT INTO product_serials (variant_id, serial_number, warehouse_id, status, inbound_date) VALUES 
(1, 'IMEI-IP15-001', 1, 'AVAILABLE', GETDATE()),
(1, 'IMEI-IP15-002', 1, 'AVAILABLE', GETDATE()),
(1, 'IMEI-IP15-003', 1, 'SOLD', '2025-12-01'), -- Khớp với Order bên dưới
(1, 'IMEI-IP15-004', 1, 'AVAILABLE', GETDATE()),
(1, 'IMEI-IP15-005', 1, 'AVAILABLE', GETDATE());

INSERT INTO product_serials (variant_id, serial_number, warehouse_id, status) VALUES 
(4, 'SN-DELL-XPS-999', 1, 'AVAILABLE'),
(4, 'SN-DELL-XPS-888', 1, 'DEFECTIVE');

-- =============================================
-- 6. INSERT ORDERS (Ép buộc ID để tránh lỗi FK)
-- =============================================
SET IDENTITY_INSERT orders ON;
INSERT INTO orders (id, code, user_id, subtotal, discount, total, payment_method, payment_status, status, shipping_address) VALUES 
(1, 'ORD-2025-001', 4, 28990000, 0, 28990000, 'MOMO', 'PAID', 'COMPLETED', N'{"city": "HCM", "street": "Le Trong Tan"}'),
(2, 'ORD-2026-002', 4, 6990000, 500000, 6490000, 'COD', 'PENDING', 'PROCESSING', N'{"city": "HCM", "street": "Le Trong Tan"}'),
(3, 'ORD-2026-003', 5, 45000000, 0, 45000000, 'BANKING', 'PENDING', 'PENDING', N'{"city": "Hanoi", "street": "Xuan Thuy"}'),
(4, 'ORD-2026-004', 4, 26990000, 0, 26990000, 'COD', 'PENDING', 'CANCELLED', N'{"city": "HCM", "street": "Nguyen Hue"}'),
(5, 'ORD-2026-005', 2, 6990000, 0, 6990000, 'CASH', 'PAID', 'COMPLETED', N'{"city": "HCM", "street": "Vo Van Tan"}');
SET IDENTITY_INSERT orders OFF;

-- =============================================
-- 7. INSERT ORDER ITEMS
-- =============================================
SET IDENTITY_INSERT order_items ON;
INSERT INTO order_items (id, order_id, variant_id, product_name, sku, quantity, price, total_price) VALUES 
(1, 1, 1, N'iPhone 15 Pro Max 256GB', 'IP15PM-256-TI', 1, 28990000, 28990000),
(2, 2, 6, N'Sony WH-1000XM5', 'SONY-XM5-BLK', 1, 6990000, 6990000),
(3, 3, 4, N'Dell XPS 13 Plus', 'DELL-XPS13-16-512', 1, 45000000, 45000000),
(4, 5, 6, N'Sony WH-1000XM5', 'SONY-XM5-BLK', 1, 6990000, 6990000);
SET IDENTITY_INSERT order_items OFF;

-- =============================================
-- 8. LINK SERIALS TO ORDERS
-- =============================================
INSERT INTO order_item_serials (order_item_id, serial_number) VALUES 
(1, 'IMEI-IP15-003');

-- =============================================
-- 9. INSERT VOUCHERS
-- =============================================
SET IDENTITY_INSERT vouchers ON;
INSERT INTO vouchers (id, code, description, discount_type, discount_value, max_discount_amount, min_order_value, start_date, end_date, usage_limit, is_active) VALUES 
(1, 'HUIT2026', N'Chào tân sinh viên 2026', 'PERCENT', 10, 500000, 2000000, '2026-01-01', '2026-12-31', 1000, 1),
(2, 'TET2026', N'Lì xì Tết', 'FIXED', 200000, 200000, 1000000, '2026-01-20', '2026-02-20', 500, 0);
SET IDENTITY_INSERT vouchers OFF;

-- =============================================
-- 10. INSERT STOCK MOVEMENTS
-- =============================================
INSERT INTO stock_movements (warehouse_id, variant_id, quantity, type, note, created_at) VALUES 
(1, 1, 50, 'PURCHASE', N'Nhập hàng lô đầu năm', '2025-01-01'),
(1, 1, -1, 'SALE', N'Bán đơn hàng ORD-2025-001', '2025-12-01');

GO



SELECT * FROM voucher_usages;
SELECT * FROM vouchers;
SELECT * FROM order_item_serials;
SELECT * FROM order_items;
SELECT * FROM orders;
SELECT * FROM stock_movements;
SELECT * FROM product_serials;
SELECT * FROM inventories;
SELECT * FROM product_variants;
SELECT * FROM products;
SELECT * FROM brands;
SELECT * FROM categories;
SELECT * FROM warehouses;
SELECT * FROM users;

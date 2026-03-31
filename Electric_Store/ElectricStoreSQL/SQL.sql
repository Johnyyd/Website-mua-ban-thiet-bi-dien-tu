/*
 * PROJECT: SYSTEM DESIGN FOR ELECTRONIC STORE (ECOMMERCE)
 * DATABASE: MICROSOFT SQL SERVER (T-SQL)
 * DATE: 2026-02-14
 */

USE master;
GO

-- Tạo Database nếu chưa có
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'ElectricStore')
BEGIN
    CREATE DATABASE ElectricStore;
END
GO

USE ElectricStore;
GO

-- =============================================
-- 1. CLEANUP (Xóa bảng theo thứ tự ngược lại để tránh lỗi khóa ngoại)
-- =============================================
DROP TABLE IF EXISTS voucher_usages;
DROP TABLE IF EXISTS vouchers;
DROP TABLE IF EXISTS promotions;
DROP TABLE IF EXISTS order_item_serials;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS stock_movements;
DROP TABLE IF EXISTS product_serials;
DROP TABLE IF EXISTS inventories;
DROP TABLE IF EXISTS warehouses;
DROP TABLE IF EXISTS product_variants;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS brands;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS users;
GO

-- =============================================
-- 2. MODULE: USERS & AUTH
-- =============================================
CREATE TABLE users (
    id INT IDENTITY(1,1) PRIMARY KEY,
    full_name NVARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    
    -- SQL Server không có ENUM, dùng CHECK Constraint
    role VARCHAR(20) DEFAULT 'CUSTOMER',
    CONSTRAINT CK_Users_Role CHECK (role IN ('ADMIN', 'STAFF', 'WAREHOUSE', 'CUSTOMER')),
    
    avatar_url VARCHAR(500),
    status VARCHAR(20) DEFAULT 'ACTIVE',
    CONSTRAINT CK_Users_Status CHECK (status IN ('ACTIVE', 'BANNED')),
    
    created_at DATETIME2 DEFAULT GETDATE(),
    last_login DATETIME2
);
GO

-- =============================================
-- 3. MODULE: PRODUCT CATALOG
-- =============================================
CREATE TABLE categories (
    id INT IDENTITY(1,1) PRIMARY KEY,
    parent_id INT FOREIGN KEY REFERENCES categories(id),
    name NVARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    description NVARCHAR(MAX),
    is_active BIT DEFAULT 1 -- 1: True, 0: False
);
GO

CREATE TABLE brands (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    logo_url VARCHAR(500),
    origin NVARCHAR(50) -- Xuất xứ
);
GO

CREATE TABLE products (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE NOT NULL,
    brand_id INT FOREIGN KEY REFERENCES brands(id),
    category_id INT FOREIGN KEY REFERENCES categories(id),
    description NVARCHAR(MAX), -- HTML Content
    
    -- SQL Server lưu JSON dưới dạng String, cần CHECK ISJSON để đảm bảo đúng định dạng
    specifications NVARCHAR(MAX), 
    CONSTRAINT CK_Products_Specs_JSON CHECK (ISJSON(specifications) = 1),
    
    status VARCHAR(20) DEFAULT 'DRAFT',
    CONSTRAINT CK_Products_Status CHECK (status IN ('DRAFT', 'ACTIVE', 'HIDDEN')),
    
    created_at DATETIME2 DEFAULT GETDATE(),
    updated_at DATETIME2 DEFAULT GETDATE()
);
GO

CREATE TABLE product_variants (
    id INT IDENTITY(1,1) PRIMARY KEY,
    product_id INT FOREIGN KEY REFERENCES products(id) ON DELETE CASCADE,
    sku VARCHAR(50) UNIQUE NOT NULL,
    variant_name NVARCHAR(255),
    
    price DECIMAL(15, 2) NOT NULL,
    original_price DECIMAL(15, 2),
    cost_price DECIMAL(15, 2),
    
    thumbnail_url VARCHAR(500),
    display_order INT DEFAULT 0
);
GO

-- =============================================
-- 4. MODULE: INVENTORY & WAREHOUSE
-- =============================================
CREATE TABLE warehouses (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    address NVARCHAR(255),
    type VARCHAR(20) DEFAULT 'PHYSICAL',
    CONSTRAINT CK_Warehouses_Type CHECK (type IN ('PHYSICAL', 'VIRTUAL'))
);
GO

CREATE TABLE inventories (
    warehouse_id INT FOREIGN KEY REFERENCES warehouses(id),
    variant_id INT FOREIGN KEY REFERENCES product_variants(id),
    quantity_on_hand INT DEFAULT 0 CHECK (quantity_on_hand >= 0),
    quantity_reserved INT DEFAULT 0 CHECK (quantity_reserved >= 0),
    last_updated DATETIME2 DEFAULT GETDATE(),
    PRIMARY KEY (warehouse_id, variant_id)
);
GO

CREATE TABLE product_serials (
    id INT IDENTITY(1,1) PRIMARY KEY,
    variant_id INT FOREIGN KEY REFERENCES product_variants(id),
    serial_number VARCHAR(100) UNIQUE NOT NULL,
    warehouse_id INT FOREIGN KEY REFERENCES warehouses(id),
    
    status VARCHAR(20) DEFAULT 'AVAILABLE',
    CONSTRAINT CK_Serials_Status CHECK (status IN ('AVAILABLE', 'RESERVED', 'SOLD', 'DEFECTIVE', 'TRANSFERRING')),
        
    inbound_date DATETIME2 DEFAULT GETDATE(),
    outbound_date DATETIME2,
    warranty_expire_date DATE
);
GO

CREATE TABLE stock_movements (
    id INT IDENTITY(1,1) PRIMARY KEY,
    warehouse_id INT FOREIGN KEY REFERENCES warehouses(id),
    variant_id INT FOREIGN KEY REFERENCES product_variants(id),
    quantity INT NOT NULL,
    type VARCHAR(50) NOT NULL, -- PURCHASE, SALE, etc.
    reference_id INT,
    note NVARCHAR(MAX),
    created_at DATETIME2 DEFAULT GETDATE()
);
GO

-- =============================================
-- 5. MODULE: SALES & ORDERS
-- =============================================
CREATE TABLE orders (
    id INT IDENTITY(1,1) PRIMARY KEY,
    code VARCHAR(20) UNIQUE NOT NULL,
    user_id INT FOREIGN KEY REFERENCES users(id),
    
    subtotal DECIMAL(15, 2) NOT NULL,
    discount DECIMAL(15, 2) DEFAULT 0,
    shipping_fee DECIMAL(15, 2) DEFAULT 0,
    total DECIMAL(15, 2) NOT NULL,
    
    payment_method VARCHAR(50),
    payment_status VARCHAR(20) DEFAULT 'PENDING',
    CONSTRAINT CK_Orders_PayStatus CHECK (payment_status IN ('PENDING', 'PAID', 'REFUNDED')),
    
    status VARCHAR(20) DEFAULT 'PENDING',
    CONSTRAINT CK_Orders_Status CHECK (status IN ('PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPING', 'COMPLETED', 'CANCELLED', 'RETURNED')),
    
    shipping_address NVARCHAR(MAX), -- Lưu JSON nhưng dạng String
    CONSTRAINT CK_Orders_Address_JSON CHECK (ISJSON(shipping_address) = 1),
    
    note NVARCHAR(MAX),
    created_at DATETIME2 DEFAULT GETDATE()
);
GO

CREATE TABLE order_items (
    id INT IDENTITY(1,1) PRIMARY KEY,
    order_id INT FOREIGN KEY REFERENCES orders(id) ON DELETE CASCADE,
    variant_id INT FOREIGN KEY REFERENCES product_variants(id),
    product_name NVARCHAR(255),
    sku VARCHAR(50),
    
    quantity INT NOT NULL CHECK (quantity > 0),
    price DECIMAL(15, 2) NOT NULL,
    total_price DECIMAL(15, 2) NOT NULL
);
GO

CREATE TABLE order_item_serials (
    order_item_id INT FOREIGN KEY REFERENCES order_items(id) ON DELETE CASCADE,
    serial_number VARCHAR(100) NOT NULL,
    UNIQUE(order_item_id, serial_number)
);
GO

-- =============================================
-- 6. MODULE: MARKETING
-- =============================================
CREATE TABLE vouchers (
    id INT IDENTITY(1,1) PRIMARY KEY,
    code VARCHAR(20) UNIQUE NOT NULL,
    description NVARCHAR(255),
    discount_type VARCHAR(10),
    CONSTRAINT CK_Vouchers_Type CHECK (discount_type IN ('PERCENT', 'FIXED')),
    
    discount_value DECIMAL(15, 2) NOT NULL,
    max_discount_amount DECIMAL(15, 2),
    min_order_value DECIMAL(15, 2) DEFAULT 0,
    
    start_date DATETIME2,
    end_date DATETIME2,
    usage_limit INT,
    usage_count INT DEFAULT 0,
    is_active BIT DEFAULT 1
);
GO

CREATE TABLE voucher_usages (
    id INT IDENTITY(1,1) PRIMARY KEY,
    voucher_id INT FOREIGN KEY REFERENCES vouchers(id),
    user_id INT FOREIGN KEY REFERENCES users(id),
    order_id INT FOREIGN KEY REFERENCES orders(id),
    discount_amount DECIMAL(15, 2),
    used_at DATETIME2 DEFAULT GETDATE(),
    UNIQUE(voucher_id, order_id)
);
GO

-- =============================================
-- 7. INDEXING
-- =============================================
CREATE INDEX idx_products_slug ON products(slug);
CREATE INDEX idx_products_brand ON products(brand_id);
CREATE INDEX idx_variants_sku ON product_variants(sku);
CREATE INDEX idx_serials_number ON product_serials(serial_number);
CREATE INDEX idx_orders_user ON orders(user_id);
CREATE INDEX idx_orders_created ON orders(created_at);
-- Lưu ý: SQL Server không index trực tiếp JSON như Postgres, 
-- ta thường dùng Computed Column hoặc Full Text Search nếu cần tìm sâu.
GO

-- =============================================
-- 8. SEED DATA (Dữ liệu mẫu - Có 'N' trước chuỗi để hỗ trợ tiếng Việt)
-- =============================================
--INSERT INTO categories (name, slug, is_active) VALUES 
--(N'Laptop', 'laptop', 1),
--(N'Điện thoại', 'smart-phone', 1);

--INSERT INTO brands (name, origin) VALUES ('Apple', 'USA'), ('Samsung', 'Korea');

---- Insert JSON phải đúng chuẩn (dấu ngoặc kép ")
--INSERT INTO products (name, slug, brand_id, category_id, specifications, status) VALUES 
--(N'iPhone 15 Pro Max', 'iphone-15-pro-max', 1, 2, N'{"screen": "6.7 inch", "chip": "A17 Pro", "ram": "8GB"}', 'ACTIVE');

--INSERT INTO product_variants (product_id, sku, variant_name, price, original_price) VALUES 
--(1, 'IP15PM-256-TI', N'256GB - Titan Tự Nhiên', 28990000, 34990000);

--INSERT INTO warehouses (name, address) VALUES (N'Kho Tổng HUIT', N'140 Lê Trọng Tấn');

--INSERT INTO inventories (warehouse_id, variant_id, quantity_on_hand) VALUES (1, 1, 50);

--INSERT INTO product_serials (variant_id, serial_number, warehouse_id, status) VALUES 
--(1, 'IMEI123456789012345', 1, 'AVAILABLE');
--GO



---- Ví dụ: Lấy tất cả sản phẩm có RAM là 8GB từ chuỗi JSON
--SELECT id, name, JSON_VALUE(specifications, '$.ram') as ram
--FROM products
--WHERE JSON_VALUE(specifications, '$.ram') = '8GB';


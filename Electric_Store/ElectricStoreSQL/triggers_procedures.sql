/*
 * PROJECT: LOGIC LAYER (TRIGGERS & STORED PROCEDURES)
 * DATABASE: MICROSOFT SQL SERVER (T-SQL)
 * DATE: 2026-02-14
 * NOTE: Chạy file này SAU KHI chạy file schema tạo bảng.
 */

USE ElectricStore;
GO

-- =============================================
-- 1. TRIGGERS (TỰ ĐỘNG HÓA)
-- =============================================

-- 1.1. Trigger: Tự động cập nhật 'updated_at' khi sửa thông tin sản phẩm
CREATE OR ALTER TRIGGER trg_Products_UpdateTimestamp
ON products
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Chỉ cập nhật nếu dòng dữ liệu thực sự thay đổi
    IF NOT UPDATE(updated_at)
    BEGIN
        UPDATE p
        SET updated_at = GETDATE()
        FROM products p
        INNER JOIN inserted i ON p.id = i.id;
    END
END;
GO

-- 1.2. Trigger: Tự động đổi trạng thái IMEI thành 'SOLD' khi xuất kho bán
-- Logic: Khi bảng order_item_serials có dòng mới -> Tìm bảng product_serials update lại
CREATE OR ALTER TRIGGER trg_SoldSerial_UpdateStatus
ON order_item_serials
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Update trạng thái IMEI
    UPDATE ps
    SET status = 'SOLD',
        outbound_date = GETDATE(),
        -- Giả sử bảo hành mặc định 12 tháng (Thực tế nên lấy từ cấu hình Product)
        warranty_expire_date = DATEADD(MONTH, 12, GETDATE()) 
    FROM product_serials ps
    INNER JOIN inserted i ON ps.serial_number = i.serial_number;
END;
GO

-- =============================================
-- 2. STORED PROCEDURES (NGHIỆP VỤ)
-- =============================================

-- 2.1. Procedure: Nhập kho (Import Stock)
-- Input: JSON danh sách IMEI. VD: '["IMEI_A", "IMEI_B"]'
CREATE OR ALTER PROCEDURE sp_ImportStock
    @WarehouseID INT,
    @VariantID INT,
    @ImportPrice DECIMAL(15,2), -- Giá vốn nhập vào
    @ListIMEI_JSON NVARCHAR(MAX) 
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Đếm số lượng từ JSON
        DECLARE @Quantity INT;
        SELECT @Quantity = COUNT(*) FROM OPENJSON(@ListIMEI_JSON);

        IF @Quantity = 0
        BEGIN
            THROW 50001, 'Danh sách IMEI rỗng!', 1;
        END

        -- 2. Insert IMEI vào hệ thống (Nếu trùng IMEI sẽ lỗi ngay tại đây do Constraint Unique)
        INSERT INTO product_serials (variant_id, warehouse_id, serial_number, status, inbound_date)
        SELECT @VariantID, @WarehouseID, value, 'AVAILABLE', GETDATE()
        FROM OPENJSON(@ListIMEI_JSON);

        -- 3. Cập nhật tồn kho (Upsert: Có thì Update, Chưa thì Insert)
        MERGE inventories AS target
        USING (SELECT @WarehouseID AS wid, @VariantID AS vid) AS source
        ON (target.warehouse_id = source.wid AND target.variant_id = source.vid)
        WHEN MATCHED THEN
            UPDATE SET quantity_on_hand = quantity_on_hand + @Quantity, 
                       last_updated = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (warehouse_id, variant_id, quantity_on_hand, quantity_reserved)
            VALUES (@WarehouseID, @VariantID, @Quantity, 0);

        -- 4. Ghi Nhật ký kho (Stock Movement)
        INSERT INTO stock_movements (warehouse_id, variant_id, quantity, type, note)
        VALUES (@WarehouseID, @VariantID, @Quantity, 'PURCHASE', N'Nhập hàng từ NCC (Kèm IMEI)');

        -- 5. Cập nhật giá vốn mới nhất cho sản phẩm
        UPDATE product_variants 
        SET cost_price = @ImportPrice 
        WHERE id = @VariantID;

        COMMIT TRANSACTION;
        PRINT N'Nhập kho thành công ' + CAST(@Quantity AS NVARCHAR) + N' thiết bị.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        -- Ném lỗi ra để Backend bắt được (VD: Trùng IMEI)
        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR (@ErrorMessage, 16, 1);
    END CATCH
END;
GO

-- 2.2. Procedure: Tạo đơn hàng (Checkout)
-- Input JSON Items: '[{"variant_id": 1, "quantity": 1, "price": 28000000}]'
CREATE OR ALTER PROCEDURE sp_CreateOrder
    @UserID INT,
    @ShippingAddressJSON NVARCHAR(MAX),
    @PaymentMethod VARCHAR(50),
    @OrderItemsJSON NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Tạo Mã đơn hàng (Format: ORD + YYMMDD + Random số)
        DECLARE @OrderCode VARCHAR(20) = 'ORD-' + FORMAT(GETDATE(), 'yyMMdd') + '-' + LEFT(NEWID(), 4);
        
        -- 2. Tính tổng tiền (Backend nên tính trước, nhưng DB tính lại để bảo mật)
        DECLARE @TotalAmount DECIMAL(15,2);
        SELECT @TotalAmount = SUM(quantity * price)
        FROM OPENJSON(@OrderItemsJSON) 
        WITH (quantity INT, price DECIMAL(15,2));

        -- 3. Insert Order Header
        DECLARE @NewOrderID INT;
        INSERT INTO orders (code, user_id, subtotal, total, payment_method, shipping_address, status)
        VALUES (@OrderCode, @UserID, @TotalAmount, @TotalAmount, @PaymentMethod, @ShippingAddressJSON, 'PENDING');
        
        SET @NewOrderID = SCOPE_IDENTITY();

        -- 4. Insert Order Items
        INSERT INTO order_items (order_id, variant_id, product_name, sku, quantity, price, total_price)
        SELECT 
            @NewOrderID, 
            j.variant_id, 
            p.name + ' ' + v.variant_name, -- Snapshot tên lúc mua
            v.sku, 
            j.quantity, 
            j.price, 
            (j.quantity * j.price)
        FROM OPENJSON(@OrderItemsJSON) WITH (variant_id INT, quantity INT, price DECIMAL(15,2)) j
        JOIN product_variants v ON j.variant_id = v.id
        JOIN products p ON v.product_id = p.id;

        -- 5. Giữ chỗ tồn kho (Reserved Stock)
        -- Trừ 'On Hand' và cộng vào 'Reserved'. Khi nào huỷ đơn thì trả lại.
        -- Lưu ý: Ở đây giả định lấy từ Kho số 1. Thực tế cần logic chọn kho.
        UPDATE inv
        SET quantity_on_hand = quantity_on_hand - j.quantity,
            quantity_reserved = quantity_reserved + j.quantity
        FROM inventories inv
        JOIN OPENJSON(@OrderItemsJSON) WITH (variant_id INT, quantity INT) j
        ON inv.variant_id = j.variant_id
        WHERE inv.warehouse_id = 1; 

        -- Kiểm tra nếu tồn kho bị âm thì Rollback ngay
        IF EXISTS (SELECT 1 FROM inventories WHERE quantity_on_hand < 0)
        BEGIN
            THROW 50002, 'Sản phẩm đã hết hàng, không thể đặt!', 1;
        END

        COMMIT TRANSACTION;
        
        -- Trả về kết quả cho Backend
        SELECT @NewOrderID AS OrderID, @OrderCode AS OrderCode, N'Đặt hàng thành công' AS Message;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        DECLARE @Msg NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR (@Msg, 16, 1);
    END CATCH
END;
GO

-- 2.3. Procedure: Báo cáo Doanh thu theo ngày (Dashboard)
CREATE OR ALTER PROCEDURE sp_Report_DailyRevenue
    @FromDate DATE,
    @ToDate DATE
AS
BEGIN
    SELECT 
        CAST(created_at AS DATE) as ReportDate,
        COUNT(id) as TotalOrders,
        SUM(total) as Revenue,
        SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END) as CancelledOrders
    FROM orders
    WHERE created_at BETWEEN @FromDate AND DATEADD(day, 1, @ToDate)
    GROUP BY CAST(created_at AS DATE)
    ORDER BY ReportDate DESC;
END;
GO
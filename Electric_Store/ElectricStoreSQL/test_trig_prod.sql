-- Nhập 2 cái iPhone vào kho 1
EXEC sp_ImportStock 
    @WarehouseID = 1, 
    @VariantID = 1, 
    @ImportPrice = 25000000, 
    @ListIMEI_JSON = N'["IMEI_TEST_01", "IMEI_TEST_02"]';

-- Kiểm tra kết quả:
SELECT * FROM product_serials; -- Phải có 2 dòng mới
SELECT * FROM inventories;     -- Số lượng on_hand phải tăng lên




-- Giả lập User 1 đặt mua 1 cái (VariantID = 1)
EXEC sp_CreateOrder 
    @UserID = 1, 
    @ShippingAddressJSON = N'{"city": "HCM", "street": "Le Trong Tan"}', 
    @PaymentMethod = 'COD',
    @OrderItemsJSON = N'[{"variant_id": 1, "quantity": 1, "price": 28990000}]';

-- Kiểm tra kết quả:
SELECT * FROM orders; -- Phải có đơn mới
SELECT * FROM inventories; -- quantity_on_hand giảm 1, quantity_reserved tăng 1
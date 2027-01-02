-- dwh.usp_load_facts: full rebuild of fact_sales (one row per order line).
-- Must run AFTER usp_load_dimensions, because it looks up the surrogate keys.

CREATE   PROCEDURE dwh.usp_load_facts
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE dwh.fact_sales;

    INSERT INTO dwh.fact_sales
        (order_id, line_no, date_key, customer_key, product_key, quantity, unit_price, sales_amount, ship_date, days_to_ship)
    SELECT
        d.SalesOrderID                                                   AS order_id,
        ROW_NUMBER() OVER (PARTITION BY d.SalesOrderID
                           ORDER BY d.SalesOrderDetailID)                AS line_no,
        YEAR(h.OrderDate) * 10000 + MONTH(h.OrderDate) * 100 + DAY(h.OrderDate) AS date_key,
        dc.customer_key,
        dp.product_key,
        d.OrderQty                                                       AS quantity,
        d.UnitPrice                                                      AS unit_price,
        -- LineTotal is a computed column in the source and is not copied to stg,
        -- so apply its formula: UnitPrice * (1 - UnitPriceDiscount) * OrderQty.
        CAST(COALESCE(d.UnitPrice * (1.0 - d.UnitPriceDiscount) * d.OrderQty, 0)
             AS DECIMAL(19, 4))                                          AS sales_amount,
        -- Both stay NULL until the order has shipped.
        CAST(h.ShipDate AS DATE)                                         AS ship_date,
        DATEDIFF(DAY, h.OrderDate, h.ShipDate)                           AS days_to_ship
    FROM stg.SalesOrderDetail AS d
    INNER JOIN stg.SalesOrderHeader AS h
        ON h.SalesOrderID = d.SalesOrderID
    INNER JOIN dwh.dim_customer AS dc
        ON dc.customer_id = h.CustomerID
    INNER JOIN dwh.dim_product AS dp
        ON dp.product_id = d.ProductID;
END;

GO
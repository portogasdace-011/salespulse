-- dwh.usp_truncate_stg: empties all staging tables.
-- Call it as the FIRST pipeline activity (Stored procedure activity) so every load
-- is a full reload. Alternatively set "Pre-copy script" on each Copy activity to
-- TRUNCATE TABLE stg.<name>.

CREATE   PROCEDURE dwh.usp_truncate_stg
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE stg.Customer;
    TRUNCATE TABLE stg.Address;
    TRUNCATE TABLE stg.CustomerAddress;
    TRUNCATE TABLE stg.ProductCategory;
    TRUNCATE TABLE stg.Product;
    TRUNCATE TABLE stg.SalesOrderHeader;
    TRUNCATE TABLE stg.SalesOrderDetail;
END;

GO
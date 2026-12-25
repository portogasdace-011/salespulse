-- dwh.usp_load_dimensions: full rebuild of dim_customer, dim_product, dim_date from stg.

CREATE   PROCEDURE dwh.usp_load_dimensions
AS
BEGIN
    SET NOCOUNT ON;

    ------------------------------------------------------------------
    -- dim_customer: one row per customer.
    -- City/country come from the customer's Main Office address; if a
    -- customer has none, fall back to their lowest AddressID.
    ------------------------------------------------------------------
    TRUNCATE TABLE dwh.dim_customer;

    INSERT INTO dwh.dim_customer (customer_key, customer_id, customer_name, city, country)
    SELECT
        ROW_NUMBER() OVER (ORDER BY c.CustomerID) AS customer_key,
        c.CustomerID,
        c.CompanyName,
        a.City,
        a.CountryRegion
    FROM stg.Customer AS c
    LEFT JOIN
    (
        SELECT
            ca.CustomerID,
            ca.AddressID,
            ROW_NUMBER() OVER (
                PARTITION BY ca.CustomerID
                ORDER BY CASE WHEN ca.AddressType = 'Main Office' THEN 0 ELSE 1 END,
                         ca.AddressID
            ) AS rn
        FROM stg.CustomerAddress AS ca
    ) AS pick
        ON pick.CustomerID = c.CustomerID AND pick.rn = 1
    LEFT JOIN stg.Address AS a
        ON a.AddressID = pick.AddressID;

    ------------------------------------------------------------------
    -- dim_product: one row per product.
    -- Category is the PARENT category (e.g. Bikes), falling back to the
    -- product's own category if it has no parent.
    ------------------------------------------------------------------
    TRUNCATE TABLE dwh.dim_product;

    INSERT INTO dwh.dim_product (product_key, product_id, product_name, category)
    SELECT
        ROW_NUMBER() OVER (ORDER BY p.ProductID) AS product_key,
        p.ProductID,
        p.Name,
        COALESCE(parent.Name, pc.Name) AS category
    FROM stg.Product AS p
    LEFT JOIN stg.ProductCategory AS pc
        ON pc.ProductCategoryID = p.ProductCategoryID
    LEFT JOIN stg.ProductCategory AS parent
        ON parent.ProductCategoryID = pc.ParentProductCategoryID;

    ------------------------------------------------------------------
    -- dim_date: one row per day from the earliest to the latest order
    -- date in the data (shifted per client, so never a fixed range).
    -- Day numbers come from a 10 x 10 x 10 x 10 digit cross join
    -- (up to 10,000 days); Fabric Warehouse has no recursive CTEs.
    ------------------------------------------------------------------
    TRUNCATE TABLE dwh.dim_date;

    DECLARE @min_date DATE = (SELECT CAST(MIN(OrderDate) AS DATE) FROM stg.SalesOrderHeader);
    DECLARE @max_date DATE = (SELECT CAST(MAX(OrderDate) AS DATE) FROM stg.SalesOrderHeader);

    IF @min_date IS NOT NULL
    BEGIN
        WITH digits AS
        (
            SELECT d FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS v(d)
        ),
        numbers AS
        (
            SELECT d1.d + 10 * d2.d + 100 * d3.d + 1000 * d4.d AS n
            FROM digits d1
            CROSS JOIN digits d2
            CROSS JOIN digits d3
            CROSS JOIN digits d4
        ),
        days AS
        (
            SELECT DATEADD(DAY, n, @min_date) AS dt
            FROM numbers
            WHERE n <= DATEDIFF(DAY, @min_date, @max_date)
        )
        INSERT INTO dwh.dim_date (date_key, [date], [month], [year])
        SELECT
            YEAR(dt) * 10000 + MONTH(dt) * 100 + DAY(dt),
            dt,
            MONTH(dt),
            YEAR(dt)
        FROM days;
    END;
END;

GO
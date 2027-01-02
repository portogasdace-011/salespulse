CREATE TABLE [dwh].[fact_sales] (
    [order_id]     INT             NOT NULL,
    [line_no]      INT             NOT NULL,
    [date_key]     INT             NOT NULL,
    [customer_key] INT             NOT NULL,
    [product_key]  INT             NOT NULL,
    [quantity]     INT             NOT NULL,
    [unit_price]   DECIMAL (19, 4) NOT NULL,
    [sales_amount] DECIMAL (19, 4) NOT NULL,
    [ship_date]    DATE            NULL,
    [days_to_ship] INT             NULL
);


GO
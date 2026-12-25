CREATE TABLE [dwh].[dim_customer] (
    [customer_key]  INT           NOT NULL,
    [customer_id]   INT           NOT NULL,
    [customer_name] VARCHAR (256) NULL,
    [city]          VARCHAR (100) NULL,
    [country]       VARCHAR (100) NULL
);


GO
CREATE TABLE [stg].[SalesOrderDetail] (
    [SalesOrderID]       INT              NULL,
    [SalesOrderDetailID] INT              NULL,
    [OrderQty]           SMALLINT         NULL,
    [ProductID]          INT              NULL,
    [UnitPrice]          DECIMAL (19, 4)  NULL,
    [UnitPriceDiscount]  DECIMAL (19, 4)  NULL,
    [rowguid]            UNIQUEIDENTIFIER NULL,
    [ModifiedDate]       DATETIME2 (3)    NULL
);


GO
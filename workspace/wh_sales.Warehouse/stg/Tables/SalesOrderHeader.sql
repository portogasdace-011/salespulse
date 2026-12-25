CREATE TABLE [stg].[SalesOrderHeader] (
    [SalesOrderID]           INT              NULL,
    [RevisionNumber]         INT              NULL,
    [OrderDate]              DATETIME2 (3)    NULL,
    [DueDate]                DATETIME2 (3)    NULL,
    [ShipDate]               DATETIME2 (3)    NULL,
    [Status]                 INT              NULL,
    [OnlineOrderFlag]        BIT              NULL,
    [PurchaseOrderNumber]    VARCHAR (8000)   NULL,
    [AccountNumber]          VARCHAR (8000)   NULL,
    [CustomerID]             INT              NULL,
    [ShipToAddressID]        INT              NULL,
    [BillToAddressID]        INT              NULL,
    [ShipMethod]             VARCHAR (8000)   NULL,
    [CreditCardApprovalCode] VARCHAR (15)     NULL,
    [SubTotal]               DECIMAL (19, 4)  NULL,
    [TaxAmt]                 DECIMAL (19, 4)  NULL,
    [Freight]                DECIMAL (19, 4)  NULL,
    [Comment]                VARCHAR (8000)   NULL,
    [rowguid]                UNIQUEIDENTIFIER NULL,
    [ModifiedDate]           DATETIME2 (3)    NULL
);


GO
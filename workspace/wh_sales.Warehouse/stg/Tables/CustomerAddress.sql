CREATE TABLE [stg].[CustomerAddress] (
    [CustomerID]   INT              NULL,
    [AddressID]    INT              NULL,
    [AddressType]  VARCHAR (8000)   NULL,
    [rowguid]      UNIQUEIDENTIFIER NULL,
    [ModifiedDate] DATETIME2 (3)    NULL
);


GO
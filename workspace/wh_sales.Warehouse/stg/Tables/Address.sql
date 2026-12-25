CREATE TABLE [stg].[Address] (
    [AddressID]     INT              NULL,
    [AddressLine1]  VARCHAR (8000)   NULL,
    [AddressLine2]  VARCHAR (8000)   NULL,
    [City]          VARCHAR (8000)   NULL,
    [StateProvince] VARCHAR (8000)   NULL,
    [CountryRegion] VARCHAR (8000)   NULL,
    [PostalCode]    VARCHAR (8000)   NULL,
    [rowguid]       UNIQUEIDENTIFIER NULL,
    [ModifiedDate]  DATETIME2 (3)    NULL
);


GO
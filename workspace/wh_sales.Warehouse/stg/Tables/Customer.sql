CREATE TABLE [stg].[Customer] (
    [CustomerID]   INT              NULL,
    [NameStyle]    BIT              NULL,
    [Title]        VARCHAR (8000)   NULL,
    [FirstName]    VARCHAR (8000)   NULL,
    [MiddleName]   VARCHAR (8000)   NULL,
    [LastName]     VARCHAR (8000)   NULL,
    [Suffix]       VARCHAR (8000)   NULL,
    [CompanyName]  VARCHAR (8000)   NULL,
    [SalesPerson]  VARCHAR (8000)   NULL,
    [EmailAddress] VARCHAR (8000)   NULL,
    [Phone]        VARCHAR (8000)   NULL,
    [PasswordHash] VARCHAR (128)    NULL,
    [PasswordSalt] VARCHAR (10)     NULL,
    [rowguid]      UNIQUEIDENTIFIER NULL,
    [ModifiedDate] DATETIME2 (3)    NULL
);


GO
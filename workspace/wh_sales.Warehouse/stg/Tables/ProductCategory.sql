CREATE TABLE [stg].[ProductCategory] (
    [ProductCategoryID]       INT              NULL,
    [ParentProductCategoryID] INT              NULL,
    [Name]                    VARCHAR (8000)   NULL,
    [rowguid]                 UNIQUEIDENTIFIER NULL,
    [ModifiedDate]            DATETIME2 (3)    NULL
);


GO
CREATE TABLE [stg].[Product] (
    [ProductID]              INT              NULL,
    [Name]                   VARCHAR (8000)   NULL,
    [ProductNumber]          VARCHAR (8000)   NULL,
    [Color]                  VARCHAR (8000)   NULL,
    [StandardCost]           DECIMAL (19, 4)  NULL,
    [ListPrice]              DECIMAL (19, 4)  NULL,
    [Size]                   VARCHAR (8000)   NULL,
    [Weight]                 DECIMAL (8, 2)   NULL,
    [ProductCategoryID]      INT              NULL,
    [ProductModelID]         INT              NULL,
    [SellStartDate]          DATETIME2 (3)    NULL,
    [SellEndDate]            DATETIME2 (3)    NULL,
    [DiscontinuedDate]       DATETIME2 (3)    NULL,
    [ThumbNailPhoto]         VARBINARY (8000) NULL,
    [ThumbnailPhotoFileName] VARCHAR (8000)   NULL,
    [rowguid]                UNIQUEIDENTIFIER NULL,
    [ModifiedDate]           DATETIME2 (3)    NULL
);


GO
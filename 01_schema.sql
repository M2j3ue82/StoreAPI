/* ============================================================================
   Store API - database schema (SQL Server)

   How to run:
     SSMS    : File > Open > this file > Execute (F5)
     sqlcmd  : sqlcmd -S .\SQLEXPRESS -E -i 01_schema.sql
   The script is safe to run more than once: it only creates what is missing.

   Tables and relationships
     Categories 1 --- * Products
     Users      1 --- * Orders
     Orders     1 --- * OrderItems * --- 1 Products     (Orders <-> Products is many-to-many)
   ============================================================================ */

IF DB_ID(N'StoreDb') IS NULL
    CREATE DATABASE StoreDb;
GO

USE StoreDb;
GO

/* ---------------------------------------------------------------- Categories */
IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Categories
    (
        Id          INT           IDENTITY(1, 1) NOT NULL,
        Name        NVARCHAR(100) NOT NULL,
        Description NVARCHAR(500) NULL,
        CreatedAt   DATETIME2(7)  NOT NULL CONSTRAINT DF_Categories_CreatedAt DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_Categories      PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT UQ_Categories_Name UNIQUE (Name)
    );
END
GO

/* ------------------------------------------------------------------ Products */
IF OBJECT_ID(N'dbo.Products', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Products
    (
        Id          INT            IDENTITY(1, 1) NOT NULL,
        Name        NVARCHAR(150)  NOT NULL,
        Description NVARCHAR(1000) NULL,
        Price       DECIMAL(18, 2) NOT NULL,
        Stock       INT            NOT NULL CONSTRAINT DF_Products_Stock     DEFAULT (0),
        CategoryId  INT            NOT NULL,
        CreatedAt   DATETIME2(7)   NOT NULL CONSTRAINT DF_Products_CreatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedAt   DATETIME2(7)   NULL,
        RowVersion  ROWVERSION     NOT NULL,   -- optimistic concurrency token used by EF Core

        CONSTRAINT PK_Products            PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT FK_Products_Categories FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT CK_Products_Price      CHECK (Price >= 0),
        CONSTRAINT CK_Products_Stock      CHECK (Stock >= 0)
    );

    CREATE NONCLUSTERED INDEX IX_Products_CategoryId ON dbo.Products (CategoryId);
END
GO

/* --------------------------------------------------------------------- Users */
IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users
    (
        Id           INT           IDENTITY(1, 1) NOT NULL,
        Username     NVARCHAR(50)  NOT NULL,
        Email        NVARCHAR(150) NOT NULL,
        PasswordHash NVARCHAR(500) NOT NULL,   -- ASP.NET Core Identity PBKDF2 hash, never the plain password
        Role         NVARCHAR(20)  NOT NULL CONSTRAINT DF_Users_Role      DEFAULT (N'User'),
        CreatedAt    DATETIME2(7)  NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_Users          PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT UQ_Users_Username UNIQUE (Username),
        CONSTRAINT UQ_Users_Email    UNIQUE (Email),
        CONSTRAINT CK_Users_Role     CHECK (Role IN (N'Admin', N'User'))
    );
END
GO

/* -------------------------------------------------------------------- Orders */
IF OBJECT_ID(N'dbo.Orders', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Orders
    (
        Id          INT            IDENTITY(1, 1) NOT NULL,
        UserId      INT            NOT NULL,
        OrderDate   DATETIME2(7)   NOT NULL CONSTRAINT DF_Orders_OrderDate DEFAULT (SYSUTCDATETIME()),
        Status      NVARCHAR(20)   NOT NULL CONSTRAINT DF_Orders_Status    DEFAULT (N'Pending'),
        TotalAmount DECIMAL(18, 2) NOT NULL,

        CONSTRAINT PK_Orders        PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT FK_Orders_Users  FOREIGN KEY (UserId) REFERENCES dbo.Users (Id),
        CONSTRAINT CK_Orders_Status CHECK (Status IN (N'Pending', N'Shipped', N'Delivered', N'Cancelled')),
        CONSTRAINT CK_Orders_Total  CHECK (TotalAmount >= 0)
    );

    CREATE NONCLUSTERED INDEX IX_Orders_UserId ON dbo.Orders (UserId);
END
GO

/* --------------------------------------------------------------- OrderItems */
IF OBJECT_ID(N'dbo.OrderItems', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.OrderItems
    (
        Id        INT            IDENTITY(1, 1) NOT NULL,
        OrderId   INT            NOT NULL,
        ProductId INT            NOT NULL,
        Quantity  INT            NOT NULL,
        UnitPrice DECIMAL(18, 2) NOT NULL,   -- price at the time of purchase

        CONSTRAINT PK_OrderItems          PRIMARY KEY CLUSTERED (Id),
        CONSTRAINT FK_OrderItems_Orders   FOREIGN KEY (OrderId)   REFERENCES dbo.Orders (Id) ON DELETE CASCADE,
        CONSTRAINT FK_OrderItems_Products FOREIGN KEY (ProductId) REFERENCES dbo.Products (Id),
        CONSTRAINT UQ_OrderItems_Order_Product UNIQUE (OrderId, ProductId),
        CONSTRAINT CK_OrderItems_Quantity  CHECK (Quantity > 0),
        CONSTRAINT CK_OrderItems_UnitPrice CHECK (UnitPrice >= 0)
    );

    CREATE NONCLUSTERED INDEX IX_OrderItems_ProductId ON dbo.OrderItems (ProductId);
END
GO

PRINT N'StoreDb schema is ready.';
GO

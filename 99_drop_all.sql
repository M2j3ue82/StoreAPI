/* ============================================================================
   Store API - RESET (development only)
   Deletes ALL tables and data of StoreDb. Run 01_schema.sql and 02_seed.sql afterwards.
   ============================================================================ */

USE StoreDb;
GO

DROP TABLE IF EXISTS dbo.OrderItems;
DROP TABLE IF EXISTS dbo.Orders;
DROP TABLE IF EXISTS dbo.Products;
DROP TABLE IF EXISTS dbo.Users;
DROP TABLE IF EXISTS dbo.Categories;
GO

PRINT N'All StoreDb tables were dropped.';
GO

/* ============================================================================
   Store API - sample data
   Run AFTER 01_schema.sql. Safe to run more than once.

   Accounts (change these passwords for anything other than a local demo!):
     admin / Admin@123   -> role Admin
     demo  / Demo@123    -> role User
   The values stored below are ASP.NET Core Identity PBKDF2 hashes, not the passwords.
   ============================================================================ */

USE StoreDb;
GO

/* ---------------------------------------------------------------- Categories */
IF NOT EXISTS (SELECT 1 FROM dbo.Categories)
BEGIN
    INSERT INTO dbo.Categories (Name, Description)
    VALUES (N'Electronics',     N'Phones, laptops and accessories'),
           (N'Books',           N'Programming, data and fiction books'),
           (N'Home & Kitchen',  N'Everything for the house'),
           (N'Sports',          N'Fitness and outdoor equipment');
END
GO

/* ------------------------------------------------------------------ Products */
IF NOT EXISTS (SELECT 1 FROM dbo.Products)
BEGIN
    INSERT INTO dbo.Products (Name, Description, Price, Stock, CategoryId)
    SELECT v.Name, v.Description, v.Price, v.Stock, c.Id
    FROM (VALUES
        (N'Wireless Mouse',        N'2.4 GHz, silent clicks',               19.99, 150, N'Electronics'),
        (N'Mechanical Keyboard',   N'Blue switches, full size',             59.50,  80, N'Electronics'),
        (N'USB-C Charger 65W',     N'Fast charger for laptops and phones',  34.00, 120, N'Electronics'),
        (N'Clean Code',            N'A handbook of agile software craftsmanship', 29.90, 40, N'Books'),
        (N'Python for Data Analysis', N'Data wrangling with pandas',        39.90,  35, N'Books'),
        (N'Non-stick Frying Pan',  N'28 cm, induction compatible',          24.75,  60, N'Home & Kitchen'),
        (N'Electric Kettle',       N'1.7 L, auto shut-off',                 21.00,  90, N'Home & Kitchen'),
        (N'Yoga Mat',              N'6 mm thick, non-slip',                 14.25, 110, N'Sports'),
        (N'Adjustable Dumbbell',   N'2 - 20 kg',                            89.00,  25, N'Sports'),
        (N'Water Bottle 1L',       N'BPA free',                              7.50, 200, N'Sports')
    ) AS v (Name, Description, Price, Stock, CategoryName)
    INNER JOIN dbo.Categories AS c ON c.Name = v.CategoryName;
END
GO

/* --------------------------------------------------------------------- Users */
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Username = N'admin')
    INSERT INTO dbo.Users (Username, Email, PasswordHash, Role)
    VALUES (N'admin', N'admin@store.local',
            N'AQAAAAIAAYagAAAAEIbHFZQGHkYXU4i/qzEi7RgM+82O+agxSvSkBq/5Ul+ZPHHjEz0hdOeoU0zAsH3Xcw==',
            N'Admin');
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Username = N'demo')
    INSERT INTO dbo.Users (Username, Email, PasswordHash, Role)
    VALUES (N'demo', N'demo@store.local',
            N'AQAAAAIAAYagAAAAEH/0+Y2s2diG6AwVh4fjnB15UJhI67vwZzqDEHrqIm8HPpS9IGJzgYBfBj34bZiU7A==',
            N'User');
GO

PRINT N'Sample data inserted.';
GO

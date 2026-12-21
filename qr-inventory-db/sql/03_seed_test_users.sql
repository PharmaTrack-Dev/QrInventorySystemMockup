/* =====================================================================
   03_seed_test_users.sql  -  placeholder users for testing. FAKE.
   No passwords: PasswordHash stays NULL until login is built.
   ===================================================================== */

USE QrInventoryDb;
GO
SET NOCOUNT ON;

INSERT INTO dbo.Users (FullName, Email, Role) VALUES
    (N'Test User',  N'test.user@example.com',  N'Staff'),   -- Id 1
    (N'Test Admin', N'test.admin@example.com', N'Admin');   -- Id 2

PRINT 'Test users added. Try 04_try_it.sql';
GO

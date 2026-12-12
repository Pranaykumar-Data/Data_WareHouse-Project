/*
=======================================================
Database and Schema Creation
=======================================================
Script Overview:
This script is responsible for creating a database named 'DataWarehouse'.
Before creation, it checks whether the database already exists.
If an existing database is found, it will be deleted and a fresh one will be created.

After creating the database, the script also creates three separate schemas:
'bronze', 'silver', and 'gold' to organize the data warehouse layers.

IMPORTANT WARNING:
If the 'DataWarehouse' database already exists, this script will permanently
delete it along with all the data stored inside it before creating a new one.

Make sure to take the necessary backups before executing this script.
*/

USE master;
GO

-- Drop and recreate the 'DataWarehouse' database
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'DataWarehouse')
BEGIN
      ALTER DATABASE DataWarehouse SET SINGLE_USER WITH ROLLBACK IMMEDIA
      DROP DATABASE DataWarehouse;
END:
GO

-- Create the 'DataWarehouse' database
CREATE DATABASE DataWarehouse;
GO

USE DataWareHouse;
GO 
CREATE SCHEMA bronze;
GO 
CREATE SCHEMA sliver;
GO
CREATE SCHEMA gold;
GO

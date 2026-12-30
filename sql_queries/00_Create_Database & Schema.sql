/********************************************************************************************
 SCRIPT NAME : DATABASE & SCHEMA SETUP
 DESCRIPTION :
     CREATES THE ShopSphereDB DATABASE AND THE BRONZE, SILVER AND GOLD SCHEMAS.
 WARNING     : DROPS AND RECREATES ShopShopSphereDB IF IT ALREADY EXISTS.
********************************************************************************************/

USE master;

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'ShopSphereDB')
BEGIN
	ALTER DATABASE ShopShopSphereDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
	DROP DATABASE ShopShopSphereDB;
END;
GO

-- Create the 'ShopShopSphereDB' Database
CREATE DATABASE ShopSphereDB;
GO

USE ShopSphereDB;
GO

-- Create Medallion Architecture Schemas
CREATE SCHEMA bronze;		-- Raw ingestion: no transformation permitted
GO
CREATE SCHEMA silver;		-- Cleaned data:  standardised, deduplicated, validated
GO
CREATE SCHEMA gold;			-- Analytical mart: star schema for reporting and insights
GO

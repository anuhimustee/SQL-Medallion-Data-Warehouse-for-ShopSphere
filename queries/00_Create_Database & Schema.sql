/********************************************************************************************
 SCRIPT NAME : DATABASE & SCHEMA SETUP
 DESCRIPTION :
     CREATES THE SphereDW DATABASE AND THE BRONZE, SILVER AND GOLD SCHEMAS.
 WARNING     : DROPS AND RECREATES ShopSphereDW IF IT ALREADY EXISTS.
********************************************************************************************/

USE master;

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'SphereDW')
BEGIN
	ALTER DATABASE ShopSphereDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
	DROP DATABASE ShopSphereDW;
END;
GO

-- Create the 'ShopSphereDW' Database
CREATE DATABASE SphereDW;
GO

USE SphereDW;
GO

-- Create Medallion Architecture Schemas
CREATE SCHEMA bronze;		-- Raw ingestion: no transformation permitted
GO
CREATE SCHEMA silver;		-- Cleaned data:  standardised, deduplicated, validated
GO
CREATE SCHEMA gold;			-- Analytical mart: star schema for reporting and insights
GO

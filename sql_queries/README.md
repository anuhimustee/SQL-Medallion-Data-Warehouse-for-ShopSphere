## 🚀 Project Requirements

### Building the Data Warehouse (Data Engineering)

#### Objective
This project sets to develop a modern data warehouse using **SQL Server** to consolidate e-commerce transaction
data from two channels, enabling unified analytical reporting and informed decision-making.

#### Specifications
- **Data Sources**: Import data from two source systems (**Website Platform** and **Mobile
  Application**) provided as CSV files
- **Data Quality**: Cleanse and resolve data quality issues prior to analysis including
  mixed date formats, inconsistent status codes, currency encoding corruption, duplicate
  records, and null values
- **Integration**: Combine both sources into a single unified data model designed for
  analytical queries using a star schema
- **Scope**: Full historical dataset covering January 2023 — December 2024
- **Documentation**: Provide clear documentation of the data model to support both business
  stakeholders and analytics teams

---

## 🏗️ Medallion Architecture

The entire pipeline is built on a three-layer **Medallion Architecture**:
```
Bronze (Raw Ingestion)
    └── Silver (Cleaning & Standardisation)
            └── Gold (Star Schema & Analytics)
```

| Layer | Purpose | Load Type |
|-------|---------|-----------|
| Bronze | Raw ingestion — no transformations, all columns NVARCHAR | TRUNCATE + BULK INSERT |
| Silver | Cleaning, deduplication, type casting, standardisation | TRUNCATE + CTE INSERT |
| Gold | Star schema — surrogate keys, USD conversion, analytical flags | FULL REBUILD |

---


## 🛠️ Tools & Technologies

| Category | Technology |
|----------|------------|
| Database | Microsoft SQL Server 2019+ |
| Language | T-SQL |
| Architecture | Medallion (Bronze / Silver / Gold) |
| Data Modeling | Star Schema (Kimball) |
| Source Data | CSV Files (2 sources, 76,685 rows) |
| Ingestion | BULK INSERT |
| Transformation | CTEs, Window Functions, TRY_CAST |
| Analytics | SQL Queries — RFM, Basket Analysis, KPIs |
| Version Control | Git & GitHub |

---

---

## 🔄 Pipeline Orchestration

All load procedures are wrapped in a single master orchestrator:
```sql
EXEC dbo.run_full_pipeline;
```

**Execution order:**
1. `bronze.load_bronze`
2. `silver.load_silver_website_orders`
3. `silver.load_silver_mobile_app_transactions`
4. `gold.load_gold`

Full error handling and batch timing logged at each stage.

---

## ▶️ How to Run

**Prerequisites:**
- Microsoft SQL Server 2019 or later
- SSMS or Azure Data Studio
- CSV dataset files

**Steps:**
1. Run [`init_database.sql`](Queries/Database%20Schema%20Creation/init_database.sql) — creates `ShopSphereDB` and all three schemas
2. Update file paths in [`Bronze_Layer/Script.sql`](Queries/Bronze_Layer/Script.sql) to match your local CSV locations
3. Run scripts in order: Database Schema → Bronze → Silver → Gold
4. **OR** run [`One_Click_Procedure/Script.sql`](Queries/One_Click_Procedure/Script.sql) to execute all load procedures in one shot
5. Run [`Analysis_code.sql`](Exploration%20and%20Analysis/Analysis_code.sql) for all analytical outputs

---

- 00_Create_Database.sql                # Database and three schemas
- 01_Bronze_Layer.sql                   # Raw tables and BULK INSERT
- 02_Silver_Layer.sql                   # Cleaning, standardising, flagging
- 03_Gold_Layer.sql                     # Star schema and load
- 04_Quality_Checks.sql                 # Checks for all three layers
- 05_Analysis.sql                       # KPIs and the four deliverables

## SQL Project Query

| SQL Resources | Scripts Name |
|----------|------|
| Database Initialisation | 00_Create_Database.sql  |
| Bronze Layer | 01_Bronze_Layer.sql  |
| Silver Layer | 02_Silver_Layer.sql |
| Gold Layer | 03_Gold_Layer.sql |
| Pipeline Tests | 04_Quality_Checks.sql |
| Analysis Code  | 05_Analysis.sql |


---

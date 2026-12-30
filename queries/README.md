
├── sql/
│   ├── 00_Create_Database.sql                # Database and three schemas
│   ├── 01_Bronze_Layer.sql                   # Raw tables and BULK INSERT
│   ├── 02_Silver_Layer.sql                   # Cleaning, standardising, flagging
│   ├── 03_Gold_Layer.sql                     # Star schema and load
│   ├── 04_Quality_Checks.sql                 # Checks for all three layers
│   ├── 05_Data_Quality_Scorecard.sql         # Bronze vs Silver
│   └── 06_Analysis.sql                       # KPIs and the four deliverables

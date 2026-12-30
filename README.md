# Supply Chain & Inventory Optimization Analytics

An end-to-end data analytics project focused on inventory health, procurement performance, supplier dependency, replenishment priorities, and order-picking operations. The project combines SQL analysis, Python exploratory data analysis, PySpark transformations in Databricks, and an interactive Power BI dashboard.

> **Project status:** Analysis and four-page Power BI dashboard completed.

---

## Overview

The project uses Microsoft's **WideWorldImporters sample database** to examine how inventory and procurement information can support operational decision-making.

The work moves through a complete analytics workflow:

1. Explore and validate the source data.
2. Analyze inventory, purchasing, suppliers, and picking operations using SQL.
3. Perform exploratory analysis with Python.
4. Transform and aggregate datasets with PySpark in Databricks.
5. prepare dashboard-ready Gold datasets.
6. Build an interactive Power BI dashboard.
7. Document findings, limitations, and suggested management actions.

**Analysis period:** January 2013 – May 2016  
**Dataset:** Microsoft WideWorldImporters (fictional sample business data)

## Business Questions

The analysis is designed to answer questions such as:

- How much inventory is recorded across the product range?
- Which products are below reorder or target stock levels?
- What replenishment quantities and estimated costs would bring those products back to target?
- How concentrated is procurement among suppliers?
- Which products account for the largest share of procurement value?
- Which suppliers and products should receive closer risk monitoring?
- What proportion of purchase-order quantities has been received?
- How many purchase orders remain open?
- How has order-picking completion changed over the analysis period?

## Key Findings

The following figures are based on the completed SQL, Python, and PySpark analyses. Financial values are shown in the source dataset's units; **the dataset does not establish a currency**.

| Area | Finding |
|---|---:|
| Products analyzed | 227 |
| Suppliers in procurement reporting | 7 |
| Recorded inventory quantity on hand | 30,343,296 |
| Estimated inventory value | 475,279,296.35 |
| Products below target stock | 4 |
| Products below reorder level | 2 |
| Units required to bring the four products to target | 89 |
| Estimated replenishment cost | 383.80 |
| Purchase orders | 2,074 |
| Finalized purchase orders | 2,072 |
| Open purchase orders | 2 |
| Procurement fulfillment rate | 99.75% |
| Ordered quantity | 10,310,535 |
| Received quantity | 10,284,586 |
| Outstanding quantity | 25,949 |

### Findings that merit attention

- **Supplier concentration:** Fabrikam, Inc. accounts for 71.80% and Litware, Inc. for 28.19% of recorded procurement value. Together, they represent approximately 99.98–99.99%.
- **Replenishment priorities:** Four products are below target stock; two are also below reorder level. The combined gap to target is 89 units, with an estimated replenishment cost of 383.80.
- **Product concentration:** 62 core products (27.31% of the product range) account for 83.94% of procurement value.
- **Product risk screening:** The rule-based model classifies 4 products as High Risk, 4 as Medium Risk, and 219 as Low Risk.
- **Picking operations:** The recorded picking completion rate is 95.81% overall. The annual rate declined from 97.75% in 2013 to 94.84% in 2015. The 2016 result covers January–May only.

These are analytical findings from a historical sample dataset, not statements about a live company's current operations.

## Power BI Dashboard

The Power BI report contains four pages:

| Page | Focus |
|---|---|
| **01 — Executive Overview** | High-level inventory, procurement, and operational KPIs |
| **02 — Inventory Analysis** | Stock position, inventory value, reorder thresholds, and product risk |
| **03 — Procurement Analysis** | Purchase orders, ordered and received quantities, outstanding procurement, and trends |
| **04 — Supplier Analysis** | Supplier procurement exposure, inventory exposure, supplier trends, and risk assessment |

### Dashboard screenshots

#### 01. Executive Overview
![Executive Overview](screenshots/01_Executive_Overview.png)

#### 02. Inventory Analysis
![Inventory Analysis](screenshots/02_Inventory_Analysis.png)

#### 03. Procurement Analysis
![Procurement Analysis](screenshots/03_Procurement_Analysis.png)

#### 04. Supplier Analysis
![Supplier Analysis](screenshots/04_Supplier_Analysis.png)

Open the Power BI report at `powerbi/01_power_bi.pbix`.

## Technology Stack

| Tool | Use |
|---|---|
| **Microsoft SQL Server** | Relational data exploration, validation, joins, aggregations, and business analysis |
| **Python** | Exploratory data analysis and supporting data preparation |
| **Pandas** | Tabular data inspection and analysis |
| **Apache Spark / PySpark** | Distributed-style DataFrame transformations, aggregations, joins, and window functions |
| **Databricks** | PySpark development and Gold dataset preparation |
| **Power BI** | Data modeling, DAX measures, interactive visuals, and dashboard reporting |
| **Jupyter Notebook** | Python and PySpark notebook development |
| **Git / GitHub** | Version control and project documentation |

## Project Workflow

```text
Microsoft WideWorldImporters sample database
                  |
                  v
       SQL exploration & analysis
                  |
                  v
        Python exploratory analysis
                  |
                  v
       Processed analytical datasets
                  |
                  v
       PySpark transformations
          in Databricks
                  |
                  v
          Gold analytical tables
                  |
                  v
         Power BI data model
                  |
                  v
        Four-page interactive report
                  |
                  v
       Business insights & actions
```

## Repository Structure

```text
Supply-Chain-Inventory-Analytics/
│
├── data/
│   ├── raw/                         # Original/source data
│   └── processed/                   # Prepared datasets used in analysis
│
├── databricks/
│   ├── documentations/              # Databricks-related documentation
│   ├── exports/
│   │   └── gold_tables/             # Exported Gold analytical tables
│   └── notebook/
│       ├── Supply_Chain_Analytics.ipynb
│       ├── Export_Gold_Tables.ipynb
│       └── README.md
│
├── notebooks/
│   ├── 01_python_eda.ipynb          # Python exploratory data analysis
│   └── 02_pyspark_supply_chain.ipynb
│
├── powerbi/
│   └── 01_power_bi.pbix             # Power BI dashboard
│
├── reports/
│   ├── business_insights/
│   │   ├── 01_SQL_Business_Insights.md
│   │   ├── 02_PySpark_Analysis.md
│   │   ├── 03_Executive_Business_Insights.md
│   │   └── replenishment_summary.csv
│   ├── charts/                      # Analysis charts
│   └── dashboard_documentation.md
│
├── screenshots/                     # Dashboard page screenshots
│   ├── 01_Executive_Overview.png
│   ├── 02_Inventory_Analysis.png
│   ├── 03_Procurement_Analysis.png
│   └── 04_Supplier_Analysis.png
│
├── sql/
│   ├── 01_database_exploration.sql
│   └── 02_business_analysis.sql
│
├── .gitignore
└── README.md
```

*The repository tree highlights the main project assets. Local environments, checkpoints, and other generated or temporary files may be excluded.*

## Reports and Documentation

Detailed analysis is available in the `reports/` directory:

- **[SQL Business Insights](reports/business_insights/01_SQL_Business_Insights.md)** — inventory, procurement, supplier, and picking analysis using SQL.
- **[PySpark Analysis](reports/business_insights/02_PySpark_Analysis.md)** — product and supplier risk, procurement concentration, replenishment, and transformations.
- **[Executive Business Insights](reports/business_insights/03_Executive_Business_Insights.md)** — consolidated findings, interpretations, limitations, and suggested actions.
- **[Dashboard Documentation](reports/dashboard_documentation.md)** — dashboard pages, metrics, and visual explanations.

## How to Explore the Project

1. Review the SQL scripts in `sql/` to understand the source-data exploration and business queries.
2. Open `notebooks/01_python_eda.ipynb` to review the exploratory analysis.
3. Review the PySpark notebook and Databricks assets to follow the transformation and Gold-table workflow.
4. Read the business insight reports in `reports/business_insights/`.
5. Open `powerbi/01_power_bi.pbix` in Power BI Desktop to explore the dashboard.
6. Use the screenshots folder for a quick preview of the four report pages.

### Power BI

To explore the dashboard:

1. Install or open Power BI Desktop.
2. Open `powerbi/01_power_bi.pbix`.
3. If Power BI prompts for a data source or credentials, configure the connection for your own environment. The original source database and local paths may not be available on another machine.
4. Refresh the model only after the required source data and connections have been configured.

The `.pbix` file is the report artifact; screenshots are provided as static previews.

## Analytical Methods

The project uses a combination of:

- SQL filtering, joins, aggregations, grouping, and business-focused queries.
- Python-based data inspection and exploratory analysis.
- PySpark DataFrame transformations and aggregations.
- Window functions to rank products and calculate cumulative procurement contribution within supplier portfolios.
- Rule-based product and supplier risk classifications.
- Replenishment calculations based on the gap between quantity on hand and target stock.
- Power BI data modeling, DAX measures, KPI cards, trend charts, and analytical tables.

### Product risk scoring

The exploratory product scoring logic assigns points as follows:

| Condition | Points |
|---|---:|
| Below reorder level | +3 |
| Below target stock level | +2 |
| Procurement value share of at least 5% | +2 |
| Planned supplier lead time of at least 14 days | +1 |

Risk bands:

- **High Risk:** 4 or more points
- **Medium Risk:** 2–3 points
- **Low Risk:** 0–1 point

This is a heuristic screening model, not a predictive model validated against observed stockouts.

## Limitations and Responsible Interpretation

The results should be interpreted within the scope of the available data:

1. **Fictional sample data:** WideWorldImporters is a Microsoft sample database, not a live company's operational dataset.
2. **Historical period:** The analysis covers January 2013 to May 2016 and should not be treated as a representation of current supply-chain conditions.
3. **Currency not specified:** Financial figures are reported in source-data units. No currency symbol is assigned.
4. **Inventory reconciliation:** Historical stock movements did not reconcile with the stock-on-hand snapshot. Historical receipts and issues should not be used to reconstruct current stock balances.
5. **Replenishment estimate:** The 89-unit requirement is the calculated gap to target for the identified products. It is not a demand forecast and does not account for safety stock, future consumption, or confirmed incoming supply.
6. **Estimated procurement values:** Purchase-order values are calculated from recorded purchase-order data. They are not verified payments or actual expenses.
7. **Heuristic risk classifications:** Product and supplier risk labels are screening indicators and have not been validated as predictive outcomes.
8. **Picking interpretation:** Picking completion is not the same as dispatch or successful customer delivery. The 2016 picking result covers only January–May.

## Future Improvements

Potential next iterations of the project could include:

- Incorporating demand forecasting and seasonality into replenishment planning.
- Calculating safety stock and reorder points using validated demand and lead-time variability.
- Integrating confirmed incoming purchase orders into replenishment recommendations.
- Improving supplier risk assessment with delivery reliability, lead-time variability, and alternative-supplier information.
- Reconciling inventory movement transactions to stock snapshots.
- Adding automated data-quality checks and scheduled pipeline refreshes.
- Validating risk rules against real operational outcomes before using them for prediction.

## Disclaimer

This project is intended for learning, portfolio demonstration, and analytical exploration. Findings and suggested actions are based on the included sample data and assumptions documented in the reports. They should not be used as operational recommendations for a real business without validation against current, authoritative data.

---

**Project:** Supply Chain & Inventory Optimization Analytics  
**Dataset:** Microsoft WideWorldImporters sample database  
**Primary output:** Four-page Power BI dashboard and supporting analytical reports

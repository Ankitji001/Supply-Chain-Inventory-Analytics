
# Supply Chain & Inventory Optimization Analytics

## Power BI Dashboard Documentation

### 1. Project Overview

This project analyzes supply chain operations, inventory health, procurement performance, and supplier risk using data engineering, analytics, and business intelligence techniques.

The Power BI dashboard provides an overview of operational performance and helps identify inventory shortages, procurement exposure, supplier concentration, and potential supply chain risks.

### 2. Dashboard Structure

The report contains four analytical pages.

#### Page 1 — Executive Overview

**Purpose:** Provide a high-level view of overall supply chain and inventory performance.

**Key Performance Indicators:**

- Total Inventory Value
- Total Inventory Quantity
- Total Products
- Products Below Reorder
- Total Procurement Value
- Procurement Fulfillment Rate
- Open Purchase Orders

**Visualizations:**

- Monthly Procurement Trend
- Product Inventory Risk Distribution
- Supplier Procurement Contribution

**Business questions answered:**

- What is the overall inventory position?
- How much procurement activity has been recorded?
- How is procurement distributed across suppliers?
- What proportion of products is at inventory risk?

#### Page 2 — Inventory Analysis

**Purpose:** Evaluate inventory availability, product risk, and replenishment requirements.

**Key Performance Indicators:**

- Total Inventory Value
- Total Inventory Quantity
- Products Below Reorder
- Products Below Target
- High-Risk Products
- Medium-Risk Products
- Low-Risk Products
- Total Replenishment Quantity
- Estimated Replenishment Cost
- Critical Replenishment Products

**Visualizations:**

- Inventory Value by Supplier
- Product Risk Distribution
- Replenishment Quantity by Product
- Monthly Inventory Receipts vs Issues
- Replenishment Action List

**Business questions answered:**

- Which products require replenishment?
- How is inventory value distributed across suppliers?
- Which products have been classified as high risk?
- What replenishment quantities and estimated costs have been identified?
- How have inventory receipts and issues changed over time?

#### Page 3 — Procurement Analysis

**Purpose:** Analyze purchase order activity, procurement fulfillment, and outstanding procurement.

**Key Performance Indicators:**

- Total Procurement Value
- Total Purchase Orders
- Finalized Purchase Orders
- Open Purchase Orders
- Procurement Fulfillment Rate
- Outstanding Procurement Percentage
- Total Outstanding Quantity
- Total Outstanding Procurement Value

**Visualizations:**

- Ordered vs Received Quantity by Supplier
- Outstanding Procurement by Supplier
- Purchase Order Details

**Business questions answered:**

- How much procurement value has been recorded?
- How much of the ordered quantity has been received?
- Which suppliers have outstanding procurement?
- How many purchase orders remain open?
- What is the outstanding procurement value?

#### Page 4 — Supplier Analysis

**Purpose:** Examine supplier dependency, procurement exposure, inventory exposure, and supplier risk.

**Key Performance Indicators:**

- Total Suppliers
- Top Supplier Procurement Share
- Top 2 Supplier Procurement Share
- Top Supplier Inventory Share
- Suppliers with Open Purchase Orders
- Suppliers with Products Below Target

**Visualizations:**

- Supplier Procurement vs Inventory Exposure
- Monthly Procurement Trend by Supplier
- Supplier Risk Classification
- Supplier Risk Assessment

**Business questions answered:**

- How concentrated is procurement among suppliers?
- Which suppliers account for the largest inventory exposure?
- How has procurement changed across suppliers over time?
- Which suppliers have been classified as high risk?
- Which suppliers have open purchase orders or products below target?

### 3. Important Project Metrics

| Metric                        |     Result |
| ----------------------------- | ---------: |
| Total Products                |        227 |
| Total Suppliers Analyzed      |          7 |
| Total Inventory Value         |    475.28M |
| Total Inventory Quantity      | 30,343,296 |
| Total Procurement Value       |    946.72M |
| Total Purchase Orders         |      2,074 |
| Finalized Purchase Orders     |      2,072 |
| Open Purchase Orders          |          2 |
| Procurement Fulfillment Rate  |     99.75% |
| Outstanding Procurement Value |      2.37M |
| Products Below Reorder        |          2 |
| Products Below Target         |          4 |
| High-Risk Products            |          4 |
| Medium-Risk Products          |          4 |
| Low-Risk Products             |        219 |

*Financial values are shown in the source dataset's units. A currency has not been assigned because it has not been independently verified.*

### 4. Technology Used

- Databricks — data engineering and transformation
- Python — data processing and analysis
- SQL — querying and analytical transformations
- PySpark — large-scale data processing
- Power BI — interactive dashboards and business intelligence
- Visual Studio Code — development environment

### 5. Project Directory

```text

Supply-Chain-Inventory-Analytics/
│
├── .venv/
│
├── data/
│   ├── raw/
│   └── processed/
│
├── databricks/
│   ├── documentations/
│   ├── exports/
│   │   └── gold_tables/
│   ├── notebook/
│   │   ├── Export_Gold_Tables.ipynb
│   │   ├── Supply_Chain_Analytics.ipynb
│   │   ├── works_while_working_on_powerbi.ipynb
│   │   └── README.md
│
├── notebooks/
│   ├── 01_python_eda.ipynb
│   └── 02_pyspark_supply_chain.ipynb
│
├── powerbi/
│   └── 01_power_bi.pbix
│
├── reports/
│   ├── business_insights/
│   ├── charts/
│   └── dashboard_documentation.md
│
├── screenshots/
│   ├── 01_Executive_Overview.png
│   ├── 02_Inventory_Analysis.png
│   ├── 03_Procurement_Analysis.png
│   └── 04_Supplier_Analysis.png
│
├── sql/
│   ├── 01_database_exploration.sql
│   └── 02_business_analysis.sql
│
├── note.txt
├── .gitignore
└── README.md
```

### 6. Analytical Limitations

- The project uses a sample WideWorldImporters dataset, not live company operational data.
- The source data covers January 2013 through May 2016.
- Supplier analysis includes seven suppliers with recorded procurement activity.
- Supplier and product risk classifications are heuristic scoring models, not predictive models.
- Inventory quantities are based on the supplied inventory snapshot and should not be reconstructed by simply summing historical receipts and issues.
- Procurement and inventory values have no independently verified currency designation.
- Findings should be interpreted as exploratory analysis of the supplied dataset, not as verified outcomes for a real company.

### 7. Conclusion

The dashboard combines inventory, procurement, and supplier analysis into a unified reporting solution.

It provides visibility into inventory health, replenishment requirements, procurement fulfillment, supplier concentration, and operational risk indicators. These insights can support further investigation and more informed supply chain planning.

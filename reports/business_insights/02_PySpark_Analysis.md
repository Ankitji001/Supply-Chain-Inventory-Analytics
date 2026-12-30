# PySpark Supply Chain & Inventory Analytics

## 1. Project Overview

This report documents the PySpark analysis performed on the Microsoft WideWorldImporters sample database as part of the Supply Chain & Inventory Optimization Analytics project.

The objective was to use Apache Spark and PySpark DataFrame operations to analyze inventory risk, supplier dependency, procurement concentration, and replenishment requirements.

### Technology Stack

- Python 3.14
- Apache Spark 4.3.0
- PySpark
- Pandas
- Jupyter Notebook
- SQL Server
- CSV datasets

### Analysis Environment

The analysis was performed using a local Spark session with:

- Execution mode: `local[*]`
- Input: Processed CSV datasets generated during SQL and Python analysis.
- Processing: PySpark DataFrame transformations, aggregations, joins, sorting, and window functions.
- Output: Dashboard-ready CSV datasets stored in `data/processed/`.

### Main Analysis Areas

1. Product-level inventory risk analysis
2. Supplier inventory health
3. Supplier procurement concentration
4. Supplier dependency analysis
5. Product procurement concentration
6. Replenishment quantity and cost analysis
7. Supplier-level replenishment analysis
8. Lead-time and urgency classification
9. Consolidated inventory action summary



## 2. Input Datasets and Processing

### Input Datasets

The PySpark analysis used the following processed datasets:

| Dataset                                    | Purpose                                                              |
| ------------------------------------------ | -------------------------------------------------------------------- |
| `consolidated_product_risk_analysis.csv` | Product-level inventory and procurement risk                         |
| `stock_holdings.csv`                     | Inventory quantities, reorder levels, target levels, and cost prices |
| `supplier_inventory_risk.csv`            | Supplier-level inventory risk                                        |
| `top_15_procurement_products.csv`        | Highest-value procurement products                                   |

### Data Loading

CSV files were loaded into PySpark DataFrames using Spark's CSV reader with headers and schema inference enabled.

```python
risk_df = spark.read.csv(
    "../data/processed/consolidated_product_risk_analysis.csv",
    header=True,
    inferSchema=True
)

holdings_df = spark.read.csv(
    "../data/processed/stock_holdings.csv",
    header=True,
    inferSchema=True
)
```

### PySpark Processing Techniques

The analysis used:

- **DataFrame filtering:** Identifying products below reorder and target stock levels.
- **Aggregations:** Calculating supplier-level quantities, costs, and product counts.
- **Joins:** Combining inventory, procurement, and replenishment information.
- **Window functions:** Ranking products within suppliers and calculating cumulative procurement contributions.
- **Conditional transformations:** Assigning inventory risk, replenishment priority, lead-time categories, and urgency levels.
- **Sorting:** Prioritizing high-risk products and suppliers.
- **CSV exports:** Saving processed results for reporting and dashboard development.

### Output Organization

All generated PySpark datasets were saved in:

`data/processed/`

The analysis produced 25 processed CSV files covering product risk, supplier concentration, procurement dependency, inventory health, and replenishment analysis.



## 3. Product-Level Inventory Risk Analysis

### Objective

Identify products requiring inventory attention by combining stock availability, reorder thresholds, procurement value contribution, and supplier lead times.

### Risk Classification Methodology

An exploratory risk score was developed using the following criteria:

| Risk factor                               | Score |
| ----------------------------------------- | ----: |
| Quantity on hand below reorder level      |    +3 |
| Quantity on hand below target stock level |    +2 |
| Procurement value share >= 5%             |    +2 |
| Planned supplier lead time >= 14 days     |    +1 |

Risk categories:

- High Risk: Score >= 4
- Medium Risk: Score 2–3
- Low Risk: Score 0–1

### Risk Distribution

| Risk Level      |      Products | Procurement Value Share |
| --------------- | ------------: | ----------------------: |
| High Risk       |             4 |                  53.13% |
| Medium Risk     |             4 |                  42.59% |
| Low Risk        |           219 |                   4.28% |
| **Total** | **227** |          **100%** |

### High-Risk Products

Four products were classified as high risk:

| Stock Item ID | Product                  | Supplier | Quantity on Hand | Reorder Level |
| ------------- | ------------------------ | -------- | ---------------: | ------------: |
| 204           | Tape dispenser (Red)     | Litware  |               24 |            20 |
| 86            | Gu red shirt (White) 5XL | Fabrikam |                3 |             5 |
| 78            | Gu red shirt (White) XS  | Fabrikam |               16 |             5 |
| 184           | Shipping carton (Brown)  | Litware  |               38 |            50 |

### Key Findings

- Four products were classified as high risk.
- Four additional products were classified as medium risk.
- High-risk products represent 53.13% of total procurement value.
- High-risk and medium-risk products together represent 95.72% of procurement value.
- The risk model highlights products that deserve closer inventory and procurement monitoring.

### Important Limitation

This is an exploratory screening model, not a validated stockout prediction model. Procurement value share is included in the risk score, so the concentration of procurement value in higher-risk categories is partly influenced by the model design.

The model does not incorporate demand forecasts, safety stock calculations, confirmed incoming purchase orders, or alternative supplier availability.



## 4. Supplier Inventory Health Analysis

### Objective

Evaluate inventory health across suppliers by examining how many supplied products are below reorder level, below target stock level, or within healthy stock levels.

### Supplier Inventory Health

| Supplier                | Total Products | Below Reorder | Below Target |       Healthy |
| ----------------------- | -------------: | ------------: | -----------: | ------------: |
| Fabrikam                |             74 |             1 |            1 |            72 |
| Litware                 |             67 |             1 |            1 |            65 |
| GDI                     |             42 |             0 |            0 |            42 |
| Northwind Electric Cars |             18 |             0 |            0 |            18 |
| Phone Company           |             15 |             0 |            0 |            15 |
| A Datum                 |              8 |             0 |            0 |             8 |
| Contoso                 |              3 |             0 |            0 |             3 |
| **Total**         |  **227** |   **2** |  **2** | **223** |

*Below Reorder and Below Target are separate categories. The four products in those categories are not included in Healthy.*

### Key Findings

- Fabrikam has 74 products, of which 72 are healthy (97.30%).
- Litware has 67 products, of which 65 are healthy (97.01%).
- The remaining five suppliers have all their products classified as healthy.
- Two products are below reorder level.
- Two additional products are below target stock level.

### Business Interpretation

The inventory health analysis identifies four products requiring replenishment attention across Fabrikam and Litware.

Supplier-level inventory health can help prioritize monitoring and replenishment discussions. However, it does not establish that a supplier caused an inventory shortage.



## 5. Supplier Procurement Concentration Analysis

### Objective

Analyze procurement value distribution across suppliers to identify supplier dependency and potential procurement concentration risks.

### Supplier Procurement Distribution

| Supplier                | Procurement Value Share |
| ----------------------- | ----------------------: |
| Fabrikam                |                  71.80% |
| Litware                 |                  28.19% |
| Northwind Electric Cars |                   0.01% |
| Phone Company           |                   0.01% |
| Other suppliers         |        Approximately 0% |

### Key Findings

- Fabrikam accounts for approximately 71.80% of total procurement value.
- Litware accounts for approximately 28.19%.
- Together, Fabrikam and Litware represent approximately 99.98% of procurement value.
- The remaining five suppliers contribute approximately 0.02%.

### Supplier Dependency Analysis

| Supplier Group      | Supplier Count | Procurement Value Share |
| ------------------- | -------------: | ----------------------: |
| Top two suppliers   |              2 |                  99.98% |
| Remaining suppliers |              5 |                   0.02% |

### Business Interpretation

The procurement data indicates substantial concentration around Fabrikam and Litware.

A disruption involving either supplier could represent a significant procurement exposure, particularly Fabrikam because of its larger share.

Potential actions include:

- Evaluate alternative suppliers for critical products.
- Review sourcing options for high-value procurement categories.
- Monitor supplier dependency regularly.
- Develop contingency plans for important procurement categories.

### Important Limitation

The concentration analysis identifies dependency exposure, not confirmed supply disruption. The dataset records one supplier for each product in the analyzed procurement history, but this does not prove that alternative suppliers are unavailable.



## 6. Product Procurement Concentration Analysis

### Objective

Identify products that contribute most significantly to procurement value within each supplier's product portfolio.

### Methodology

PySpark window functions were used to:

1. Rank products within each supplier by procurement value.
2. Calculate cumulative procurement value.
3. Calculate cumulative procurement contribution percentages.
4. Classify products into Core Products and Remaining Products.

A product was classified as a Core Product when its cumulative procurement contribution before including that product was below 80%. Therefore, the product that crosses the 80% threshold is also included.

### Overall Product Concentration

| Product Group      | Product Count |  Product Share | Procurement Value Share |
| ------------------ | ------------: | -------------: | ----------------------: |
| Core Products      |            62 |         27.31% |                  83.94% |
| Remaining Products |           165 |         72.69% |                  16.06% |
| **Total**    | **227** | **100%** |          **100%** |

### Key Findings

- 62 products represent 83.94% of procurement value.
- These core products account for only 27.31% of the product portfolio.
- The remaining 165 products contribute 16.06% of procurement value.
- Procurement value is concentrated in a relatively small portion of the product portfolio.

### Business Interpretation

Core products deserve closer procurement monitoring because they account for most of the recorded procurement value.

Potential actions include:

- Prioritize supplier coordination for core products.
- Monitor availability and replenishment requirements.
- Review procurement costs for high-value products.
- Include core products in regular procurement reviews.

### Important Limitation

The 80% classification is calculated separately within each supplier's portfolio. It is not a single global ranking of all 227 products. Procurement value concentration does not independently establish demand criticality or stockout risk.



## 7. Inventory Replenishment Analysis

### Objective

Identify products with insufficient stock relative to their target stock levels and calculate the quantity required to restore target inventory.

### Replenishment Methodology

The replenishment quantity was calculated as:

`Replenishment Quantity = Target Stock Level - Quantity On Hand`

Only products with quantity on hand below target stock level were included.

Priority classification:

- **Critical:** Quantity on hand is below reorder level.
- **Normal:** Quantity on hand is at or above reorder level but below target stock level.

### Replenishment Requirements

| Stock Item ID   | Supplier | Quantity on Hand | Target Stock | Replenishment Quantity | Priority |
| --------------- | -------- | ---------------: | -----------: | ---------------------: | -------- |
| 184             | Litware  |               38 |          100 |                     62 | Critical |
| 86              | Fabrikam |                3 |           20 |                     17 | Critical |
| 204             | Litware  |               24 |           30 |                      6 | Normal   |
| 78              | Fabrikam |               16 |           20 |                      4 | Normal   |
| **Total** |          |                  |              |           **89** |          |

### Replenishment Priority Summary

| Priority        |    Products | Units Required |
| --------------- | ----------: | -------------: |
| Critical        |           2 |             79 |
| Normal          |           2 |             10 |
| **Total** | **4** |   **89** |

### Key Findings

- Four products are below target stock levels.
- A total of 89 additional units are required to reach target stock levels.
- Two products are below reorder level and require critical attention.
- Critical products account for 79 of the 89 replenishment units.

### Business Interpretation

The analysis provides a practical replenishment shortlist. Inventory teams can use it to prioritize purchase planning and review stock availability against reorder and target levels.

### Important Limitation

These quantities represent the gap between recorded inventory and target stock levels. They do not account for confirmed incoming purchase orders, future demand, safety stock, or forecast consumption.



## 8. Replenishment Cost Analysis

### Objective

Estimate the inventory replenishment cost for the four products identified as below target stock levels.

### Methodology

The estimated replenishment cost was calculated using:

`Estimated Replenishment Cost = Replenishment Quantity × Last Cost Price`

The cost price was obtained from `Warehouse.StockItemHoldings.LastCostPrice`.

### Product-Level Cost Analysis

| Stock Item ID   | Supplier | Replenishment Quantity | Last Cost Price |   Estimated Cost |
| --------------- | -------- | ---------------------: | --------------: | ---------------: |
| 86              | Fabrikam |                     17 |            8.00 |           136.00 |
| 184             | Litware  |                     62 |            1.90 |           117.80 |
| 204             | Litware  |                      6 |           17.00 |           102.00 |
| 78              | Fabrikam |                      4 |            7.00 |            28.00 |
| **Total** |          |           **89** |                 | **383.80** |

### Supplier-Level Cost Summary

| Supplier        |    Products | Replenishment Units |   Estimated Cost |
| --------------- | ----------: | ------------------: | ---------------: |
| Litware         |           2 |                  68 |           219.80 |
| Fabrikam        |           2 |                  21 |           164.00 |
| **Total** | **4** |        **89** | **383.80** |

### Key Findings

- Total estimated replenishment cost is 383.80.
- Litware accounts for 219.80 of the estimated cost.
- Fabrikam accounts for 164.00.
- Product 86 has the highest estimated replenishment cost at 136.00.
- Product 184 requires the largest replenishment quantity at 62 units.

### Business Interpretation

This analysis provides a preliminary cost estimate for restoring the four products to their target stock levels. It can support initial purchasing discussions and supplier-level budget planning.

### Important Limitation

The dataset does not explicitly establish a currency, so the estimated cost is reported without a currency symbol. Last Cost Price is used as a cost proxy; actual supplier quotations, taxes, shipping, price changes, and purchase-order commitments are not included.



## 9. Lead-Time and Replenishment Urgency Analysis

### Objective

Combine inventory replenishment priority with supplier lead times to identify products that may require earlier purchasing attention.

### Lead-Time Classification

| Lead-Time Category | Condition         |
| ------------------ | ----------------- |
| Short Lead Time    | 7 days or fewer   |
| Medium Lead Time   | 8–14 days        |
| Long Lead Time     | More than 14 days |

### Urgency Classification

The following exploratory rules were applied:

- **High Urgency:** Critical priority and lead time of at least 14 days.
- **Medium Urgency:** Critical priority and lead time below 14 days.
- **Normal Urgency:** Normal replenishment priority.

### Product-Level Urgency Analysis

| Stock Item ID | Supplier | Replenishment Units | Lead Time | Priority | Urgency |
| ------------- | -------- | ------------------: | --------: | -------- | ------- |
| 184           | Litware  |                  62 |   14 days | Critical | High    |
| 86            | Fabrikam |                  17 |    7 days | Critical | Medium  |
| 78            | Fabrikam |                   4 |    7 days | Normal   | Normal  |
| 204           | Litware  |                   6 |   20 days | Normal   | Normal  |

### Urgency Summary

| Urgency         |    Products |        Units |   Estimated Cost | Average Lead Time |
| --------------- | ----------: | -----------: | ---------------: | ----------------: |
| High            |           1 |           62 |           117.80 |           14 days |
| Medium          |           1 |           17 |           136.00 |            7 days |
| Normal          |           2 |           10 |           130.00 |         13.5 days |
| **Total** | **4** | **89** | **383.80** |                   |

### Supplier-Level Urgency Summary

| Supplier | High Urgency | Medium Urgency | Normal Urgency |
| -------- | -----------: | -------------: | -------------: |
| Litware  |            1 |              0 |              1 |
| Fabrikam |            0 |              1 |              1 |

### Key Findings

- One product is classified as high urgency.
- One product is classified as medium urgency.
- Two products are classified as normal urgency.
- Product 184 requires 62 units and has a 14-day planned lead time.
- Product 204 has the longest planned lead time at 20 days, but its inventory remains above reorder level.

### Business Interpretation

Combining inventory priority and lead time provides a more useful purchasing shortlist than looking at stock quantity alone.

Product 184 deserves the earliest review because it is below reorder level and requires the largest replenishment quantity.

### Important Limitation

Urgency categories are exploratory business rules, not validated stockout predictions. Planned lead time is not a guarantee of actual delivery time. The analysis does not incorporate demand forecasts, safety stock, or confirmed incoming purchase orders.



## 10. Consolidated Inventory Action Summary

### Objective

Combine product-level inventory risk, replenishment quantities, estimated costs, and reorder status into a single action-oriented summary.

### Consolidated Results

| Risk Level      |    Products | Replenishment Units |   Estimated Cost | Below Reorder |
| --------------- | ----------: | ------------------: | ---------------: | ------------: |
| High Risk       |           4 |                  89 |           383.80 |             2 |
| **Total** | **4** |        **89** | **383.80** |   **2** |

### Key Findings

- All four products requiring replenishment are classified as High Risk.
- A total of 89 units are required to reach target stock levels.
- Estimated replenishment cost is 383.80.
- Two products are below their reorder levels.
- The four products require attention from the purchasing and inventory teams.

### Recommended Actions

1. Review replenishment requirements for products 184 and 86 first.
2. Coordinate with Litware and Fabrikam regarding the four products.
3. Review supplier lead times before finalizing purchase plans.
4. Validate current stock and incoming purchase orders before placing new orders.
5. Monitor high-value products and supplier dependency.

### Interpretation

The consolidated summary transforms the analysis into a practical inventory action list. It connects inventory status with purchasing quantity, cost, supplier, and urgency.

### Scope Limitation

This summary covers only the four products below target stock level. It does not mean that all 227 products are high risk or require replenishment.



## 11. Conclusion and Limitations

### Conclusion

The PySpark analysis demonstrated how Apache Spark can process structured supply chain data using DataFrames, aggregations, joins, conditional transformations, and window functions.

The analysis identified:

- Four products requiring replenishment, with 89 units needed to reach target stock.
- An estimated replenishment cost of 383.80, with no currency specified in the dataset.
- Two products below reorder level.
- Significant procurement dependency on Fabrikam and Litware, representing approximately 99.98% of procurement value.
- A concentrated procurement portfolio in which 62 core products account for 83.94% of procurement value.

The resulting datasets provide a foundation for inventory monitoring, supplier analysis, procurement planning, and dashboard development.

### Project Limitations

1. **Historical data:** The WideWorldImporters sample covers 2013 through May 2016 and does not represent current operational conditions.
2. **Synthetic sample:** The database is a fictional sample, not real company transaction data.
3. **Inventory reconciliation:** Recorded receipts, issues, and adjustments do not reconcile reliably to recorded quantities on hand. Transaction movements should not be used to reconstruct current inventory.
4. **Risk model:** The risk score is exploratory and has not been validated against actual stockouts.
5. **Demand forecasting:** Future demand and seasonality are not incorporated into replenishment calculations.
6. **Supplier dependency:** Procurement concentration indicates exposure, not proof of a supplier disruption.
7. **Replenishment costs:** Cost estimates use historical last cost prices and exclude additional purchasing expenses.
8. **Local execution:** PySpark ran in local mode using `local[*]`, not on a distributed Spark cluster.

### Future Improvements

- Add demand forecasting and safety stock calculations.
- Incorporate open purchase orders into replenishment recommendations.
- Develop supplier performance monitoring.
- Build a more comprehensive inventory optimization model.
- Migrate the processing workflow to Databricks.
- Develop interactive supply chain dashboards in Power BI.

### Final Outcome

The PySpark phase produced 25 processed CSV datasets and documented the major inventory, procurement, supplier, and replenishment analyses. These outputs will support the next stage of the project: Databricks-based data engineering and analytics.

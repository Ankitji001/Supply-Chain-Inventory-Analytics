# Supply Chain & Inventory Optimization Analytics

## SQL Business Insights Report

**Dataset:** Microsoft Wide World Importers
**Database:** WideWorldImporters
**Analysis tool:** Microsoft SQL Server
**Analysis period:** January 2013 – May 2016

---

## 1. Project Overview

This project analyzes inventory management, procurement operations, supplier concentration, stock availability, and order fulfillment using the Microsoft Wide World Importers sample database.

The objective is to identify operational patterns, inventory risks, procurement dependencies, and potential opportunities for supply chain optimization.

The analysis was performed using SQL queries covering database exploration, data validation, inventory analysis, procurement analysis, and order fulfillment.

## 2. Inventory Analysis

### Key findings

- 227 active stock items were identified.
- Total recorded quantity on hand: 30,343,296 units.
- Estimated inventory value: 475,279,296.35 (currency units unspecified).
- 4 products were below their target stock levels.
- 2 products were below their reorder levels.
- 89 additional units would be required to bring the four products to their target stock levels.

### Critical stock items

| Stock Item ID | Product                               | Quantity on Hand | Reorder Level | Target Level |
| ------------- | ------------------------------------- | ---------------: | ------------: | -----------: |
| 184           | Shipping carton (Brown) 305x305x305mm |               38 |            50 |          100 |
| 86            | Gu red shirt (White) 5XL              |                3 |             5 |           20 |
| 204           | Tape dispenser (Red)                  |               24 |            20 |           30 |
| 78            | Gu red shirt (White) XS               |               16 |             5 |           20 |

### Business interpretation

Two products were below their reorder levels, indicating potential replenishment priorities. Two additional products were below their target stock levels but remained above their reorder thresholds.

These items should be monitored to reduce potential stock availability risks.

**Important limitation:** Historical stock transactions did not reconcile with the recorded stock-on-hand snapshot. Therefore, historical receipts and issues should not be used to reconstruct current inventory balances.

Historical usage-based stock coverage also showed unusually high values for most products. These figures should not be interpreted as confirmed overstock.

## 3. Procurement and Supplier Analysis

### Procurement overview

| Metric                         |         Result |
| ------------------------------ | -------------: |
| Total purchase orders          |          2,074 |
| Finalized purchase orders      |          2,072 |
| Open purchase orders           |              2 |
| Purchase order lines           |          8,367 |
| Ordered quantity               |     10,310,535 |
| Received quantity              |     10,284,586 |
| Outstanding quantity           |         25,949 |
| Estimated purchase order value | 946,715,166.50 |
| Estimated received value       | 944,343,271.90 |
| Estimated outstanding value    |   2,371,894.60 |

### Supplier concentration

Procurement was highly concentrated among two suppliers:

| Supplier        |   Procurement Share |
| --------------- | ------------------: |
| Fabrikam, Inc.  |              71.80% |
| Litware, Inc.   |              28.19% |
| Other suppliers | Approximately 0.01% |

The two leading suppliers accounted for approximately 99.99% of procurement value.

### Supplier delivery performance

All 8,358 received purchase order lines were recorded as received on time.

Two purchase orders remained open at the dataset cutoff:

- Purchase Order 2073 — Fabrikam
- Purchase Order 2074 — Litware

Both were created on May 31, 2016, with an expected delivery date of June 20, 2016. They should not be classified as late based on the available dataset.

### Business interpretation

The concentration of procurement among two suppliers indicates potential supplier dependency.

Supplier diversification and contingency planning could reduce exposure to supplier-specific disruptions.

**Important limitation:** The estimated purchase order values are based on recorded price-per-outer calculations. They are not verified payments or actual procurement expenses. Currency units are unspecified.

## 4. Order Fulfillment and Picking Analysis

### Overall picking performance

| Metric                  |    Result |
| ----------------------- | --------: |
| Total orders            |    73,595 |
| Picking completed       |    70,510 |
| Picking incomplete      |     3,085 |
| Picking completion rate |    95.81% |
| Average picking time    | 4.77 days |

The picking completion rate declined across the observed years:

| Year | Completion Rate |
| ---- | --------------: |
| 2013 |          97.75% |
| 2014 |          96.29% |
| 2015 |          94.84% |
| 2016 |          93.17% |

2016 covers only January through May and should not be compared directly with full-year results.

### Business interpretation

The declining picking completion rate suggests a potential deterioration in recorded fulfillment efficiency.

Further analysis of monthly workload, staffing capacity, product availability, and warehouse operations would be required to identify the underlying causes.

Average picking time includes only orders with completed picking timestamps, which may introduce selection bias.

## 5. Backorder Relationship Investigation

A detailed investigation was performed on 7,538 linked order pairs using the `BackorderOrderID` relationship.

### Main findings

| Validation                 | Result |
| -------------------------- | -----: |
| Linked order pairs         |  7,538 |
| Same customer              |   100% |
| Same order date            |   100% |
| Product match              |     0% |
| Fully picked linked orders |  4,458 |
| Unpicked linked orders     |  3,080 |

### Picking and invoicing

| Linked order status | Orders | Invoice status |
| ------------------- | -----: | -------------- |
| Fully picked        |  4,458 | Invoice exists |
| Not picked          |  3,080 | No invoice     |

All 3,080 unpicked linked orders also had no picking completion timestamp.

Their corresponding original orders had completed picking timestamps.

### Date relationship

Among the 3,080 unpicked linked orders:

| Date gap      | Pairs | Percentage |
| ------------- | ----: | ---------: |
| Same day      | 2,921 |     94.84% |
| 1–7 days     |    84 |      2.73% |
| 8–30 days    |    16 |      0.52% |
| 31–90 days   |    17 |      0.55% |
| Above 90 days |    42 |      1.36% |

### Business interpretation

The linked orders consistently share the same customer and order date as their original orders, but none contain matching products.

Consequently, the `BackorderOrderID` relationship cannot be confidently interpreted as a conventional same-product backorder relationship.

The recorded picking and invoice patterns are internally consistent, but they do not establish the exact business meaning of these linked records.

Product-level backorder demand and fulfillment conclusions should therefore not be based on this relationship.

## 6. Key Business Insights

1. **Inventory monitoring:** Four stock items were below their target levels, including two below reorder thresholds.
2. **Supplier dependency:** Approximately 99.99% of procurement value was concentrated among two suppliers.
3. **Picking efficiency:** Recorded picking completion declined from 97.75% in 2013 to 94.84% in 2015.
4. **Inventory data quality:** Historical stock transactions did not reconcile with the recorded inventory snapshot.
5. **Backorder data quality:** All 7,538 linked order pairs lacked a matching product, limiting conventional backorder analysis.

## 7. Business Recommendations

- Prioritize replenishment reviews for products below their reorder levels.
- Monitor products approaching reorder thresholds.
- Evaluate supplier diversification and alternative sourcing options.
- Investigate the decline in order picking completion.
- Improve inventory transaction reconciliation and stocktake controls.
- Validate the business meaning of linked backorder records before using them for demand planning.
- Establish consistent data validation checks for inventory, procurement, and fulfillment reporting.

## 8. Data Limitations

The following limitations must be considered when interpreting the results:

- The dataset is a fictional Microsoft sample database, not a real company's operational records.
- The analysis period ends on May 31, 2016.
- Inventory transactions do not reconcile with the stock snapshot.
- Historical stock issues may not represent actual customer demand.
- Supplier receipt performance applies only to recorded received lines.
- Purchase order values are estimates, not verified financial expenses.
- Picking completion does not prove customer delivery.
- Linked backorder records do not exhibit conventional same-product matching.

## 9. Conclusion

The SQL analysis identified important patterns in inventory availability, supplier concentration, and order fulfillment.

The most significant findings include supplier procurement concentration, products below target stock levels, and a decline in recorded picking completion over the analysis period.

The investigation also identified important data-quality limitations, particularly around inventory reconciliation and linked backorder relationships.

These findings provide a foundation for the next stages of the project: Python-based exploratory data analysis, deeper analytical validation, and Power BI dashboard development.

## Python EDA — Procurement and Stock Movement Relationship

### Monthly Procurement vs Stock Issues

- Same-month procurement value vs stock issues: Pearson correlation = 0.641.
- Previous-month procurement value vs current-month stock issues: Pearson correlation = 0.592.
- Month-to-month procurement and stock issue changes: Pearson correlation = 0.432.

**Business Interpretation:**

The analysis indicates moderate positive associations between procurement value and stock issue quantities. However, the relationships do not establish causation or confirm a specific procurement-to-consumption delay.

These findings should be treated as exploratory because the dataset contains historical inventory movement inconsistencies and only 41 monthly observations.

**Supporting Chart:**

`reports/charts/monthly_procurement_vs_stock_issues.png`



## Python EDA — Consolidated Product Risk Analysis

### Objective

Combined inventory position, procurement value, supplier information, and planned lead time to create a product-level risk screening model covering 227 products.

### Risk Classification

The revised scoring model considers:

- Below reorder level: 3 points.
- Below target level: 2 points.
- Procurement value share of at least 5%: 2 points.
- Planned supplier lead time of at least 14 days: 1 point.

Risk categories:

- High Risk: 4 or more points.
- Medium Risk: 2–3 points.
- Low Risk: 0–1 points.

### Results

| Risk Level  | Products | Procurement Value Share |
| ----------- | -------: | ----------------------: |
| High Risk   |        4 |                  53.13% |
| Medium Risk |        4 |                  42.59% |
| Low Risk    |      219 |                   4.28% |

Only 8 products (3.52% of the product range) fall into the High or Medium Risk categories. Together, they represent 95.72% of recorded procurement value.

### Priority Products

- Tape dispenser (Red), ID 204: 21.63% procurement share; stock below target.
- Gu red shirt (White) 5XL, ID 86: stock below reorder level.
- Gu red shirt (White) XS, ID 78: stock below target.
- Shipping carton (Brown), ID 184: stock below reorder level.

### Business Interpretation

Procurement value is highly concentrated among a small number of products. Management should review stock levels and replenishment requirements for the four high-risk products, while monitoring the four medium-risk products because of their procurement exposure.

High procurement value alone does not establish stockout risk. The classification combines exposure and inventory thresholds to prioritize further review.

### Data Limitations

- The scoring model is exploratory and has not been validated against actual stockout events.
- Historical inventory coverage was excluded because recorded stock movements do not reconcile with the inventory snapshot.
- Demand forecasts, safety stock, open purchase order availability, and alternative supplier capacity are not incorporated.
- Procurement values are calculated from expected purchase prices; currency is unspecified.

### Supporting Outputs

**Processed datasets:**

- `data/processed/consolidated_product_risk_analysis.csv`
- `data/processed/top_15_procurement_products.csv`

**Charts:**

- `reports/charts/product_inventory_risk_distribution.png`
- `reports/charts/procurement_value_share_by_risk.png`

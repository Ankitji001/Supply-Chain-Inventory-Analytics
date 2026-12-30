# Supply Chain & Inventory Optimization Analytics
## Executive Business Insights Report

**Dataset:** Microsoft Wide World Importers sample database  
**Analysis period:** January 2013 – May 2016  
**Analytical tools:** SQL Server, Python, PySpark, Databricks, Power BI  
**Report purpose:** Consolidate the most decision-relevant findings from SQL analysis, Python EDA, PySpark transformations, and the Power BI dashboard.

---

## 1. Executive Summary

The analysis identifies three important areas for management attention:

- **Supplier dependency:** Procurement value is heavily concentrated in Fabrikam and Litware, which together account for approximately 99.98–99.99% of recorded procurement value.
- **Inventory replenishment:** Four products are below target stock levels. Two are below reorder levels. Restoring all four to target requires 89 units at an estimated cost of 383.80, with currency unspecified.
- **Procurement exposure at product level:** 62 core products represent 27.31% of the product range but account for 83.94% of procurement value.

The SQL analysis also found a decline in recorded picking completion from 97.75% in 2013 to 94.84% in 2015. This warrants further investigation, but the available analysis does not establish the causes.

These findings are exploratory. The source is a fictional sample database, historical inventory movements do not reconcile with the stock-on-hand snapshot, and the risk classifications are rule-based screening tools rather than validated predictions.

## 2. Business Performance Snapshot

| Metric | Result |
|---|---:|
| Products analyzed | 227 |
| Suppliers analyzed in procurement reporting | 7 |
| Recorded inventory quantity on hand | 30,343,296 |
| Estimated inventory value | 475,279,296.35 |
| Products below target stock | 4 |
| Products below reorder level | 2 |
| Replenishment quantity to target | 89 units |
| Estimated replenishment cost | 383.80 |
| Purchase orders | 2,074 |
| Finalized purchase orders | 2,072 |
| Open purchase orders | 2 |
| Ordered quantity | 10,310,535 |
| Received quantity | 10,284,586 |
| Outstanding quantity | 25,949 |
| Estimated purchase order value | 946,715,166.50 |
| Estimated outstanding value | 2,371,894.60 |
| Procurement fulfillment rate | 99.75% |

*Financial values are presented in source-data units. The dataset does not establish a currency. Procurement values are estimates derived from recorded purchase-order prices, not verified payments or actual expenses.*

## 3. Supplier Dependency and Procurement Exposure

### Finding

Procurement is highly concentrated among two suppliers:

| Supplier | Procurement value share |
|---|---:|
| Fabrikam, Inc. | 71.80% |
| Litware, Inc. | 28.19% |
| Other suppliers combined | Approximately 0.01–0.02% |

The two reports produce a small rounding difference in the combined share (approximately 99.98–99.99%). The exact combined percentage should be taken from the underlying source calculation if a single precise figure is required.

The Power BI supplier analysis also examines procurement share alongside inventory value share, monthly supplier procurement trends, open purchase orders, products below target, and a heuristic supplier risk classification.

### Business interpretation

The procurement profile indicates substantial dependency exposure, particularly to Fabrikam because it represents the largest share. This does not prove that a disruption has occurred or that alternative suppliers are unavailable.

### Recommended actions

1. Review sourcing options for products with high procurement value.
2. Identify critical products for which alternative suppliers could be qualified.
3. Develop contingency plans for supplier-specific disruption scenarios.
4. Monitor supplier procurement shares and inventory exposure over time.
5. Review open purchase orders with their expected delivery dates before treating them as overdue.

### Open purchase order context

Two purchase orders remained open at the dataset cutoff:

- Purchase Order 2073 — Fabrikam
- Purchase Order 2074 — Litware

Both were created on May 31, 2016, with an expected delivery date of June 20, 2016. They should not be classified as late using the available dataset because their expected delivery date falls after the analysis cutoff.

## 4. Inventory Health and Replenishment Priorities

### Finding

Four products were below their target stock levels. Two were below reorder levels and were classified as critical replenishment priorities.

| Stock Item ID | Product | Supplier | Quantity on hand | Reorder level | Target level | Replenishment quantity | Priority |
|---:|---|---|---:|---:|---:|---:|---|
| 184 | Shipping carton (Brown) 305x305x305mm | Litware | 38 | 50 | 100 | 62 | Critical |
| 86 | Gu red shirt (White) 5XL | Fabrikam | 3 | 5 | 20 | 17 | Critical |
| 204 | Tape dispenser (Red) | Litware | 24 | 20 | 30 | 6 | Normal |
| 78 | Gu red shirt (White) XS | Fabrikam | 16 | 5 | 20 | 4 | Normal |
| **Total** | | | | | | **89** | |

### Estimated replenishment cost

| Stock Item ID | Supplier | Replenishment quantity | Last cost price | Estimated cost |
|---:|---|---:|---:|---:|
| 86 | Fabrikam | 17 | 8.00 | 136.00 |
| 184 | Litware | 62 | 1.90 | 117.80 |
| 204 | Litware | 6 | 17.00 | 102.00 |
| 78 | Fabrikam | 4 | 7.00 | 28.00 |
| **Total** | | **89** | | **383.80** |

The estimated cost is calculated as replenishment quantity multiplied by the recorded last cost price. No currency is specified.

### Business interpretation

Product 184 has the largest replenishment requirement at 62 units and is below its reorder level. Product 86 is also below reorder level, with only 3 units on hand against a reorder level of 5. These two products should be reviewed first.

### Recommended actions

1. Validate current physical stock for products 184 and 86.
2. Check confirmed incoming purchase orders before creating additional orders.
3. Review supplier lead times and expected delivery dates.
4. Plan replenishment for all four products to restore target levels, subject to current demand and purchasing commitments.
5. Monitor products approaching reorder thresholds during routine inventory reviews.

The 89-unit requirement is a gap to target stock. It is not a demand forecast and does not include safety stock, future consumption, or confirmed incoming supply.

## 5. Product Procurement Concentration and Risk Screening

### Core product concentration

The PySpark analysis ranked products within each supplier portfolio by procurement value and calculated cumulative contribution. The 80% threshold was applied separately within each supplier's portfolio; the product crossing the threshold was included in the Core Products group.

| Product group | Product count | Share of products | Procurement value share |
|---|---:|---:|---:|
| Core Products | 62 | 27.31% | 83.94% |
| Remaining Products | 165 | 72.69% | 16.06% |
| **Total** | **227** | **100%** | **100%** |

### Product risk classification

The exploratory product scoring model uses stock thresholds, procurement value share, and planned supplier lead time:

- Below reorder level: +3 points
- Below target level: +2 points
- Procurement value share of at least 5%: +2 points
- Planned supplier lead time of at least 14 days: +1 point

Risk categories are High (4 or more), Medium (2–3), and Low (0–1).

| Risk level | Products | Procurement value share |
|---|---:|---:|
| High Risk | 4 | 53.13% |
| Medium Risk | 4 | 42.59% |
| Low Risk | 219 | 4.28% |

The eight High- and Medium-Risk products together represent 95.72% of recorded procurement value. This result is partly influenced by the scoring design because procurement share is itself one of the score inputs.

### Business interpretation

The concentration analysis suggests that a relatively small group of products accounts for most procurement value. These products merit closer purchasing and supplier coordination. The risk model is a screening mechanism for prioritizing review, not a validated stockout prediction model.

### Recommended actions

1. Include core products in regular procurement and supplier reviews.
2. Monitor stock thresholds for the eight High- and Medium-Risk products.
3. Validate whether high-value products are also operationally critical before prioritizing them solely by procurement value.
4. Improve the model over time by incorporating demand forecasts, safety stock, confirmed incoming orders, and alternative supplier capacity.

## 6. Picking and Order Fulfillment

### Finding

The SQL analysis reported the following picking results:

| Metric | Result |
|---|---:|
| Total orders | 73,595 |
| Picking completed | 70,510 |
| Picking incomplete | 3,085 |
| Picking completion rate | 95.81% |
| Average picking time | 4.77 days |

Picking completion declined across the observed years:

| Year | Picking completion rate |
|---|---:|
| 2013 | 97.75% |
| 2014 | 96.29% |
| 2015 | 94.84% |
| 2016 (January–May) | 93.17% |

The 2016 figure covers only January through May and should not be compared directly with full-year results.

### Business interpretation

The declining completion rate is a signal for further operational investigation. The analysis does not identify whether the change is related to workload, staffing, inventory availability, process changes, or other factors.

Average picking time includes only orders with completed picking timestamps, which may introduce selection bias. Picking completion also does not prove customer delivery.

### Recommended actions

1. Examine picking completion by month and workload.
2. Investigate incomplete picks by warehouse, product, and order characteristics where data supports it.
3. Review staffing and operational capacity as possible explanatory factors.
4. Track picking completion separately from dispatch and customer delivery.

## 7. Data Quality and Interpretation Risks

Several limitations materially affect how the findings should be used:

### Inventory reconciliation

Historical stock transactions did not reconcile with the recorded stock-on-hand snapshot. Historical receipts and issues should not be used to reconstruct current inventory balances. Historical usage-based stock coverage was unusually high for most products and should not be interpreted as confirmed overstock.

### Backorder relationship

The SQL investigation examined 7,538 linked order pairs. All shared the same customer and order date, but none contained matching products. The relationship therefore cannot confidently be treated as a conventional same-product backorder relationship. Product-level backorder demand conclusions should not be based on it.

### Supplier delivery performance

All 8,358 received purchase order lines were recorded as received on time. This describes only the received lines in the dataset; it does not establish future supplier reliability. The two open purchase orders were not yet due at the dataset cutoff.

### Risk models

Product and supplier risk classifications are heuristic scoring models. They have not been validated against actual stockout or supplier disruption events and should be used to prioritize investigation rather than predict outcomes.

### Dataset scope

The Wide World Importers database is a fictional Microsoft sample, not a real company's operational data. The analysis ends on May 31, 2016, and does not represent current supply chain conditions.

## 8. Consolidated Management Action Plan

| Priority | Area | Suggested action | Evidence to monitor |
|---|---|---|---|
| 1 | Critical inventory | Validate and review replenishment for products 184 and 86 | Physical stock, reorder level, incoming orders |
| 2 | Supplier dependency | Assess alternatives and contingency plans for high-dependency products | Supplier share, qualified alternatives, lead times |
| 3 | Remaining replenishment | Review target-stock gaps for products 204 and 78 | Stock on hand, target level, demand |
| 4 | Core products | Include the 62 core products in regular procurement reviews | Procurement contribution, availability, stock status |
| 5 | Picking operations | Investigate the decline in picking completion | Monthly completion, incomplete picks, workload |
| 6 | Data governance | Improve stock transaction reconciliation and validate backorder semantics | Reconciliation exceptions, relationship validation |

These are proposed review actions based on the available analysis. They are not claims that the suggested operational changes have already been implemented.

## 9. How the Power BI Dashboard Supports the Findings

The four-page Power BI report organizes the analysis into:

1. **Executive Overview** — overall inventory, procurement, product risk, and supplier contribution.
2. **Inventory Analysis** — stock health, product risk, replenishment quantities, and inventory movement.
3. **Procurement Analysis** — purchase order volume, fulfillment, outstanding procurement, and supplier-level quantities.
4. **Supplier Analysis** — supplier procurement and inventory exposure, monthly supplier procurement trends, supplier risk classification, and supplier risk assessment.

The dashboard is an interactive reporting layer over the project's prepared analytical datasets. It supports exploration of the reported measures; it does not remove the source-data limitations described in this report.

## 10. Conclusion

The analysis highlights concentrated procurement dependency, four products requiring replenishment review, a procurement portfolio concentrated in 62 core products, and a decline in recorded picking completion over the observed full years.

The most immediate analytical priorities are to validate the current status of the four below-target products, review supplier dependency for high-value procurement, and investigate the picking completion trend. Improving inventory reconciliation and clarifying the backorder relationship are important data-quality priorities.

All findings should be interpreted in the context of a fictional historical sample dataset and exploratory scoring methods. They provide a structured basis for further analysis and operational review, not verified predictions or current real-world performance claims.

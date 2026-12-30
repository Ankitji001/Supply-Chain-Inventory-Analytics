
# Gold Layer – Table Documentation

All tables belong to the Databricks catalog and schema:

`workspace.supply_chain_analytics`

|  # | Gold Table                        |    Rows | Purpose                                                                                       |
| -: | --------------------------------- | ------: | --------------------------------------------------------------------------------------------- |
|  1 | gold_inventory_overview           |     227 | Consolidated product inventory, stock levels, supplier details and inventory value.           |
|  2 | gold_procurement_overview         |   8,367 | Purchase order line analysis, ordered quantities, receipts and outstanding procurement value. |
|  3 | gold_supplier_performance         |       7 | Supplier-level procurement performance and procurement concentration.                         |
|  4 | gold_transaction_analysis         | 236,667 | Detailed stock transaction analysis by movement type.                                         |
|  5 | gold_product_procurement          |     227 | Product-level procurement quantities, values and supplier information.                        |
|  6 | gold_inventory_movement           |     227 | Aggregated inventory movement metrics for each product.                                       |
|  7 | gold_replenishment                |       4 | Products requiring replenishment, recommended quantities and estimated costs.                 |
|  8 | gold_supplier_inventory_risk      |       7 | Supplier-level inventory exposure and replenishment risk indicators.                          |
|  9 | gold_monthly_procurement          |      41 | Monthly procurement trends and outstanding purchase orders.                                   |
| 10 | gold_monthly_supplier_procurement |      87 | Monthly procurement analysis by supplier.                                                     |
| 11 | gold_product_inventory_risk       |     227 | Product-level inventory risk scoring and risk classification.                                 |
| 12 | gold_supplier_procurement_risk    |       7 | Supplier risk scoring using procurement concentration and inventory indicators.               |
| 13 | gold_monthly_inventory_movement   |      41 | Monthly stock issues, receipts and adjustments.                                               |
| 14 | gold_monthly_supplier_movement    |     251 | Monthly inventory movement grouped by product's default supplier.                             |

## Important Interpretation Notes

- Inventory value is estimated using quantity on hand multiplied by last cost price. Currency is unspecified.
- Replenishment quantities are snapshot-based calculations, not demand forecasts.
- Product and supplier risk scores are exploratory heuristics, not validated predictive models.
- Recorded stock movements do not reconcile to the inventory snapshot. Net movement must not be treated as current stock balance.
- The source is the fictional WideWorldImporters sample database, covering historical data from 2013 to May 2016.
- Procurement values are calculated from purchase order line prices; they are not verified payments or actual expenses.
- Supplier movement analysis uses the product's default supplier, which may differ from the supplier recorded on an individual transaction.

## Intended Use

These Gold tables provide business-ready analytical datasets for Power BI reporting and supply chain performance analysis.

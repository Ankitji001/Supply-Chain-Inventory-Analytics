
# Databricks Architecture

## 1. Architecture Overview

The project follows a Medallion Architecture using Databricks, Apache Spark, and Delta Lake.

```text
WideWorldImporters Source Database
              |
              v
       CSV Data Export
              |
              v
      Unity Catalog Volume
              |
              v
       BRONZE LAYER
       Raw Delta Tables
              |
              v
        SILVER LAYER
   Validated and Standardized Tables
              |
              v
         GOLD LAYER
    Business-Ready Analytical Tables
              |
              v
           Power BI
   Interactive Business Dashboards
```

## 2. Bronze Layer

Purpose:

- Store source data in Delta format.
- Preserve the imported source structure.
- Validate row counts, duplicate records, primary-key candidates and foreign-key relationships.

Six Bronze tables:

- suppliers
- purchase_orders
- purchase_order_lines
- stock_items
- stock_item_holdings
- stock_item_transactions

## 3. Silver Layer

Purpose:

- Create standardized analytical tables.
- Convert timestamp strings into proper timestamp data types.
- Preserve validated source records and relationships.

Six Silver tables:

- silver_suppliers
- silver_purchase_orders
- silver_purchase_order_lines
- silver_stock_items
- silver_stock_item_holdings
- silver_stock_item_transactions

## 4. Gold Layer

Purpose:

- Combine source data into business-focused analytical datasets.
- Calculate inventory, procurement, supplier, movement and replenishment metrics.
- Prepare datasets for Power BI reporting.

The project contains 14 Gold tables. See `gold_tables_documentation.md` for the complete inventory.

## 5. Technology Stack

- Databricks Free Edition
- Apache Spark / PySpark
- Spark SQL
- Delta Lake
- Unity Catalog
- Python

## 6. Important Data Limitations

- The source is a fictional historical sample database.
- Inventory transactions do not reconcile to the inventory snapshot.
- Risk scores are exploratory rules, not validated predictive models.
- Replenishment recommendations use a historical inventory snapshot, not a demand forecast.
- Currency is unspecified in the source data.

## 7. Local Project Backup

The exported Databricks notebook is stored at:

`notebooks/Supply_Chain_Analytics.ipynb`

The Gold table documentation and architecture notes are stored in:

`documentation/`

Gold table exports, if created, will be stored in:

`exports/gold_tables/`

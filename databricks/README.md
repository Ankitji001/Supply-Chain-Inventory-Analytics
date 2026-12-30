
# Databricks – Supply Chain & Inventory Analytics

## Project Overview

This directory contains the Databricks implementation of the Supply Chain & Inventory Optimization Analytics project.

The project uses Databricks with Apache Spark and Delta Lake to process supply chain, procurement, supplier, and inventory data.

## Notebook

- `notebooks/Supply_Chain_Analytics.ipynb` – Main Databricks notebook containing the Bronze, Silver, and Gold layer implementation.

## Data Architecture

| Layer  | Purpose                                        |
| ------ | ---------------------------------------------- |
| Bronze | Raw source data stored as Delta tables         |
| Silver | Validated data with standardized timestamps    |
| Gold   | Business-ready analytical tables for reporting |

## Databricks Environment

- Catalog: `workspace`
- Schema: `supply_chain_analytics`
- Storage: Unity Catalog Volume
- Raw data volume: `/Volumes/workspace/supply_chain_analytics/raw_data/`

## Gold Tables

The project contains 14 Gold tables covering:

- Inventory overview and movement
- Procurement analysis
- Supplier performance and risk
- Product procurement
- Replenishment planning
- Product inventory risk
- Monthly procurement and inventory movement
- Supplier movement analysis

## Notes

The Databricks workspace contains the actual Delta tables. This local directory stores the exported notebook, documentation, and local backups of analytical outputs.

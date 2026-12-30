-- Hello i am Ankit kumar and i am  writing here all my sql queries in a perfect manner with proper comments
-- so you can look into it and understand it easily . 
-- i use AI to write the comment top of it and for perfection .

/*
PROJECT: Supply Chain & Inventory Optimization Analytics
DATABASE: WideWorldImporters

FILE: 01_database_exploration.sql

PURPOSE:
Initial exploration of the database structure, purchasing,
warehouse, sales, stock movements, and inventory levels.
*/


-- ============================================================
-- 1. DATABASE TABLE EXPLORATION
-- Purpose: List all base tables and their schemas to understand
-- the overall database structure.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_SCHEMA, TABLE_NAME;


-- ============================================================
-- 2. ROW COUNT ANALYSIS
-- Purpose: Count records in Purchasing, Warehouse, and Sales
-- tables to understand the available data volume.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    s.name AS schema_name,
    t.name AS table_name,
    SUM(p.row_count) AS total_rows
FROM sys.tables t
JOIN sys.schemas s
    ON t.schema_id = s.schema_id
JOIN sys.dm_db_partition_stats p
    ON t.object_id = p.object_id
WHERE p.index_id IN (0, 1)
AND (
    s.name = 'Purchasing'
    OR s.name = 'Warehouse'
    OR s.name = 'Sales'
)
GROUP BY
    s.name,
    t.name
ORDER BY
    s.name,
    t.name;


-- ============================================================
-- 3. CORE TABLE COLUMN EXPLORATION
-- Purpose: Inspect column names, data types, and nullability
-- for the main purchasing, warehouse, and sales tables.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE
    (TABLE_SCHEMA = 'Purchasing'
     AND TABLE_NAME IN (
        'Suppliers',
        'PurchaseOrders',
        'PurchaseOrderLines',
        'SupplierTransactions'
     ))
    OR
    (TABLE_SCHEMA = 'Warehouse'
     AND TABLE_NAME IN (
        'StockItems',
        'StockItemHoldings',
        'StockItemTransactions'
     ))
    OR
    (TABLE_SCHEMA = 'Sales'
     AND TABLE_NAME IN (
        'Orders',
        'OrderLines',
        'Invoices'
     ))
ORDER BY
    TABLE_SCHEMA,
    TABLE_NAME,
    ORDINAL_POSITION;


-- ============================================================
-- 4. INVENTORY TRANSACTION TYPE EXPLORATION
-- Purpose: Identify transaction types and understand how
-- different stock and financial transactions are classified.
-- ============================================================

USE WideWorldImporters;
GO

SELECT *
FROM Application.TransactionTypes
ORDER BY TransactionTypeID;


-- ============================================================
-- 5. STOCK MOVEMENT ANALYSIS BY TRANSACTION TYPE
-- Purpose: Analyze stock receipts, stock issues, and
-- adjustments using transaction counts and quantity totals.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    tt.TransactionTypeID,
    tt.TransactionTypeName,
    COUNT(*) AS TotalTransactions,
    SUM(sit.Quantity) AS NetQuantity,
    SUM(CASE WHEN sit.Quantity > 0 THEN 1 ELSE 0 END) AS PositiveTransactions,
    SUM(CASE WHEN sit.Quantity < 0 THEN 1 ELSE 0 END) AS NegativeTransactions,
    MIN(sit.Quantity) AS MinimumQuantity,
    MAX(sit.Quantity) AS MaximumQuantity
FROM Warehouse.StockItemTransactions sit
JOIN Application.TransactionTypes tt
    ON sit.TransactionTypeID = tt.TransactionTypeID
GROUP BY
    tt.TransactionTypeID,
    tt.TransactionTypeName
ORDER BY
    tt.TransactionTypeID;


-- ============================================================
-- 6. CURRENT INVENTORY STATUS ANALYSIS
-- Purpose: Combine stock items, suppliers, and stock holdings
-- to classify products as below reorder level, above target
-- stock, or within the recommended stock range.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,
    si.LeadTimeDays,
    si.UnitPrice,
    h.LastCostPrice,
    h.QuantityOnHand,
    h.ReorderLevel,
    h.TargetStockLevel,
    CASE
        WHEN h.QuantityOnHand < h.ReorderLevel
            THEN 'Below Reorder Level'
        WHEN h.QuantityOnHand > h.TargetStockLevel
            THEN 'Above Target Stock'
        ELSE 'Within Stock Range'
    END AS InventoryStatus
FROM Warehouse.StockItems AS si
INNER JOIN Warehouse.StockItemHoldings AS h
    ON si.StockItemID = h.StockItemID
INNER JOIN Purchasing.Suppliers AS s
    ON si.SupplierID = s.SupplierID
ORDER BY h.QuantityOnHand ASC;


-- ============================================================
-- 7. OVERALL INVENTORY SUMMARY
-- Purpose: Calculate total products, total stock quantity,
-- average stock quantity, estimated inventory cost, and
-- counts of products below reorder or above target levels.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    COUNT(*) AS TotalProducts,
    SUM(QuantityOnHand) AS TotalQuantityOnHand,
    MIN(QuantityOnHand) AS MinimumQuantity,
    MAX(QuantityOnHand) AS MaximumQuantity,
    AVG(CAST(QuantityOnHand AS BIGINT)) AS AverageQuantity,
    SUM(LastCostPrice * QuantityOnHand) AS EstimatedInventoryCost,
    SUM(CASE WHEN QuantityOnHand < ReorderLevel
        THEN 1 ELSE 0 END) AS BelowReorderCount,
    SUM(CASE WHEN QuantityOnHand > TargetStockLevel
        THEN 1 ELSE 0 END) AS AboveTargetCount
FROM Warehouse.StockItemHoldings;


-- ============================================================
-- 8. TOP 15 PRODUCTS BY INVENTORY VALUE
-- Purpose: Identify products holding the highest estimated
-- inventory value to investigate capital concentration and
-- potential excess inventory.
-- ============================================================

USE WideWorldImporters;
GO

SELECT TOP 15
    si.StockItemID,
    si.StockItemName,
    h.QuantityOnHand,
    h.LastCostPrice,
    h.QuantityOnHand * h.LastCostPrice AS InventoryValue,
    h.ReorderLevel,
    h.TargetStockLevel,
    CASE
        WHEN h.QuantityOnHand < h.ReorderLevel
            THEN 'Below Reorder Level'
        WHEN h.QuantityOnHand > h.TargetStockLevel
            THEN 'Above Target Stock'
        ELSE 'Within Stock Range'
    END AS InventoryStatus
FROM Warehouse.StockItemHoldings AS h
INNER JOIN Warehouse.StockItems AS si
    ON h.StockItemID = si.StockItemID
ORDER BY InventoryValue DESC;


-- ============================================================
-- 9. HISTORICAL STOCK MOVEMENT ANALYSIS
-- Purpose: Compare historical stock receipts and issues with
-- current inventory levels for each product.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    si.StockItemID,
    si.StockItemName,

    COUNT(CASE
        WHEN st.TransactionTypeID = 11 THEN 1
    END) AS ReceiptTransactions,

    SUM(CASE
        WHEN st.TransactionTypeID = 11
        THEN st.Quantity ELSE 0
    END) AS TotalReceived,

    COUNT(CASE
        WHEN st.TransactionTypeID = 10 THEN 1
    END) AS IssueTransactions,

    SUM(CASE
        WHEN st.TransactionTypeID = 10
        THEN ABS(st.Quantity) ELSE 0
    END) AS TotalIssued,

    h.QuantityOnHand AS CurrentStock

FROM Warehouse.StockItems AS si

INNER JOIN Warehouse.StockItemHoldings AS h
    ON si.StockItemID = h.StockItemID

LEFT JOIN Warehouse.StockItemTransactions AS st
    ON si.StockItemID = st.StockItemID

GROUP BY
    si.StockItemID,
    si.StockItemName,
    h.QuantityOnHand

ORDER BY
    CurrentStock DESC;



-- ============================================================
-- 10. STOCK TRANSACTION DATE RANGE ANALYSIS
-- Purpose: Identify the historical date coverage and
-- transaction volume for each stock transaction type.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    tt.TransactionTypeName,
    COUNT(*) AS TotalTransactions,
    MIN(st.TransactionOccurredWhen) AS FirstTransactionDate,
    MAX(st.TransactionOccurredWhen) AS LastTransactionDate,
    SUM(st.Quantity) AS TotalQuantity
FROM Warehouse.StockItemTransactions AS st
INNER JOIN Application.TransactionTypes AS tt
    ON st.TransactionTypeID = tt.TransactionTypeID
GROUP BY
    tt.TransactionTypeName
ORDER BY
    tt.TransactionTypeName;


-- ============================================================
-- 11. INDIVIDUAL PRODUCT TRANSACTION HISTORY
-- Purpose: Inspect transaction records for selected products
-- with unusually high current stock or unusual transaction totals.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    st.StockItemID,
    si.StockItemName,
    tt.TransactionTypeName,
    st.TransactionOccurredWhen,
    st.Quantity,
    st.PurchaseOrderID,
    st.SupplierID,
    st.CustomerID,
    st.InvoiceID
FROM Warehouse.StockItemTransactions AS st
INNER JOIN Warehouse.StockItems AS si
    ON st.StockItemID = si.StockItemID
INNER JOIN Application.TransactionTypes AS tt
    ON st.TransactionTypeID = tt.TransactionTypeID
WHERE st.StockItemID IN (187, 8, 193, 95)
ORDER BY
    st.StockItemID,
    st.TransactionOccurredWhen;



-- ============================================================
-- 12. PURCHASE RECEIPT VALIDATION
-- Purpose: Compare stock receipt transactions with the
-- quantities recorded in purchase order lines.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    si.StockItemID,
    si.StockItemName,
    COUNT(st.StockItemTransactionID) AS ReceiptTransactions,
    COUNT(pol.PurchaseOrderLineID) AS MatchedPurchaseOrderLines,
    SUM(st.Quantity) AS TransactionReceiptQuantity,
    SUM(pol.ReceivedOuters) AS TotalReceivedOuters,
    SUM(
        CAST(pol.ReceivedOuters AS DECIMAL(18,2))
        * si.QuantityPerOuter
    ) AS ExpectedBaseUnitQuantity
FROM Warehouse.StockItemTransactions AS st
INNER JOIN Warehouse.StockItems AS si
    ON st.StockItemID = si.StockItemID
LEFT JOIN Purchasing.PurchaseOrderLines AS pol
    ON st.PurchaseOrderID = pol.PurchaseOrderID
    AND st.StockItemID = pol.StockItemID
WHERE st.TransactionTypeID = 11
    AND st.StockItemID IN (8, 95, 187, 193)
GROUP BY
    si.StockItemID,
    si.StockItemName
ORDER BY si.StockItemID;

-- ============================================================
-- 13. SUPPLIER DELIVERY PERFORMANCE
-- Purpose: Evaluate supplier delivery reliability.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(DISTINCT po.PurchaseOrderID) AS TotalPurchaseOrders,

    COUNT(pol.PurchaseOrderLineID) AS TotalPurchaseOrderLines,

    SUM(pol.ReceivedOuters) AS TotalReceivedOuters,

    AVG(
        CAST(
            DATEDIFF(
                DAY,
                po.ExpectedDeliveryDate,
                pol.LastReceiptDate
            ) AS DECIMAL(10,2)
        )
    ) AS AverageDeliveryVarianceDays,

    SUM(
        CASE
            WHEN pol.LastReceiptDate <= po.ExpectedDeliveryDate
                THEN 1
            ELSE 0
        END
    ) AS OnTimeLines,

    SUM(
        CASE
            WHEN pol.LastReceiptDate > po.ExpectedDeliveryDate
                THEN 1
            ELSE 0
        END
    ) AS LateLines

FROM Purchasing.PurchaseOrders AS po

INNER JOIN Purchasing.PurchaseOrderLines AS pol
    ON po.PurchaseOrderID = pol.PurchaseOrderID

INNER JOIN Purchasing.Suppliers AS s
    ON po.SupplierID = s.SupplierID

WHERE pol.LastReceiptDate IS NOT NULL
    AND po.ExpectedDeliveryDate IS NOT NULL

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY AverageDeliveryVarianceDays DESC;

-- ============================================================
-- 14. SUPPLIER PURCHASE ORDER RECEIPT COVERAGE
-- Purpose: Identify suppliers with incomplete receipts.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(DISTINCT po.PurchaseOrderID) AS TotalPurchaseOrders,

    COUNT(pol.PurchaseOrderLineID) AS TotalPurchaseOrderLines,

    COUNT(
        CASE
            WHEN pol.LastReceiptDate IS NOT NULL
            THEN pol.PurchaseOrderLineID
        END
    ) AS ReceivedLines,

    COUNT(
        CASE
            WHEN pol.LastReceiptDate IS NULL
            THEN pol.PurchaseOrderLineID
        END
    ) AS LinesWithoutReceiptDate,

    SUM(
        CASE
            WHEN pol.IsOrderLineFinalized = 1
            THEN 1
            ELSE 0
        END
    ) AS FinalizedLines,

    SUM(
        CASE
            WHEN pol.IsOrderLineFinalized = 0
            THEN 1
            ELSE 0
        END
    ) AS NonFinalizedLines

FROM Purchasing.Suppliers AS s

LEFT JOIN Purchasing.PurchaseOrders AS po
    ON s.SupplierID = po.SupplierID

LEFT JOIN Purchasing.PurchaseOrderLines AS pol
    ON po.PurchaseOrderID = pol.PurchaseOrderID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    LinesWithoutReceiptDate DESC,
    TotalPurchaseOrders DESC;


-- ============================================================
-- 15. INCOMPLETE PURCHASE ORDER LINES
-- Purpose: Investigate purchase lines without receipt dates.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    s.SupplierName,
    po.PurchaseOrderID,
    po.OrderDate,
    po.ExpectedDeliveryDate,
    po.IsOrderFinalized,

    pol.PurchaseOrderLineID,
    si.StockItemName,
    pol.OrderedOuters,
    pol.ReceivedOuters,
    pol.LastReceiptDate,
    pol.IsOrderLineFinalized,

    CASE
        WHEN pol.ReceivedOuters = 0
            THEN 'Not Received'
        WHEN pol.ReceivedOuters < pol.OrderedOuters
            THEN 'Partially Received'
        ELSE 'Receipt Quantity Complete'
    END AS ReceiptStatus

FROM Purchasing.PurchaseOrderLines AS pol

INNER JOIN Purchasing.PurchaseOrders AS po
    ON pol.PurchaseOrderID = po.PurchaseOrderID

INNER JOIN Purchasing.Suppliers AS s
    ON po.SupplierID = s.SupplierID

INNER JOIN Warehouse.StockItems AS si
    ON pol.StockItemID = si.StockItemID

WHERE pol.LastReceiptDate IS NULL

ORDER BY
    s.SupplierName,
    po.ExpectedDeliveryDate;

-- ============================================================
-- 17. PROCUREMENT VALUE BY SUPPLIER
-- Purpose: Analyze purchasing commitments by supplier.
-- ============================================================

USE WideWorldImporters;
GO

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(DISTINCT po.PurchaseOrderID) AS TotalPurchaseOrders,

    COUNT(pol.PurchaseOrderLineID) AS TotalPurchaseOrderLines,

    SUM(pol.OrderedOuters) AS TotalOrderedOuters,

    SUM(pol.ReceivedOuters) AS TotalReceivedOuters,

    SUM(
        CAST(pol.OrderedOuters AS DECIMAL(18,2))
        * pol.ExpectedUnitPricePerOuter
    ) AS ExpectedProcurementValue,

    SUM(
        CAST(pol.ReceivedOuters AS DECIMAL(18,2))
        * pol.ExpectedUnitPricePerOuter
    ) AS ReceivedProcurementValue,

    SUM(
        CAST(
            pol.OrderedOuters - pol.ReceivedOuters
            AS DECIMAL(18,2)
        )
        * pol.ExpectedUnitPricePerOuter
    ) AS OutstandingProcurementValue

FROM Purchasing.PurchaseOrders AS po

INNER JOIN Purchasing.PurchaseOrderLines AS pol
    ON po.PurchaseOrderID = pol.PurchaseOrderID

INNER JOIN Purchasing.Suppliers AS s
    ON po.SupplierID = s.SupplierID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY ExpectedProcurementValue DESC;


-- ============================================================
-- 18. SUPPLIER PROCUREMENT CONCENTRATION
-- Purpose: Calculate supplier share of total procurement value.
-- ============================================================

USE WideWorldImporters;
GO

WITH SupplierProcurement AS
(
    SELECT
        s.SupplierID,
        s.SupplierName,

        SUM(
            CAST(pol.OrderedOuters AS DECIMAL(18,2))
            * pol.ExpectedUnitPricePerOuter
        ) AS ExpectedProcurementValue

    FROM Purchasing.PurchaseOrders AS po

    INNER JOIN Purchasing.PurchaseOrderLines AS pol
        ON po.PurchaseOrderID = pol.PurchaseOrderID

    INNER JOIN Purchasing.Suppliers AS s
        ON po.SupplierID = s.SupplierID

    GROUP BY
        s.SupplierID,
        s.SupplierName
)

SELECT
    SupplierID,
    SupplierName,
    ExpectedProcurementValue,

    CAST(
        ExpectedProcurementValue * 100.0
        / SUM(ExpectedProcurementValue) OVER ()
        AS DECIMAL(10,2)
    ) AS ProcurementSharePercent,

    CAST(
        SUM(ExpectedProcurementValue) OVER (
            ORDER BY ExpectedProcurementValue DESC
            ROWS UNBOUNDED PRECEDING
        ) * 100.0
        / SUM(ExpectedProcurementValue) OVER ()
        AS DECIMAL(10,2)
    ) AS CumulativeSharePercent

FROM SupplierProcurement

ORDER BY ExpectedProcurementValue DESC;


-- ============================================================
-- 19. TOP PRODUCTS BY PROCUREMENT VALUE
-- Purpose: Identify products with the highest purchase value.
-- ============================================================

USE WideWorldImporters;
GO

SELECT TOP 20
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,

    COUNT(DISTINCT po.PurchaseOrderID) AS PurchaseOrders,

    SUM(pol.OrderedOuters) AS TotalOrderedOuters,

    SUM(pol.ReceivedOuters) AS TotalReceivedOuters,

    SUM(
        CAST(pol.OrderedOuters AS DECIMAL(18,2))
        * pol.ExpectedUnitPricePerOuter
    ) AS ExpectedProcurementValue,

    SUM(
        CAST(
            pol.OrderedOuters - pol.ReceivedOuters
            AS DECIMAL(18,2)
        )
        * pol.ExpectedUnitPricePerOuter
    ) AS OutstandingProcurementValue

FROM Purchasing.PurchaseOrderLines AS pol

INNER JOIN Purchasing.PurchaseOrders AS po
    ON pol.PurchaseOrderID = po.PurchaseOrderID

INNER JOIN Warehouse.StockItems AS si
    ON pol.StockItemID = si.StockItemID

INNER JOIN Purchasing.Suppliers AS s
    ON po.SupplierID = s.SupplierID

GROUP BY
    si.StockItemID,
    si.StockItemName,
    s.SupplierName

ORDER BY ExpectedProcurementValue DESC;

-- ============================================================
-- 21. INVENTORY COVERAGE DISTRIBUTION
-- Purpose: Summarize products by estimated stock coverage.
-- ============================================================

USE WideWorldImporters;
GO

WITH StockUsage AS
(
    SELECT
        StockItemID,
        SUM(ABS(Quantity)) AS TotalIssuedQuantity
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
    GROUP BY StockItemID
),
DateRange AS
(
    SELECT
        DATEDIFF(
            MONTH,
            MIN(TransactionOccurredWhen),
            MAX(TransactionOccurredWhen)
        ) + 1 AS AnalysisMonths
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
),
ProductCoverage AS
(
    SELECT
        si.StockItemID,
        si.StockItemName,
        h.QuantityOnHand,
        h.ReorderLevel,
        h.TargetStockLevel,

        CAST(
            h.QuantityOnHand * 1.0
            /
            NULLIF(
                su.TotalIssuedQuantity
                / NULLIF(dr.AnalysisMonths * 1.0, 0),
                0
            )
            AS DECIMAL(18,2)
        ) AS EstimatedMonthsOfStock

    FROM Warehouse.StockItems AS si

    INNER JOIN Warehouse.StockItemHoldings AS h
        ON si.StockItemID = h.StockItemID

    LEFT JOIN StockUsage AS su
        ON si.StockItemID = su.StockItemID

    CROSS JOIN DateRange AS dr
)

SELECT
    CASE
        WHEN EstimatedMonthsOfStock IS NULL
            THEN 'No Historical Usage'
        WHEN EstimatedMonthsOfStock <= 1
            THEN '0-1 Month'
        WHEN EstimatedMonthsOfStock <= 3
            THEN '1-3 Months'
        WHEN EstimatedMonthsOfStock <= 6
            THEN '3-6 Months'
        WHEN EstimatedMonthsOfStock <= 12
            THEN '6-12 Months'
        ELSE 'Above 12 Months'
    END AS CoverageCategory,

    COUNT(*) AS ProductCount

FROM ProductCoverage

GROUP BY
    CASE
        WHEN EstimatedMonthsOfStock IS NULL
            THEN 'No Historical Usage'
        WHEN EstimatedMonthsOfStock <= 1
            THEN '0-1 Month'
        WHEN EstimatedMonthsOfStock <= 3
            THEN '1-3 Months'
        WHEN EstimatedMonthsOfStock <= 6
            THEN '3-6 Months'
        WHEN EstimatedMonthsOfStock <= 12
            THEN '6-12 Months'
        ELSE 'Above 12 Months'
    END

ORDER BY
    CASE
        WHEN CASE
            WHEN EstimatedMonthsOfStock IS NULL THEN 0
            WHEN EstimatedMonthsOfStock <= 1 THEN 1
            WHEN EstimatedMonthsOfStock <= 3 THEN 2
            WHEN EstimatedMonthsOfStock <= 6 THEN 3
            WHEN EstimatedMonthsOfStock <= 12 THEN 4
            ELSE 5
        END = 0 THEN 0
        ELSE 1
    END,
    CoverageCategory;


-- ============================================================
-- 22. INVENTORY RISK IDENTIFICATION
-- ============================================================

WITH StockUsage AS
(
    SELECT
        StockItemID,
        SUM(ABS(Quantity)) AS TotalIssuedQuantity
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
    GROUP BY StockItemID
),
DateRange AS
(
    SELECT
        DATEDIFF(
            MONTH,
            MIN(TransactionOccurredWhen),
            MAX(TransactionOccurredWhen)
        ) + 1 AS AnalysisMonths
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
),
ProductRisk AS
(
    SELECT
        si.StockItemID,
        si.StockItemName,
        h.QuantityOnHand,
        h.ReorderLevel,
        h.TargetStockLevel,

        CAST(
            h.QuantityOnHand * 1.0 /
            NULLIF(
                su.TotalIssuedQuantity /
                NULLIF(dr.AnalysisMonths * 1.0, 0),
                0
            )
            AS DECIMAL(18,2)
        ) AS EstimatedMonthsOfStock

    FROM Warehouse.StockItems si

    INNER JOIN Warehouse.StockItemHoldings h
        ON si.StockItemID = h.StockItemID

    LEFT JOIN StockUsage su
        ON si.StockItemID = su.StockItemID

    CROSS JOIN DateRange dr
)

SELECT
    StockItemID,
    StockItemName,
    QuantityOnHand,
    ReorderLevel,
    TargetStockLevel,
    EstimatedMonthsOfStock,

    CASE
        WHEN QuantityOnHand < ReorderLevel
            THEN 'Critical - Below Reorder Level'
        WHEN EstimatedMonthsOfStock <= 1
            THEN 'High Risk - Low Stock Coverage'
        WHEN QuantityOnHand < TargetStockLevel
            THEN 'Replenishment Required'
        WHEN EstimatedMonthsOfStock > 12
            THEN 'Review - High Stock Coverage'
        ELSE 'Normal'
    END AS InventoryRisk

FROM ProductRisk

ORDER BY
    CASE
        WHEN QuantityOnHand < ReorderLevel THEN 1
        WHEN EstimatedMonthsOfStock <= 1 THEN 2
        WHEN QuantityOnHand < TargetStockLevel THEN 3
        WHEN EstimatedMonthsOfStock > 12 THEN 4
        ELSE 5
    END,
    EstimatedMonthsOfStock ASC;


-- ============================================================
-- 23. INVENTORY RISK SUMMARY
-- ============================================================

WITH StockUsage AS
(
    SELECT
        StockItemID,
        SUM(ABS(Quantity)) AS TotalIssuedQuantity
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
    GROUP BY StockItemID
),
DateRange AS
(
    SELECT
        DATEDIFF(
            MONTH,
            MIN(TransactionOccurredWhen),
            MAX(TransactionOccurredWhen)
        ) + 1 AS AnalysisMonths
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
),
ProductRisk AS
(
    SELECT
        si.StockItemID,
        h.QuantityOnHand,
        h.ReorderLevel,
        h.TargetStockLevel,

        CAST(
            h.QuantityOnHand * 1.0 /
            NULLIF(
                su.TotalIssuedQuantity /
                NULLIF(dr.AnalysisMonths * 1.0, 0),
                0
            )
            AS DECIMAL(18,2)
        ) AS EstimatedMonthsOfStock

    FROM Warehouse.StockItems si
    INNER JOIN Warehouse.StockItemHoldings h
        ON si.StockItemID = h.StockItemID
    LEFT JOIN StockUsage su
        ON si.StockItemID = su.StockItemID
    CROSS JOIN DateRange dr
),
ClassifiedRisk AS
(
    SELECT
        CASE
            WHEN QuantityOnHand < ReorderLevel
                THEN 'Critical - Below Reorder Level'
            WHEN EstimatedMonthsOfStock <= 1
                THEN 'High Risk - Low Stock Coverage'
            WHEN QuantityOnHand < TargetStockLevel
                THEN 'Replenishment Required'
            WHEN EstimatedMonthsOfStock > 12
                THEN 'Review - High Stock Coverage'
            ELSE 'Normal'
        END AS InventoryRisk
    FROM ProductRisk
)

SELECT
    InventoryRisk,
    COUNT(*) AS ProductCount,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        DECIMAL(5,2)
    ) AS PercentageOfProducts

FROM ClassifiedRisk
GROUP BY InventoryRisk
ORDER BY ProductCount DESC;


-- ============================================================
-- 24. SUPPLIER INVENTORY RISK ANALYSIS
-- ============================================================

WITH StockUsage AS
(
    SELECT
        StockItemID,
        SUM(ABS(Quantity)) AS TotalIssuedQuantity
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
    GROUP BY StockItemID
),
DateRange AS
(
    SELECT
        DATEDIFF(
            MONTH,
            MIN(TransactionOccurredWhen),
            MAX(TransactionOccurredWhen)
        ) + 1 AS AnalysisMonths
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
),
ProductRisk AS
(
    SELECT
        si.StockItemID,
        si.SupplierID,
        si.StockItemName,
        h.QuantityOnHand,
        h.ReorderLevel,
        h.TargetStockLevel,

        CAST(
            h.QuantityOnHand * 1.0 /
            NULLIF(
                su.TotalIssuedQuantity /
                NULLIF(dr.AnalysisMonths * 1.0, 0),
                0
            )
            AS DECIMAL(18,2)
        ) AS EstimatedMonthsOfStock

    FROM Warehouse.StockItems si
    INNER JOIN Warehouse.StockItemHoldings h
        ON si.StockItemID = h.StockItemID
    LEFT JOIN StockUsage su
        ON si.StockItemID = su.StockItemID
    CROSS JOIN DateRange dr
),
ClassifiedRisk AS
(
    SELECT
        *,
        CASE
            WHEN QuantityOnHand < ReorderLevel
                THEN 'Critical - Below Reorder Level'
            WHEN EstimatedMonthsOfStock <= 1
                THEN 'High Risk - Low Stock Coverage'
            WHEN QuantityOnHand < TargetStockLevel
                THEN 'Replenishment Required'
            WHEN EstimatedMonthsOfStock > 12
                THEN 'Review - High Stock Coverage'
            ELSE 'Normal'
        END AS InventoryRisk
    FROM ProductRisk
)

SELECT
    s.SupplierID,
    s.SupplierName,
    COUNT(*) AS TotalProducts,

    SUM(CASE
        WHEN cr.InventoryRisk = 'Critical - Below Reorder Level'
        THEN 1 ELSE 0
    END) AS CriticalProducts,

    SUM(CASE
        WHEN cr.InventoryRisk = 'High Risk - Low Stock Coverage'
        THEN 1 ELSE 0
    END) AS LowCoverageProducts,

    SUM(CASE
        WHEN cr.InventoryRisk = 'Review - High Stock Coverage'
        THEN 1 ELSE 0
    END) AS HighCoverageProducts,

    SUM(cr.QuantityOnHand) AS TotalQuantityOnHand

FROM ClassifiedRisk cr
INNER JOIN Purchasing.Suppliers s
    ON cr.SupplierID = s.SupplierID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    CriticalProducts DESC,
    LowCoverageProducts DESC,
    HighCoverageProducts DESC;


-- ============================================================
-- 25. SUPPLIER INVENTORY VALUE ANALYSIS
-- ============================================================

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(si.StockItemID) AS TotalProducts,

    SUM(h.QuantityOnHand) AS TotalQuantityOnHand,

    CAST(
        SUM(
            h.QuantityOnHand * sih.LastCostPrice
        ) AS DECIMAL(18,2)
    ) AS EstimatedInventoryCost,

    CAST(
        SUM(
            h.QuantityOnHand * sih.LastCostPrice
        ) * 100.0 /
        NULLIF(
            SUM(SUM(
                h.QuantityOnHand * sih.LastCostPrice
            )) OVER (),
            0
        )
        AS DECIMAL(5,2)
    ) AS InventoryValuePercentage

FROM Warehouse.StockItems si

INNER JOIN Warehouse.StockItemHoldings h
    ON si.StockItemID = h.StockItemID

INNER JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

-- LastCostPrice belongs to StockItemHoldings.
-- Use the holdings alias directly.

INNER JOIN Warehouse.StockItemHoldings sih
    ON si.StockItemID = sih.StockItemID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    EstimatedInventoryCost DESC;


-- ============================================================
-- 26. PROCUREMENT VALUE VS INVENTORY VALUE
-- ============================================================

WITH Procurement AS
(
    SELECT
        s.SupplierID,
        s.SupplierName,

        SUM(
            pol.OrderedOuters * pol.ExpectedUnitPricePerOuter
        ) AS ProcurementValue

    FROM Purchasing.PurchaseOrderLines pol

    INNER JOIN Purchasing.PurchaseOrders po
        ON pol.PurchaseOrderID = po.PurchaseOrderID

    INNER JOIN Purchasing.Suppliers s
        ON po.SupplierID = s.SupplierID

    GROUP BY
        s.SupplierID,
        s.SupplierName
),
Inventory AS
(
    SELECT
        si.SupplierID,

        SUM(
            h.QuantityOnHand * h.LastCostPrice
        ) AS InventoryValue

    FROM Warehouse.StockItems si

    INNER JOIN Warehouse.StockItemHoldings h
        ON si.StockItemID = h.StockItemID

    GROUP BY
        si.SupplierID
)

SELECT
    p.SupplierID,
    p.SupplierName,

    CAST(p.ProcurementValue AS DECIMAL(18,2))
        AS HistoricalProcurementValue,

    CAST(i.InventoryValue AS DECIMAL(18,2))
        AS EstimatedInventoryValue,

    CAST(
        i.InventoryValue * 100.0 /
        NULLIF(
            SUM(i.InventoryValue) OVER (),
            0
        )
        AS DECIMAL(5,2)
    ) AS InventoryValueShare,

    CAST(
        p.ProcurementValue * 100.0 /
        NULLIF(
            SUM(p.ProcurementValue) OVER (),
            0
        )
        AS DECIMAL(5,2)
    ) AS ProcurementValueShare

FROM Procurement p

INNER JOIN Inventory i
    ON p.SupplierID = i.SupplierID

ORDER BY
    HistoricalProcurementValue DESC;


-- ============================================================
-- 27. TOP PRODUCTS BY SUPPLIER INVENTORY VALUE
-- ============================================================

SELECT
    s.SupplierName,
    si.StockItemID,
    si.StockItemName,
    h.QuantityOnHand,
    h.LastCostPrice,

    CAST(
        h.QuantityOnHand * h.LastCostPrice
        AS DECIMAL(18,2)
    ) AS EstimatedInventoryValue,

    h.ReorderLevel,
    h.TargetStockLevel

FROM Warehouse.StockItems si

INNER JOIN Warehouse.StockItemHoldings h
    ON si.StockItemID = h.StockItemID

INNER JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

WHERE s.SupplierID IN (10, 12)

ORDER BY
    EstimatedInventoryValue DESC;


-- ============================================================
-- 28. HIGH-VALUE PRODUCT STOCK VALIDATION
-- ============================================================

SELECT
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,

    h.QuantityOnHand,
    h.ReorderLevel,
    h.TargetStockLevel,

    COUNT(sit.StockItemTransactionID) AS IssueTransactions,

    SUM(ABS(sit.Quantity)) AS TotalHistoricalIssued,

    CAST(
        AVG(ABS(sit.Quantity))
        AS DECIMAL(18,2)
    ) AS AverageIssueQuantity,

    CAST(
        h.QuantityOnHand * 100.0 /
        NULLIF(SUM(ABS(sit.Quantity)), 0)
        AS DECIMAL(10,2)
    ) AS StockAsPercentageOfHistoricalIssues

FROM Warehouse.StockItems si

INNER JOIN Warehouse.StockItemHoldings h
    ON si.StockItemID = h.StockItemID

INNER JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

LEFT JOIN Warehouse.StockItemTransactions sit
    ON si.StockItemID = sit.StockItemID
    AND sit.TransactionTypeID = 10

WHERE si.StockItemID IN
(
    8, 15, 72, 75, 73, 71, 69, 67, 68, 74, 70
)

GROUP BY
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,
    h.QuantityOnHand,
    h.ReorderLevel,
    h.TargetStockLevel

ORDER BY
    StockAsPercentageOfHistoricalIssues DESC;


-- ============================================================
-- 29. RECEIPTS VS ISSUES VS CURRENT INVENTORY
-- ============================================================

SELECT
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,

    h.QuantityOnHand,

    SUM(CASE
        WHEN sit.TransactionTypeID = 11
        THEN sit.Quantity ELSE 0
    END) AS TotalReceived,

    SUM(CASE
        WHEN sit.TransactionTypeID = 10
        THEN ABS(sit.Quantity) ELSE 0
    END) AS TotalIssued,

    COUNT(CASE
        WHEN sit.TransactionTypeID = 11
        THEN 1
    END) AS ReceiptTransactions,

    COUNT(CASE
        WHEN sit.TransactionTypeID = 10
        THEN 1
    END) AS IssueTransactions

FROM Warehouse.StockItems si

INNER JOIN Warehouse.StockItemHoldings h
    ON si.StockItemID = h.StockItemID

INNER JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

LEFT JOIN Warehouse.StockItemTransactions sit
    ON si.StockItemID = sit.StockItemID
    AND sit.TransactionTypeID IN (10, 11)

WHERE si.StockItemID IN
(
    8, 15, 72, 75, 73, 71, 69, 67, 68, 74, 70
)

GROUP BY
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,
    h.QuantityOnHand

ORDER BY
    TotalReceived DESC;

-- ============================================================
-- 30. DETAILED STOCK TRANSACTION HISTORY
-- ============================================================

SELECT
    sit.StockItemTransactionID,
    sit.StockItemID,
    si.StockItemName,

    tt.TransactionTypeName,

    sit.Quantity,
    sit.TransactionOccurredWhen,

    sit.PurchaseOrderID,
    sit.SupplierID,
    sit.InvoiceID

FROM Warehouse.StockItemTransactions sit

INNER JOIN Warehouse.StockItems si
    ON sit.StockItemID = si.StockItemID

INNER JOIN Application.TransactionTypes tt
    ON sit.TransactionTypeID = tt.TransactionTypeID

WHERE sit.StockItemID IN (8, 72)

ORDER BY
    sit.StockItemID,
    sit.TransactionOccurredWhen;

SELECT
    si.StockItemID,
    si.StockItemName,
    si.QuantityPerOuter,
    si.LeadTimeDays,
    sih.QuantityOnHand,
    sih.LastStocktakeQuantity,
    sih.LastCostPrice,
    sih.ReorderLevel,
    sih.TargetStockLevel
FROM Warehouse.StockItems si
INNER JOIN Warehouse.StockItemHoldings sih
    ON si.StockItemID = sih.StockItemID
WHERE si.StockItemID IN (8, 72)
ORDER BY si.StockItemID;



SELECT
    si.StockItemID,
    si.StockItemName,
    sih.LastStocktakeQuantity,
    sih.QuantityOnHand,
    sih.QuantityOnHand - sih.LastStocktakeQuantity
        AS DifferenceSinceStocktake,
    sih.LastCostPrice,
    CAST(
        (sih.QuantityOnHand - sih.LastStocktakeQuantity)
        * sih.LastCostPrice
        AS DECIMAL(18,2)
    ) AS DifferenceValue
FROM Warehouse.StockItems si
INNER JOIN Warehouse.StockItemHoldings sih
    ON si.StockItemID = sih.StockItemID
ORDER BY ABS(
    sih.QuantityOnHand - sih.LastStocktakeQuantity
) DESC;


SELECT
    tt.TransactionTypeID,
    tt.TransactionTypeName,
    COUNT(*) AS TransactionCount,
    SUM(sit.Quantity) AS TotalQuantity,
    MIN(sit.TransactionOccurredWhen) AS FirstTransaction,
    MAX(sit.TransactionOccurredWhen) AS LastTransaction
FROM Warehouse.StockItemTransactions sit
INNER JOIN Application.TransactionTypes tt
    ON sit.TransactionTypeID = tt.TransactionTypeID
WHERE tt.TransactionTypeID = 12
GROUP BY
    tt.TransactionTypeID,
    tt.TransactionTypeName;


SELECT
    sit.StockItemTransactionID,
    sit.StockItemID,
    si.StockItemName,
    sit.Quantity,
    sit.TransactionOccurredWhen
FROM Warehouse.StockItemTransactions sit
INNER JOIN Warehouse.StockItems si
    ON sit.StockItemID = si.StockItemID
WHERE sit.TransactionTypeID = 12
ORDER BY sit.TransactionOccurredWhen;


SELECT
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'Warehouse'
  AND TABLE_NAME = 'StockItemHoldings'
ORDER BY ORDINAL_POSITION;

SELECT
    COUNT(*) AS TotalProducts,
    MIN(LastEditedWhen) AS EarliestLastEdited,
    MAX(LastEditedWhen) AS LatestLastEdited,
    COUNT(DISTINCT LastEditedBy) AS DistinctEditors
FROM Warehouse.StockItemHoldings;


SELECT
    LastEditedWhen,
    COUNT(*) AS ProductsEdited
FROM Warehouse.StockItemHoldings
GROUP BY LastEditedWhen
ORDER BY LastEditedWhen DESC;

SELECT
    COUNT(*) AS TransactionsAfterSnapshot,
    MIN(TransactionOccurredWhen) AS FirstTransactionAfterSnapshot,
    MAX(TransactionOccurredWhen) AS LastTransactionAfterSnapshot
FROM Warehouse.StockItemTransactions
WHERE TransactionOccurredWhen > '2016-05-31 12:00:00';
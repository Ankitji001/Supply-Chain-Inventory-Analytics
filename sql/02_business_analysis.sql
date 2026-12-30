-- Hello i am Ankit and i am writing here all my sql queries in a perfect manner with proper comments
-- so you can look into it and understand it easily . 
-- i use AI to write the comment top of it and for perfection .

/*========================================================
  SUPPLY CHAIN & INVENTORY ANALYTICS
  Stage 2: SQL Business Analysis
  Section 35: Inventory Health KPI Baseline
========================================================*/

SELECT
    COUNT(*) AS TotalProducts,

    SUM(QuantityOnHand) AS TotalUnitsOnHand,

    SUM(
        CAST(QuantityOnHand AS DECIMAL(18,2))
        * LastCostPrice
    ) AS EstimatedInventoryValue,

    SUM(
        CASE
            WHEN QuantityOnHand < ReorderLevel THEN 1
            ELSE 0
        END
    ) AS ProductsBelowReorderLevel,

    SUM(
        CASE
            WHEN QuantityOnHand < TargetStockLevel THEN 1
            ELSE 0
        END
    ) AS ProductsBelowTargetStock,

    SUM(
        CASE
            WHEN QuantityOnHand > TargetStockLevel THEN 1
            ELSE 0
        END
    ) AS ProductsAboveTargetStock,

    CAST(
        AVG(CAST(QuantityOnHand AS DECIMAL(18,2)))
        AS DECIMAL(18,2)
    ) AS AverageUnitsPerProduct

FROM Warehouse.StockItemHoldings;


/*========================================================
  Section 36: Inventory Replenishment Priority
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,
    si.SupplierID,
    si.LeadTimeDays,
    si.UnitPrice,
    h.QuantityOnHand,
    h.ReorderLevel,
    h.TargetStockLevel,
    CASE
        WHEN h.QuantityOnHand < h.ReorderLevel
            THEN 'Critical - Below Reorder Level'
        WHEN h.QuantityOnHand < h.TargetStockLevel
            THEN 'Replenishment Required'
        ELSE 'Stock Above Reorder Threshold'
    END AS ReplenishmentStatus,
    h.TargetStockLevel - h.QuantityOnHand AS UnitsToTarget
FROM Warehouse.StockItemHoldings h
JOIN Warehouse.StockItems si
    ON h.StockItemID = si.StockItemID
WHERE h.QuantityOnHand < h.TargetStockLevel
ORDER BY
    CASE
        WHEN h.QuantityOnHand < h.ReorderLevel THEN 1
        ELSE 2
    END,
    UnitsToTarget DESC;


/*========================================================
  Section 38: Replenishment Quantity and Cost Estimate
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,

    h.QuantityOnHand,
    h.ReorderLevel,
    h.TargetStockLevel,

    h.TargetStockLevel - h.QuantityOnHand
        AS SuggestedReplenishmentUnits,

    si.UnitPrice,

    CAST(
        (h.TargetStockLevel - h.QuantityOnHand) * si.UnitPrice
        AS DECIMAL(18,2)
    ) AS EstimatedReplenishmentValue

FROM Warehouse.StockItemHoldings h

JOIN Warehouse.StockItems si
    ON h.StockItemID = si.StockItemID

JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

WHERE h.QuantityOnHand < h.TargetStockLevel

ORDER BY EstimatedReplenishmentValue DESC;


/*========================================================
  Section 39: Historical Demand for Replenishment Products
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,

    COUNT(sit.StockItemTransactionID)
        AS TotalIssueTransactions,

    ABS(SUM(sit.Quantity))
        AS TotalUnitsIssued,

    CAST(
        ABS(SUM(sit.Quantity)) / 41.0
        AS DECIMAL(18,2)
    ) AS AverageMonthlyUsage,

    h.QuantityOnHand,

    CAST(
        h.QuantityOnHand /
        NULLIF(ABS(SUM(sit.Quantity)) / 41.0, 0)
        AS DECIMAL(18,2)
    ) AS EstimatedMonthsOfStock

FROM Warehouse.StockItems si

JOIN Warehouse.StockItemHoldings h
    ON si.StockItemID = h.StockItemID

LEFT JOIN Warehouse.StockItemTransactions sit
    ON si.StockItemID = sit.StockItemID
    AND sit.TransactionTypeID = 10

WHERE si.StockItemID IN (86, 184, 204, 78)

GROUP BY
    si.StockItemID,
    si.StockItemName,
    h.QuantityOnHand

ORDER BY AverageMonthlyUsage DESC;


/*========================================================
  Section 40: Replenishment Priority Ranking
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,

    si.LeadTimeDays,

    h.QuantityOnHand,
    h.ReorderLevel,
    h.TargetStockLevel,

    CAST(
        ABS(SUM(sit.Quantity)) / 41.0
        AS DECIMAL(18,2)
    ) AS AverageMonthlyUsage,

    CAST(
        h.QuantityOnHand /
        NULLIF(ABS(SUM(sit.Quantity)) / 41.0, 0)
        AS DECIMAL(18,2)
    ) AS EstimatedMonthsOfStock,

    CASE
        WHEN h.QuantityOnHand < h.ReorderLevel
             AND h.QuantityOnHand /
                 NULLIF(ABS(SUM(sit.Quantity)) / 41.0, 0)
                 < si.LeadTimeDays / 30.0
            THEN 'Urgent - Below Reorder and Lead Time'

        WHEN h.QuantityOnHand < h.ReorderLevel
            THEN 'Critical - Below Reorder Level'

        WHEN h.QuantityOnHand < h.TargetStockLevel
            THEN 'Replenishment Required'

        ELSE 'Normal'
    END AS PriorityStatus

FROM Warehouse.StockItems si

JOIN Warehouse.StockItemHoldings h
    ON si.StockItemID = h.StockItemID

JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

JOIN Warehouse.StockItemTransactions sit
    ON si.StockItemID = sit.StockItemID
    AND sit.TransactionTypeID = 10

WHERE si.StockItemID IN (86, 184, 204, 78)

GROUP BY
    si.StockItemID,
    si.StockItemName,
    s.SupplierName,
    si.LeadTimeDays,
    h.QuantityOnHand,
    h.ReorderLevel,
    h.TargetStockLevel

ORDER BY
    EstimatedMonthsOfStock ASC;

/*========================================================
  Section 41: Supplier-Level Urgent Replenishment Summary
========================================================*/

WITH ProductUsage AS
(
    SELECT
        StockItemID,
        ABS(SUM(Quantity)) / 41.0 AS AverageMonthlyUsage
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
    GROUP BY StockItemID
),
ProductPriority AS
(
    SELECT
        si.SupplierID,
        si.StockItemID,
        si.StockItemName,
        si.LeadTimeDays,
        h.QuantityOnHand,
        h.ReorderLevel,
        h.TargetStockLevel,
        pu.AverageMonthlyUsage,

        h.QuantityOnHand /
            NULLIF(pu.AverageMonthlyUsage, 0)
            AS EstimatedMonthsOfStock

    FROM Warehouse.StockItems si

    JOIN Warehouse.StockItemHoldings h
        ON si.StockItemID = h.StockItemID

    JOIN ProductUsage pu
        ON si.StockItemID = pu.StockItemID
),
UrgentProducts AS
(
    SELECT *
    FROM ProductPriority
    WHERE QuantityOnHand < ReorderLevel
      AND EstimatedMonthsOfStock < LeadTimeDays / 30.0
)
SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(*) AS UrgentProductCount,

    SUM(TargetStockLevel - QuantityOnHand)
        AS TotalUnitsToTarget,

    SUM(
        CAST(TargetStockLevel - QuantityOnHand AS BIGINT)
    ) AS TotalReplenishmentUnits

FROM UrgentProducts up

JOIN Purchasing.Suppliers s
    ON up.SupplierID = s.SupplierID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    UrgentProductCount DESC,
    TotalUnitsToTarget DESC;

/*========================================================
  Section 42: Complete Supplier Replenishment Analysis
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(*) AS ProductsBelowTarget,

    SUM(
        CASE
            WHEN h.QuantityOnHand < h.ReorderLevel
            THEN 1 ELSE 0
        END
    ) AS ProductsBelowReorder,

    SUM(
        CASE
            WHEN h.QuantityOnHand >= h.ReorderLevel
            THEN 1 ELSE 0
        END
    ) AS ProductsAboveReorderButBelowTarget,

    SUM(
        h.TargetStockLevel - h.QuantityOnHand
    ) AS TotalUnitsToTarget,

    SUM(
        CASE
            WHEN h.QuantityOnHand < h.ReorderLevel
            THEN h.TargetStockLevel - h.QuantityOnHand
            ELSE 0
        END
    ) AS UrgentUnitsToTarget

FROM Warehouse.StockItemHoldings h

JOIN Warehouse.StockItems si
    ON h.StockItemID = si.StockItemID

JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

WHERE h.QuantityOnHand < h.TargetStockLevel

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    UrgentUnitsToTarget DESC,
    TotalUnitsToTarget DESC;


/*========================================================
  Section 43: Supplier Lead Time and Replenishment Risk
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(*) AS ProductsBelowTarget,

    AVG(CAST(si.LeadTimeDays AS DECIMAL(10,2)))
        AS AverageLeadTimeDays,

    MIN(si.LeadTimeDays) AS MinimumLeadTimeDays,

    MAX(si.LeadTimeDays) AS MaximumLeadTimeDays,

    SUM(
        CASE
            WHEN h.QuantityOnHand < h.ReorderLevel
            THEN 1 ELSE 0
        END
    ) AS ProductsBelowReorder,

    SUM(
        CASE
            WHEN h.QuantityOnHand < h.ReorderLevel
             AND h.QuantityOnHand /
                 NULLIF(
                     usage.AverageMonthlyUsage,
                     0
                 ) < si.LeadTimeDays / 30.0
            THEN 1 ELSE 0
        END
    ) AS UrgentProducts

FROM Warehouse.StockItemHoldings h

JOIN Warehouse.StockItems si
    ON h.StockItemID = si.StockItemID

JOIN Purchasing.Suppliers s
    ON si.SupplierID = s.SupplierID

JOIN
(
    SELECT
        StockItemID,
        ABS(SUM(Quantity)) / 41.0 AS AverageMonthlyUsage
    FROM Warehouse.StockItemTransactions
    WHERE TransactionTypeID = 10
    GROUP BY StockItemID
) usage
    ON si.StockItemID = usage.StockItemID

WHERE h.QuantityOnHand < h.TargetStockLevel

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    AverageLeadTimeDays DESC;


/*========================================================
  Section 44: Historical Supplier Delivery Performance
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(*) AS ReceivedPurchaseOrderLines,

    SUM(
        CASE
            WHEN pol.LastReceiptDate <= po.ExpectedDeliveryDate
            THEN 1 ELSE 0
        END
    ) AS OnTimeReceiptLines,

    SUM(
        CASE
            WHEN pol.LastReceiptDate > po.ExpectedDeliveryDate
            THEN 1 ELSE 0
        END
    ) AS LateReceiptLines,

    CAST(
        AVG(
            DATEDIFF(
                DAY,
                po.ExpectedDeliveryDate,
                pol.LastReceiptDate
            ) * 1.0
        )
        AS DECIMAL(10,2)
    ) AS AverageDaysFromExpectedDate

FROM Purchasing.PurchaseOrderLines pol

JOIN Purchasing.PurchaseOrders po
    ON pol.PurchaseOrderID = po.PurchaseOrderID

JOIN Purchasing.Suppliers s
    ON po.SupplierID = s.SupplierID

WHERE pol.LastReceiptDate IS NOT NULL

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    AverageDaysFromExpectedDate DESC;


/*========================================================
  Section 45: Supplier Delivery Performance Summary
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(*) AS ReceivedLines,

    SUM(
        CASE
            WHEN pol.LastReceiptDate <= po.ExpectedDeliveryDate
            THEN 1 ELSE 0
        END
    ) AS OnTimeLines,

    SUM(
        CASE
            WHEN pol.LastReceiptDate > po.ExpectedDeliveryDate
            THEN 1 ELSE 0
        END
    ) AS LateLines,

    CAST(
        100.0 *
        SUM(
            CASE
                WHEN pol.LastReceiptDate <= po.ExpectedDeliveryDate
                THEN 1 ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(5,2)
    ) AS OnTimeReceiptPercentage,

    CAST(
        AVG(
            DATEDIFF(
                DAY,
                po.ExpectedDeliveryDate,
                pol.LastReceiptDate
            ) * 1.0
        )
        AS DECIMAL(10,2)
    ) AS AverageDaysEarlyOrLate

FROM Purchasing.PurchaseOrderLines pol

JOIN Purchasing.PurchaseOrders po
    ON pol.PurchaseOrderID = po.PurchaseOrderID

JOIN Purchasing.Suppliers s
    ON po.SupplierID = s.SupplierID

WHERE pol.LastReceiptDate IS NOT NULL

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    ReceivedLines DESC;

/*========================================================
  Section 46: Supplier Purchase Order Completion Rate
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(*) AS TotalPurchaseOrderLines,

    SUM(
        CASE
            WHEN pol.LastReceiptDate IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS LinesWithReceipt,

    SUM(
        CASE
            WHEN pol.LastReceiptDate IS NULL
            THEN 1 ELSE 0
        END
    ) AS LinesWithoutReceipt,

    CAST(
        100.0 *
        SUM(
            CASE
                WHEN pol.LastReceiptDate IS NOT NULL
                THEN 1 ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(5,2)
    ) AS ReceiptCompletionPercentage

FROM Purchasing.PurchaseOrderLines pol

JOIN Purchasing.PurchaseOrders po
    ON pol.PurchaseOrderID = po.PurchaseOrderID

JOIN Purchasing.Suppliers s
    ON po.SupplierID = s.SupplierID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    ReceiptCompletionPercentage ASC,
    TotalPurchaseOrderLines DESC;

/*========================================================
  Section 47: Outstanding Purchase Order Value by Supplier
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(*) AS OutstandingLines,

    SUM(pol.OrderedOuters - pol.ReceivedOuters)
        AS OutstandingOuterQuantity,

    CAST(
        SUM(
            (pol.OrderedOuters - pol.ReceivedOuters)
            * pol.ExpectedUnitPricePerOuter
        )
        AS DECIMAL(18,2)
    ) AS OutstandingPurchaseOrderValue

FROM Purchasing.PurchaseOrderLines pol

JOIN Purchasing.PurchaseOrders po
    ON pol.PurchaseOrderID = po.PurchaseOrderID

JOIN Purchasing.Suppliers s
    ON po.SupplierID = s.SupplierID

WHERE pol.LastReceiptDate IS NULL
  AND pol.IsOrderLineFinalized = 0

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY OutstandingPurchaseOrderValue DESC;

/*========================================================
  Section 48: Outstanding Purchase Order Status
========================================================*/

SELECT
    po.PurchaseOrderID,
    s.SupplierName,

    po.OrderDate,
    po.ExpectedDeliveryDate,

    COUNT(pol.PurchaseOrderLineID)
        AS OutstandingLines,

    SUM(pol.OrderedOuters - pol.ReceivedOuters)
        AS OutstandingOuterQuantity,

    CAST(
        SUM(
            (pol.OrderedOuters - pol.ReceivedOuters)
            * pol.ExpectedUnitPricePerOuter
        )
        AS DECIMAL(18,2)
    ) AS OutstandingPOValue,

    po.IsOrderFinalized,

    CASE
        WHEN po.ExpectedDeliveryDate > '2016-05-31'
            THEN 'Expected After Dataset Cutoff'
        WHEN po.ExpectedDeliveryDate < '2016-05-31'
            THEN 'Expected Before Dataset Cutoff'
        ELSE 'Expected On Dataset Cutoff'
    END AS DeliveryTimelineStatus

FROM Purchasing.PurchaseOrders po

JOIN Purchasing.Suppliers s
    ON po.SupplierID = s.SupplierID

JOIN Purchasing.PurchaseOrderLines pol
    ON po.PurchaseOrderID = pol.PurchaseOrderID

WHERE pol.LastReceiptDate IS NULL
  AND pol.IsOrderLineFinalized = 0

GROUP BY
    po.PurchaseOrderID,
    s.SupplierName,
    po.OrderDate,
    po.ExpectedDeliveryDate,
    po.IsOrderFinalized

ORDER BY po.PurchaseOrderID;

/*========================================================
  Section 49: Purchase Order Completion by Supplier
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(DISTINCT po.PurchaseOrderID)
        AS TotalPurchaseOrders,

    COUNT(DISTINCT
        CASE
            WHEN po.IsOrderFinalized = 1
            THEN po.PurchaseOrderID
        END
    ) AS FinalizedPurchaseOrders,

    COUNT(DISTINCT
        CASE
            WHEN po.IsOrderFinalized = 0
            THEN po.PurchaseOrderID
        END
    ) AS OpenPurchaseOrders,

    CAST(
        100.0 *
        COUNT(DISTINCT
            CASE
                WHEN po.IsOrderFinalized = 1
                THEN po.PurchaseOrderID
            END
        ) / NULLIF(COUNT(DISTINCT po.PurchaseOrderID), 0)
        AS DECIMAL(5,2)
    ) AS POFinalizationPercentage

FROM Purchasing.PurchaseOrders po

JOIN Purchasing.Suppliers s
    ON po.SupplierID = s.SupplierID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    OpenPurchaseOrders DESC,
    TotalPurchaseOrders DESC;

/*========================================================
  Section 50: Procurement Performance KPI Baseline
========================================================*/

SELECT

    COUNT(DISTINCT po.PurchaseOrderID)
        AS TotalPurchaseOrders,

    COUNT(DISTINCT
        CASE WHEN po.IsOrderFinalized = 1
        THEN po.PurchaseOrderID END
    ) AS FinalizedPurchaseOrders,

    COUNT(DISTINCT
        CASE WHEN po.IsOrderFinalized = 0
        THEN po.PurchaseOrderID END
    ) AS OpenPurchaseOrders,

    COUNT(pol.PurchaseOrderLineID)
        AS TotalPurchaseOrderLines,

    SUM(pol.OrderedOuters)
        AS TotalOrderedOuters,

    SUM(pol.ReceivedOuters)
        AS TotalReceivedOuters,

    SUM(pol.OrderedOuters - pol.ReceivedOuters)
        AS OutstandingOuters,

    CAST(
        SUM(
            pol.OrderedOuters *
            pol.ExpectedUnitPricePerOuter
        )
        AS DECIMAL(18,2)
    ) AS TotalExpectedProcurementValue,

    CAST(
        SUM(
            pol.ReceivedOuters *
            pol.ExpectedUnitPricePerOuter
        )
        AS DECIMAL(18,2)
    ) AS ReceivedProcurementValue,

    CAST(
        SUM(
            (pol.OrderedOuters - pol.ReceivedOuters) *
            pol.ExpectedUnitPricePerOuter
        )
        AS DECIMAL(18,2)
    ) AS OutstandingProcurementValue

FROM Purchasing.PurchaseOrders po

JOIN Purchasing.PurchaseOrderLines pol
    ON po.PurchaseOrderID = pol.PurchaseOrderID;

/*========================================================
  Section 51: Procurement Reconciliation by Supplier
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(DISTINCT po.PurchaseOrderID)
        AS TotalPurchaseOrders,

    SUM(pol.OrderedOuters)
        AS OrderedOuters,

    SUM(pol.ReceivedOuters)
        AS ReceivedOuters,

    SUM(pol.OrderedOuters - pol.ReceivedOuters)
        AS OutstandingOuters,

    CAST(
        SUM(pol.OrderedOuters * pol.ExpectedUnitPricePerOuter)
        AS DECIMAL(18,2)
    ) AS ExpectedProcurementValue,

    CAST(
        SUM(pol.ReceivedOuters * pol.ExpectedUnitPricePerOuter)
        AS DECIMAL(18,2)
    ) AS ReceivedProcurementValue,

    CAST(
        SUM(
            (pol.OrderedOuters - pol.ReceivedOuters)
            * pol.ExpectedUnitPricePerOuter
        )
        AS DECIMAL(18,2)
    ) AS OutstandingProcurementValue

FROM Purchasing.PurchaseOrders po

JOIN Purchasing.PurchaseOrderLines pol
    ON po.PurchaseOrderID = pol.PurchaseOrderID

JOIN Purchasing.Suppliers s
    ON po.SupplierID = s.SupplierID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY ExpectedProcurementValue DESC;

/*========================================================
  Section 52: Supplier Procurement Concentration
========================================================*/

WITH SupplierProcurement AS
(
    SELECT
        s.SupplierID,
        s.SupplierName,

        SUM(
            pol.OrderedOuters *
            pol.ExpectedUnitPricePerOuter
        ) AS ProcurementValue

    FROM Purchasing.PurchaseOrders po

    JOIN Purchasing.PurchaseOrderLines pol
        ON po.PurchaseOrderID = pol.PurchaseOrderID

    JOIN Purchasing.Suppliers s
        ON po.SupplierID = s.SupplierID

    GROUP BY
        s.SupplierID,
        s.SupplierName
)
SELECT
    SupplierID,
    SupplierName,

    CAST(
        ProcurementValue
        AS DECIMAL(18,2)
    ) AS ProcurementValue,

    CAST(
        100.0 * ProcurementValue /
        SUM(ProcurementValue) OVER()
        AS DECIMAL(6,2)
    ) AS ProcurementSharePercentage,

    CAST(
        SUM(ProcurementValue) OVER(
            ORDER BY ProcurementValue DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) * 100.0 /
        SUM(ProcurementValue) OVER()
        AS DECIMAL(6,2)
    ) AS CumulativeProcurementShare

FROM SupplierProcurement

ORDER BY ProcurementValue DESC;


/*========================================================
  Section 53: Supplier Concentration Risk Classification
========================================================*/

WITH SupplierProcurement AS
(
    SELECT
        s.SupplierID,
        s.SupplierName,

        SUM(
            pol.OrderedOuters *
            pol.ExpectedUnitPricePerOuter
        ) AS ProcurementValue

    FROM Purchasing.PurchaseOrders po

    JOIN Purchasing.PurchaseOrderLines pol
        ON po.PurchaseOrderID = pol.PurchaseOrderID

    JOIN Purchasing.Suppliers s
        ON po.SupplierID = s.SupplierID

    GROUP BY
        s.SupplierID,
        s.SupplierName
),
SupplierShare AS
(
    SELECT
        SupplierID,
        SupplierName,
        ProcurementValue,

        100.0 * ProcurementValue /
        SUM(ProcurementValue) OVER()
            AS ProcurementSharePercentage

    FROM SupplierProcurement
)
SELECT
    SupplierID,
    SupplierName,

    CAST(
        ProcurementSharePercentage
        AS DECIMAL(6,2)
    ) AS ProcurementSharePercentage,

    CASE
        WHEN ProcurementSharePercentage >= 50
            THEN 'High Concentration'
        WHEN ProcurementSharePercentage >= 20
            THEN 'Moderate Concentration'
        WHEN ProcurementSharePercentage >= 5
            THEN 'Low Concentration'
        ELSE 'Very Low Concentration'
    END AS SupplierConcentrationCategory

FROM SupplierShare

ORDER BY ProcurementSharePercentage DESC;


/*========================================================
  Section 54: Supplier Concentration Risk KPI
========================================================*/

WITH SupplierProcurement AS
(
    SELECT
        s.SupplierID,
        s.SupplierName,

        SUM(
            pol.OrderedOuters *
            pol.ExpectedUnitPricePerOuter
        ) AS ProcurementValue

    FROM Purchasing.PurchaseOrders po

    JOIN Purchasing.PurchaseOrderLines pol
        ON po.PurchaseOrderID = pol.PurchaseOrderID

    JOIN Purchasing.Suppliers s
        ON po.SupplierID = s.SupplierID

    GROUP BY
        s.SupplierID,
        s.SupplierName
),
RankedSuppliers AS
(
    SELECT
        SupplierID,
        SupplierName,
        ProcurementValue,

        ROW_NUMBER() OVER(
            ORDER BY ProcurementValue DESC
        ) AS SupplierRank

    FROM SupplierProcurement
)
SELECT
    CAST(
        100.0 *
        SUM(CASE WHEN SupplierRank = 1
            THEN ProcurementValue ELSE 0 END) /
        SUM(ProcurementValue)
        AS DECIMAL(6,2)
    ) AS Top1SupplierShare,

    CAST(
        100.0 *
        SUM(CASE WHEN SupplierRank <= 2
            THEN ProcurementValue ELSE 0 END) /
        SUM(ProcurementValue)
        AS DECIMAL(6,2)
    ) AS Top2SupplierShare,

    CAST(
        100.0 *
        SUM(CASE WHEN SupplierRank <= 3
            THEN ProcurementValue ELSE 0 END) /
        SUM(ProcurementValue)
        AS DECIMAL(6,2)
    ) AS Top3SupplierShare

FROM RankedSuppliers;


/*========================================================
  Section 55: Supplier Open Purchase Order Exposure
========================================================*/

SELECT
    s.SupplierID,
    s.SupplierName,

    COUNT(DISTINCT po.PurchaseOrderID)
        AS TotalPurchaseOrders,

    COUNT(DISTINCT CASE
        WHEN po.IsOrderFinalized = 0
        THEN po.PurchaseOrderID
    END) AS OpenPurchaseOrders,

    COUNT(pol.PurchaseOrderLineID)
        AS TotalPurchaseOrderLines,

    SUM(
        CASE
            WHEN pol.IsOrderLineFinalized = 0
            THEN 1 ELSE 0
        END
    ) AS OpenPurchaseOrderLines,

    SUM(
        CASE
            WHEN pol.IsOrderLineFinalized = 0
            THEN
                (pol.OrderedOuters - pol.ReceivedOuters)
                * pol.ExpectedUnitPricePerOuter
            ELSE 0
        END
    ) AS OutstandingPurchaseOrderValue

FROM Purchasing.Suppliers s

JOIN Purchasing.PurchaseOrders po
    ON s.SupplierID = po.SupplierID

JOIN Purchasing.PurchaseOrderLines pol
    ON po.PurchaseOrderID = pol.PurchaseOrderID

GROUP BY
    s.SupplierID,
    s.SupplierName

ORDER BY
    OutstandingPurchaseOrderValue DESC;


/*========================================================
  Section 56: Supplier Outstanding Exposure Percentage
========================================================*/

WITH SupplierOutstanding AS
(
    SELECT
        s.SupplierID,
        s.SupplierName,

        SUM(
            CASE
                WHEN pol.IsOrderLineFinalized = 0
                THEN
                    (pol.OrderedOuters - pol.ReceivedOuters)
                    * pol.ExpectedUnitPricePerOuter
                ELSE 0
            END
        ) AS OutstandingValue

    FROM Purchasing.Suppliers s

    JOIN Purchasing.PurchaseOrders po
        ON s.SupplierID = po.SupplierID

    JOIN Purchasing.PurchaseOrderLines pol
        ON po.PurchaseOrderID = pol.PurchaseOrderID

    GROUP BY
        s.SupplierID,
        s.SupplierName
)
SELECT
    SupplierID,
    SupplierName,
    OutstandingValue,

    CAST(
        100.0 * OutstandingValue /
        NULLIF(SUM(OutstandingValue) OVER(), 0)
        AS DECIMAL(6,2)
    ) AS OutstandingExposurePercentage

FROM SupplierOutstanding

ORDER BY
    OutstandingValue DESC;

/*========================================================
  Section 57: Order Fulfillment Performance
========================================================*/

SELECT
    COUNT(*) AS TotalOrders,

    SUM(
        CASE
            WHEN BackorderOrderID IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS BackorderOrders,

    SUM(
        CASE
            WHEN IsUndersupplyBackordered = 1
            THEN 1 ELSE 0
        END
    ) AS UndersupplyBackorderedOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS PickingCompletedOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NULL
            THEN 1 ELSE 0
        END
    ) AS PickingNotCompletedOrders,

    CAST(
        AVG(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL
                THEN CAST(
                    DATEDIFF(
                        MINUTE,
                        OrderDate,
                        PickingCompletedWhen
                    ) AS DECIMAL(18,2)
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AverageOrderToPickingDays

FROM Sales.Orders;


/*========================================================
  Section 58: Backorder Relationship Analysis
========================================================*/

SELECT
    COUNT(*) AS TotalOrders,

    COUNT(BackorderOrderID) AS OrdersLinkedToBackorder,

    COUNT(DISTINCT BackorderOrderID)
        AS DistinctBackorderOrderIDs,

    SUM(
        CASE
            WHEN BackorderOrderID = OrderID
            THEN 1 ELSE 0
        END
    ) AS SelfReferencingBackorders,

    SUM(
        CASE
            WHEN BackorderOrderID IS NOT NULL
                 AND BackorderOrderID <> OrderID
            THEN 1 ELSE 0
        END
    ) AS DifferentOrderBackorderLinks,

    SUM(
        CASE
            WHEN BackorderOrderID IS NULL
            THEN 1 ELSE 0
        END
    ) AS OrdersWithoutBackorderLink

FROM Sales.Orders;


/*========================================================
  Section 59: Backorder Order Details
========================================================*/

SELECT TOP 20
    Original.OrderID AS OriginalOrderID,
    Original.OrderDate AS OriginalOrderDate,
    Original.CustomerID,

    Original.BackorderOrderID,

    Backorder.OrderID AS LinkedBackorderOrderID,
    Backorder.OrderDate AS BackorderOrderDate,

    DATEDIFF(
        DAY,
        Original.OrderDate,
        Backorder.OrderDate
    ) AS DaysBetweenOrders,

    Original.PickingCompletedWhen
        AS OriginalPickingCompleted,

    Backorder.PickingCompletedWhen
        AS BackorderPickingCompleted

FROM Sales.Orders Original

LEFT JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Original.BackorderOrderID IS NOT NULL

ORDER BY Original.OrderDate;

/*========================================================
  Section 60: Backorder Customer Consistency
========================================================*/

SELECT
    COUNT(*) AS TotalBackorderLinks,

    SUM(
        CASE
            WHEN Original.CustomerID = Backorder.CustomerID
            THEN 1 ELSE 0
        END
    ) AS SameCustomerLinks,

    SUM(
        CASE
            WHEN Original.CustomerID <> Backorder.CustomerID
            THEN 1 ELSE 0
        END
    ) AS DifferentCustomerLinks,

    SUM(
        CASE
            WHEN Backorder.OrderID IS NULL
            THEN 1 ELSE 0
        END
    ) AS MissingLinkedOrders

FROM Sales.Orders Original

LEFT JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Original.BackorderOrderID IS NOT NULL;

/*========================================================
  Section 61: Backorder vs Non-Backorder Picking Time
========================================================*/

SELECT
    CASE
        WHEN BackorderOrderID IS NOT NULL
            THEN 'Backorder Linked'
        ELSE 'No Backorder Link'
    END AS BackorderStatus,

    COUNT(*) AS TotalOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS PickingCompletedOrders,

    CAST(
        AVG(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    OrderDate,
                    PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AveragePickingDays,

    CAST(
        100.0 * SUM(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL
                THEN 1 ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(6,2)
    ) AS PickingCompletionPercentage

FROM Sales.Orders

GROUP BY
    CASE
        WHEN BackorderOrderID IS NOT NULL
            THEN 'Backorder Linked'
        ELSE 'No Backorder Link'
    END

ORDER BY
    BackorderStatus;

/*========================================================
  Section 62: Linked Backorder Picking Performance
========================================================*/

SELECT
    COUNT(*) AS LinkedBackorderOrders,

    SUM(
        CASE
            WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS PickingCompletedOrders,

    SUM(
        CASE
            WHEN Backorder.PickingCompletedWhen IS NULL
            THEN 1 ELSE 0
        END
    ) AS PickingNotCompletedOrders,

    CAST(
        AVG(
            CASE
                WHEN Backorder.PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    Backorder.OrderDate,
                    Backorder.PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AverageBackorderPickingDays,

    CAST(
        AVG(
            CASE
                WHEN Backorder.PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    Original.PickingCompletedWhen,
                    Backorder.PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AverageGapAfterOriginalPickingDays

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Original.BackorderOrderID IS NOT NULL;

/*========================================================
  Section 63: Backorder Picking Completion by Year
========================================================*/

SELECT
    YEAR(Original.OrderDate) AS OrderYear,

    COUNT(*) AS OriginalBackorderOrders,

    SUM(
        CASE
            WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS BackordersPicked,

    SUM(
        CASE
            WHEN Backorder.PickingCompletedWhen IS NULL
            THEN 1 ELSE 0
        END
    ) AS BackordersNotPicked,

    CAST(
        100.0 * SUM(
            CASE
                WHEN Backorder.PickingCompletedWhen IS NOT NULL
                THEN 1 ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(6,2)
    ) AS BackorderPickingCompletionPercentage,

    CAST(
        AVG(
            CASE
                WHEN Backorder.PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    Original.PickingCompletedWhen,
                    Backorder.PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AveragePickingGapDays

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Original.BackorderOrderID IS NOT NULL

GROUP BY
    YEAR(Original.OrderDate)

ORDER BY
    OrderYear;


/*========================================================
  Section 64: Monthly Backorder Picking Performance
========================================================*/

SELECT
    YEAR(Original.OrderDate) AS OrderYear,
    MONTH(Original.OrderDate) AS OrderMonth,

    COUNT(*) AS BackorderOrders,

    SUM(
        CASE
            WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS PickedBackorders,

    SUM(
        CASE
            WHEN Backorder.PickingCompletedWhen IS NULL
            THEN 1 ELSE 0
        END
    ) AS UnpickedBackorders,

    CAST(
        100.0 * SUM(
            CASE
                WHEN Backorder.PickingCompletedWhen IS NOT NULL
                THEN 1 ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(6,2)
    ) AS PickingCompletionPercentage

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Original.BackorderOrderID IS NOT NULL

GROUP BY
    YEAR(Original.OrderDate),
    MONTH(Original.OrderDate)

ORDER BY
    OrderYear,
    OrderMonth;

/*========================================================
  Section 65: Backorder Order Age Analysis
========================================================*/

SELECT
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Picking Completed'
        ELSE 'Picking Not Completed'
    END AS PickingStatus,

    COUNT(*) AS BackorderOrders,

    CAST(
        AVG(
            DATEDIFF(
                DAY,
                Backorder.OrderDate,
                CASE
                    WHEN Backorder.PickingCompletedWhen IS NOT NULL
                        THEN Backorder.PickingCompletedWhen
                    ELSE '2016-05-31'
                END
            )
        )
        AS DECIMAL(10,2)
    ) AS AverageDaysToPickingOrCutoff,

    MIN(Backorder.OrderDate) AS EarliestBackorderDate,

    MAX(Backorder.OrderDate) AS LatestBackorderDate

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Original.BackorderOrderID IS NOT NULL

GROUP BY
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Picking Completed'
        ELSE 'Picking Not Completed'
    END;

/*========================================================
  Section 66: Incomplete Backorder Aging Categories
========================================================*/

WITH IncompleteBackorders AS
(
    SELECT
        Backorder.OrderID,
        Backorder.OrderDate,

        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            CAST('2016-05-31' AS DATE)
        ) AS BackorderAgeDays

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL
)
SELECT
    CASE
        WHEN BackorderAgeDays <= 30
            THEN '0-30 Days'
        WHEN BackorderAgeDays <= 90
            THEN '31-90 Days'
        WHEN BackorderAgeDays <= 180
            THEN '91-180 Days'
        WHEN BackorderAgeDays <= 365
            THEN '181-365 Days'
        ELSE 'Above 365 Days'
    END AS AgingCategory,

    COUNT(*) AS BackorderCount,

    MIN(BackorderAgeDays) AS MinimumAgeDays,
    MAX(BackorderAgeDays) AS MaximumAgeDays

FROM IncompleteBackorders

GROUP BY
    CASE
        WHEN BackorderAgeDays <= 30
            THEN '0-30 Days'
        WHEN BackorderAgeDays <= 90
            THEN '31-90 Days'
        WHEN BackorderAgeDays <= 180
            THEN '91-180 Days'
        WHEN BackorderAgeDays <= 365
            THEN '181-365 Days'
        ELSE 'Above 365 Days'
    END

ORDER BY
    MIN(BackorderAgeDays);


/*========================================================
  Section 67: Backorder Invoice Validation
========================================================*/

SELECT
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Picking Completed'
        ELSE 'Picking Not Completed'
    END AS PickingStatus,

    COUNT(*) AS BackorderOrders,

    COUNT(DISTINCT i.OrderID) AS OrdersWithInvoices,

    COUNT(DISTINCT CASE
        WHEN i.OrderID IS NULL
        THEN Backorder.OrderID
    END) AS OrdersWithoutInvoices,

    CAST(
        100.0 * COUNT(DISTINCT i.OrderID) /
        COUNT(*)
        AS DECIMAL(6,2)
    ) AS InvoiceCoveragePercentage

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

LEFT JOIN Sales.Invoices i
    ON Backorder.OrderID = i.OrderID

WHERE Original.BackorderOrderID IS NOT NULL

GROUP BY
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Picking Completed'
        ELSE 'Picking Not Completed'
    END;

/*========================================================
  Section 68: Backorder Order-Line Validation
========================================================*/

SELECT
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Picking Completed'
        ELSE 'Picking Not Completed'
    END AS PickingStatus,

    COUNT(DISTINCT Backorder.OrderID)
        AS BackorderOrders,

    COUNT(ol.OrderLineID)
        AS TotalOrderLines,

    COUNT(DISTINCT ol.StockItemID)
        AS DistinctProducts,

    SUM(ol.Quantity)
        AS TotalOrderedQuantity,

    SUM(
        CASE
            WHEN ol.PickedQuantity > 0
            THEN ol.PickedQuantity
            ELSE 0
        END
    ) AS TotalPickedQuantity,

    SUM(
        CASE
            WHEN ol.PickedQuantity < ol.Quantity
            THEN 1 ELSE 0
        END
    ) AS LinesWithUnpickedQuantity

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

LEFT JOIN Sales.OrderLines ol
    ON Backorder.OrderID = ol.OrderID

WHERE Original.BackorderOrderID IS NOT NULL

GROUP BY
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Picking Completed'
        ELSE 'Picking Not Completed'
    END;


/*========================================================
  Section 69: Products in Incomplete Backorders
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,

    COUNT(DISTINCT Backorder.OrderID)
        AS BackorderOrders,

    COUNT(ol.OrderLineID)
        AS BackorderLines,

    SUM(ol.Quantity)
        AS TotalUnpickedQuantity,

    SUM(
        ol.Quantity * ol.UnitPrice
    ) AS EstimatedOrderLineValue,

    MAX(sh.QuantityOnHand)
        AS CurrentQuantityOnHand,

    MAX(sh.ReorderLevel)
        AS ReorderLevel,

    MAX(sh.TargetStockLevel)
        AS TargetStockLevel

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

JOIN Sales.OrderLines ol
    ON Backorder.OrderID = ol.OrderID

JOIN Warehouse.StockItems si
    ON ol.StockItemID = si.StockItemID

LEFT JOIN Warehouse.StockItemHoldings sh
    ON si.StockItemID = sh.StockItemID

WHERE Original.BackorderOrderID IS NOT NULL
  AND Backorder.PickingCompletedWhen IS NULL

GROUP BY
    si.StockItemID,
    si.StockItemName

ORDER BY
    TotalUnpickedQuantity DESC;


/*========================================================
  Section 70: Product-Level Backorder Trend by Year
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,

    YEAR(Backorder.OrderDate) AS OrderYear,

    COUNT(DISTINCT Backorder.OrderID)
        AS BackorderOrders,

    SUM(ol.Quantity)
        AS UnpickedQuantity,

    SUM(ol.Quantity * ol.UnitPrice)
        AS EstimatedOrderLineValue

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

JOIN Sales.OrderLines ol
    ON Backorder.OrderID = ol.OrderID

JOIN Warehouse.StockItems si
    ON ol.StockItemID = si.StockItemID

WHERE Original.BackorderOrderID IS NOT NULL
  AND Backorder.PickingCompletedWhen IS NULL

GROUP BY
    si.StockItemID,
    si.StockItemName,
    YEAR(Backorder.OrderDate)

ORDER BY
    si.StockItemID,
    OrderYear;

/*========================================================
  Section 71: Historical Stock Issues vs Backorders
========================================================*/

WITH BackorderProducts AS
(
    SELECT
        ol.StockItemID,
        SUM(ol.Quantity) AS UnpickedBackorderQuantity,
        COUNT(DISTINCT Backorder.OrderID) AS BackorderOrders

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL

    GROUP BY
        ol.StockItemID
),
StockIssues AS
(
    SELECT
        StockItemID,

        ABS(SUM(Quantity)) AS HistoricalIssuedQuantity,

        COUNT(*) AS StockIssueTransactions

    FROM Warehouse.StockItemTransactions

    WHERE TransactionTypeID = 10

    GROUP BY
        StockItemID
)
SELECT
    si.StockItemID,
    si.StockItemName,

    bp.BackorderOrders,
    bp.UnpickedBackorderQuantity,

    COALESCE(st.HistoricalIssuedQuantity, 0)
        AS HistoricalIssuedQuantity,

    COALESCE(st.StockIssueTransactions, 0)
        AS StockIssueTransactions,

    sh.QuantityOnHand AS CurrentQuantityOnHand,

    CAST(
        100.0 * bp.UnpickedBackorderQuantity /
        NULLIF(st.HistoricalIssuedQuantity, 0)
        AS DECIMAL(10,2)
    ) AS BackorderToHistoricalIssuesPercentage

FROM BackorderProducts bp

JOIN Warehouse.StockItems si
    ON bp.StockItemID = si.StockItemID

LEFT JOIN StockIssues st
    ON bp.StockItemID = st.StockItemID

LEFT JOIN Warehouse.StockItemHoldings sh
    ON bp.StockItemID = sh.StockItemID

ORDER BY
    bp.UnpickedBackorderQuantity DESC;


/*========================================================
  Section 72: Backorder Quantity vs Available Inventory
========================================================*/

WITH BackorderProducts AS
(
    SELECT
        ol.StockItemID,
        COUNT(DISTINCT Backorder.OrderID) AS BackorderOrders,
        SUM(ol.Quantity) AS UnpickedBackorderQuantity

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL

    GROUP BY ol.StockItemID
)
SELECT
    si.StockItemID,
    si.StockItemName,

    bp.BackorderOrders,
    bp.UnpickedBackorderQuantity,

    sh.QuantityOnHand,
    sh.ReorderLevel,
    sh.TargetStockLevel,

    sh.QuantityOnHand - bp.UnpickedBackorderQuantity
        AS StockAfterBackorderDemand,

    CASE
        WHEN sh.QuantityOnHand >= bp.UnpickedBackorderQuantity
            THEN 'Current Stock Covers Backorders'
        ELSE 'Current Stock Below Backorder Quantity'
    END AS InventoryCoverageStatus

FROM BackorderProducts bp

JOIN Warehouse.StockItems si
    ON bp.StockItemID = si.StockItemID

JOIN Warehouse.StockItemHoldings sh
    ON bp.StockItemID = sh.StockItemID

ORDER BY
    StockAfterBackorderDemand ASC;

/*========================================================
  Section 73: Backorder Exposure by Supplier
========================================================*/

WITH BackorderProducts AS
(
    SELECT
        ol.StockItemID,
        COUNT(DISTINCT Backorder.OrderID) AS BackorderOrders,
        SUM(ol.Quantity) AS UnpickedBackorderQuantity,
        SUM(ol.Quantity * ol.UnitPrice) AS EstimatedOrderLineValue

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL

    GROUP BY
        ol.StockItemID
)
SELECT
    sup.SupplierID,
    sup.SupplierName,

    COUNT(DISTINCT si.StockItemID) AS AffectedProducts,

    SUM(bp.BackorderOrders) AS ProductBackorderOrders,

    SUM(bp.UnpickedBackorderQuantity)
        AS TotalUnpickedQuantity,

    SUM(bp.EstimatedOrderLineValue)
        AS EstimatedOrderLineValue,

    SUM(sh.QuantityOnHand) AS CurrentInventory,

    SUM(bp.UnpickedBackorderQuantity)
        - SUM(sh.QuantityOnHand) AS InventoryExposureGap

FROM BackorderProducts bp

JOIN Warehouse.StockItems si
    ON bp.StockItemID = si.StockItemID

JOIN Purchasing.Suppliers sup
    ON si.SupplierID = sup.SupplierID

JOIN Warehouse.StockItemHoldings sh
    ON si.StockItemID = sh.StockItemID

GROUP BY
    sup.SupplierID,
    sup.SupplierName

ORDER BY
    TotalUnpickedQuantity DESC;


/*========================================================
  Section 74: Supplier Procurement vs Backorder Exposure
========================================================*/

WITH Procurement AS
(
    SELECT
        po.SupplierID,

        SUM(
            pol.OrderedOuters * pol.ExpectedUnitPricePerOuter
        ) AS TotalExpectedProcurementValue,

        SUM(pol.OrderedOuters) AS TotalOrderedOuters,

        SUM(pol.ReceivedOuters) AS TotalReceivedOuters

    FROM Purchasing.PurchaseOrders po

    JOIN Purchasing.PurchaseOrderLines pol
        ON po.PurchaseOrderID = pol.PurchaseOrderID

    GROUP BY po.SupplierID
),
Backorders AS
(
    SELECT
        si.SupplierID,

        COUNT(DISTINCT si.StockItemID) AS AffectedProducts,

        SUM(ol.Quantity) AS UnpickedQuantity,

        SUM(ol.Quantity * ol.UnitPrice)
            AS EstimatedBackorderValue

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    JOIN Warehouse.StockItems si
        ON ol.StockItemID = si.StockItemID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL

    GROUP BY si.SupplierID
)
SELECT
    sup.SupplierID,
    sup.SupplierName,

    p.TotalExpectedProcurementValue,
    p.TotalOrderedOuters,
    p.TotalReceivedOuters,

    b.AffectedProducts,
    b.UnpickedQuantity,
    b.EstimatedBackorderValue,

    CAST(
        100.0 * b.EstimatedBackorderValue /
        NULLIF(p.TotalExpectedProcurementValue, 0)
        AS DECIMAL(10,2)
    ) AS BackorderValueToProcurementPercentage

FROM Backorders b

JOIN Purchasing.Suppliers sup
    ON b.SupplierID = sup.SupplierID

LEFT JOIN Procurement p
    ON b.SupplierID = p.SupplierID

ORDER BY
    b.EstimatedBackorderValue DESC;

/*========================================================
  Section 75: Supplier-Level Inventory & Backorder Risk
========================================================*/

WITH Procurement AS
(
    SELECT
        SupplierID,

        SUM(
            OrderedOuters * ExpectedUnitPricePerOuter
        ) AS ProcurementValue

    FROM Purchasing.PurchaseOrders po

    JOIN Purchasing.PurchaseOrderLines pol
        ON po.PurchaseOrderID = pol.PurchaseOrderID

    GROUP BY SupplierID
),
Backorders AS
(
    SELECT
        si.SupplierID,

        COUNT(DISTINCT si.StockItemID) AS AffectedProducts,

        SUM(ol.Quantity) AS UnpickedQuantity,

        SUM(ol.Quantity * ol.UnitPrice)
            AS BackorderValue

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    JOIN Warehouse.StockItems si
        ON ol.StockItemID = si.StockItemID

    WHERE Backorder.PickingCompletedWhen IS NULL
      AND Original.BackorderOrderID IS NOT NULL

    GROUP BY si.SupplierID
),
Inventory AS
(
    SELECT
        si.SupplierID,

        SUM(sh.QuantityOnHand) AS CurrentInventory,

        SUM(
            sh.QuantityOnHand * sh.LastCostPrice
        ) AS EstimatedInventoryValue

    FROM Warehouse.StockItems si

    JOIN Warehouse.StockItemHoldings sh
        ON si.StockItemID = sh.StockItemID

    GROUP BY si.SupplierID
),
SupplierRisk AS
(
    SELECT
        s.SupplierID,
        s.SupplierName,

        p.ProcurementValue,

        b.AffectedProducts,
        b.UnpickedQuantity,
        b.BackorderValue,

        i.CurrentInventory,
        i.EstimatedInventoryValue,

        CAST(
            100.0 * p.ProcurementValue /
            NULLIF(SUM(p.ProcurementValue) OVER (), 0)
            AS DECIMAL(10,2)
        ) AS ProcurementShare

    FROM Purchasing.Suppliers s

    JOIN Procurement p
        ON s.SupplierID = p.SupplierID

    LEFT JOIN Backorders b
        ON s.SupplierID = b.SupplierID

    LEFT JOIN Inventory i
        ON s.SupplierID = i.SupplierID
)
SELECT
    SupplierID,
    SupplierName,

    ProcurementValue,
    ProcurementShare,

    AffectedProducts,
    UnpickedQuantity,
    BackorderValue,

    CurrentInventory,
    EstimatedInventoryValue,

    CASE
        WHEN ProcurementShare >= 50
             AND COALESCE(UnpickedQuantity, 0) > 0
            THEN 'High Supplier Exposure'

        WHEN COALESCE(UnpickedQuantity, 0) > 0
            THEN 'Backorder Exposure'

        WHEN ProcurementShare >= 20
            THEN 'High Procurement Concentration'

        ELSE 'Lower Observed Exposure'
    END AS SupplierRiskCategory

FROM SupplierRisk

ORDER BY
    ProcurementShare DESC;

/*========================================================
  Section 76: Backorder Exposure by Product Category
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,

    sg.StockGroupName,

    COUNT(DISTINCT Backorder.OrderID)
        AS BackorderOrders,

    SUM(ol.Quantity)
        AS UnpickedQuantity,

    SUM(ol.Quantity * ol.UnitPrice)
        AS EstimatedOrderLineValue

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

JOIN Sales.OrderLines ol
    ON Backorder.OrderID = ol.OrderID

JOIN Warehouse.StockItems si
    ON ol.StockItemID = si.StockItemID

LEFT JOIN Warehouse.StockItemStockGroups sisg
    ON si.StockItemID = sisg.StockItemID

LEFT JOIN Warehouse.StockGroups sg
    ON sisg.StockGroupID = sg.StockGroupID

WHERE Original.BackorderOrderID IS NOT NULL
  AND Backorder.PickingCompletedWhen IS NULL

GROUP BY
    si.StockItemID,
    si.StockItemName,
    sg.StockGroupName

ORDER BY
    UnpickedQuantity DESC;

/*========================================================
  Section 77: Validate Affected Product Stock-Group Mapping
========================================================*/

SELECT
    si.StockItemID,
    si.StockItemName,
    COUNT(DISTINCT sg.StockGroupID) AS NumberOfStockGroups,

    STRING_AGG(
        CAST(sg.StockGroupName AS NVARCHAR(MAX)),
        ', '
    ) AS AssignedStockGroups

FROM Warehouse.StockItems si

JOIN Warehouse.StockItemStockGroups sisg
    ON si.StockItemID = sisg.StockItemID

JOIN Warehouse.StockGroups sg
    ON sisg.StockGroupID = sg.StockGroupID

WHERE si.StockItemID IN
(
    77, 78, 80, 86, 95, 98, 184, 193, 204
)

GROUP BY
    si.StockItemID,
    si.StockItemName

ORDER BY
    si.StockItemID;

/*========================================================
  Section 78: Backorder Exposure by Product Type
========================================================*/

WITH BackorderProducts AS
(
    SELECT
        si.StockItemID,
        si.StockItemName,

        SUM(ol.Quantity) AS UnpickedQuantity,

        COUNT(DISTINCT Backorder.OrderID)
            AS BackorderOrders,

        SUM(ol.Quantity * ol.UnitPrice)
            AS EstimatedOrderLineValue

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    JOIN Warehouse.StockItems si
        ON ol.StockItemID = si.StockItemID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL

    GROUP BY
        si.StockItemID,
        si.StockItemName
),
ProductClassification AS
(
    SELECT
        bp.*,

        CASE
            WHEN EXISTS
            (
                SELECT 1
                FROM Warehouse.StockItemStockGroups sisg
                JOIN Warehouse.StockGroups sg
                    ON sisg.StockGroupID = sg.StockGroupID
                WHERE sisg.StockItemID = bp.StockItemID
                  AND sg.StockGroupName = 'Clothing'
            )
            THEN 'Clothing'

            WHEN EXISTS
            (
                SELECT 1
                FROM Warehouse.StockItemStockGroups sisg
                JOIN Warehouse.StockGroups sg
                    ON sisg.StockGroupID = sg.StockGroupID
                WHERE sisg.StockItemID = bp.StockItemID
                  AND sg.StockGroupName = 'Packaging Materials'
            )
            THEN 'Packaging Materials'

            ELSE 'Other'
        END AS ProductType

    FROM BackorderProducts bp
)
SELECT
    ProductType,

    COUNT(*) AS AffectedProducts,

    SUM(BackorderOrders) AS ProductBackorderOrders,

    SUM(UnpickedQuantity) AS TotalUnpickedQuantity,

    SUM(EstimatedOrderLineValue) AS EstimatedOrderLineValue,

    CAST(
        100.0 * SUM(UnpickedQuantity) /
        SUM(SUM(UnpickedQuantity)) OVER ()
        AS DECIMAL(10,2)
    ) AS UnpickedQuantitySharePercentage

FROM ProductClassification

GROUP BY ProductType

ORDER BY TotalUnpickedQuantity DESC;


/*========================================================
  Section 79: Backorder Exposure Concentration by Product
========================================================*/

WITH ProductBackorders AS
(
    SELECT
        si.StockItemID,
        si.StockItemName,

        COUNT(DISTINCT Backorder.OrderID)
            AS BackorderOrders,

        SUM(ol.Quantity) AS UnpickedQuantity,

        SUM(ol.Quantity * ol.UnitPrice)
            AS EstimatedOrderLineValue

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    JOIN Warehouse.StockItems si
        ON ol.StockItemID = si.StockItemID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL

    GROUP BY
        si.StockItemID,
        si.StockItemName
),
RankedProducts AS
(
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY UnpickedQuantity DESC
        ) AS ProductRank,

        SUM(UnpickedQuantity) OVER (
            ORDER BY UnpickedQuantity DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS CumulativeUnpickedQuantity,

        SUM(UnpickedQuantity) OVER () AS TotalUnpickedQuantity

    FROM ProductBackorders
)
SELECT
    ProductRank,
    StockItemID,
    StockItemName,

    BackorderOrders,
    UnpickedQuantity,

    EstimatedOrderLineValue,

    CAST(
        100.0 * UnpickedQuantity /
        NULLIF(TotalUnpickedQuantity, 0)
        AS DECIMAL(10,2)
    ) AS IndividualQuantityShare,

    CAST(
        100.0 * CumulativeUnpickedQuantity /
        NULLIF(TotalUnpickedQuantity, 0)
        AS DECIMAL(10,2)
    ) AS CumulativeQuantityShare

FROM RankedProducts

ORDER BY ProductRank;

/*========================================================
  Section 80: Backorder Exposure KPI Summary
========================================================*/

WITH BackorderData AS
(
    SELECT
        Backorder.OrderID,
        ol.StockItemID,
        ol.Quantity,
        ol.Quantity * ol.UnitPrice AS EstimatedOrderLineValue

    FROM Sales.Orders Original

    JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    JOIN Sales.OrderLines ol
        ON Backorder.OrderID = ol.OrderID

    WHERE Original.BackorderOrderID IS NOT NULL
      AND Backorder.PickingCompletedWhen IS NULL
),
ProductSummary AS
(
    SELECT
        StockItemID,
        COUNT(DISTINCT OrderID) AS BackorderOrders,
        SUM(Quantity) AS UnpickedQuantity,
        SUM(EstimatedOrderLineValue) AS EstimatedOrderLineValue

    FROM BackorderData

    GROUP BY StockItemID
)
SELECT
    COUNT(*) AS AffectedProducts,

    SUM(BackorderOrders) AS ProductBackorderOrders,

    SUM(UnpickedQuantity) AS TotalUnpickedQuantity,

    SUM(EstimatedOrderLineValue)
        AS EstimatedOrderLineValue,

    MAX(UnpickedQuantity) AS HighestProductUnpickedQuantity,

    CAST(
        AVG(CAST(UnpickedQuantity AS DECIMAL(18,2)))
        AS DECIMAL(18,2)
    ) AS AverageUnpickedQuantityPerProduct,

    CAST(
        100.0 * SUM(
            CASE WHEN UnpickedQuantity >= 40000
                 THEN UnpickedQuantity ELSE 0 END
        ) / NULLIF(SUM(UnpickedQuantity), 0)
        AS DECIMAL(10,2)
    ) AS QuantityShareFromProductsWith40000PlusUnits

FROM ProductSummary;

/*========================================================
  Section 81: Overall Operations Performance KPI
========================================================*/

SELECT
    COUNT(*) AS TotalOrders,

    SUM(
        CASE
            WHEN BackorderOrderID IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS OrdersWithBackorderLink,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS OrdersWithPickingCompleted,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NULL THEN 1
            ELSE 0
        END
    ) AS OrdersWithoutPickingCompleted,

    CAST(
        100.0 * SUM(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL THEN 1
                ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(10,2)
    ) AS PickingCompletionPercentage,

    CAST(
        AVG(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL
                THEN CAST(
                    DATEDIFF(
                        MINUTE,
                        OrderDate,
                        PickingCompletedWhen
                    ) AS DECIMAL(18,2)
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AverageOrderToPickingDays

FROM Sales.Orders;

/*========================================================
  Section 82: Annual Picking Completion Performance
========================================================*/

SELECT
    YEAR(OrderDate) AS OrderYear,

    COUNT(*) AS TotalOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS CompletedPickingOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NULL THEN 1
            ELSE 0
        END
    ) AS IncompletePickingOrders,

    CAST(
        100.0 * SUM(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL THEN 1
                ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(10,2)
    ) AS PickingCompletionPercentage,

    CAST(
        AVG(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    OrderDate,
                    PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AveragePickingDays

FROM Sales.Orders

GROUP BY YEAR(OrderDate)

ORDER BY OrderYear;


/*========================================================
  Section 83: Monthly Picking Completion Performance
========================================================*/

SELECT
    YEAR(OrderDate) AS OrderYear,
    MONTH(OrderDate) AS OrderMonth,

    DATENAME(MONTH, OrderDate) AS MonthName,

    COUNT(*) AS TotalOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS CompletedPickingOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NULL THEN 1
            ELSE 0
        END
    ) AS IncompletePickingOrders,

    CAST(
        100.0 * SUM(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL THEN 1
                ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(10,2)
    ) AS PickingCompletionPercentage

FROM Sales.Orders

GROUP BY
    YEAR(OrderDate),
    MONTH(OrderDate),
    DATENAME(MONTH, OrderDate)

ORDER BY
    OrderYear,
    OrderMonth;

/*========================================================
  Section 84: Monthly Order Volume vs Picking Performance
========================================================*/

SELECT
    YEAR(OrderDate) AS OrderYear,
    MONTH(OrderDate) AS OrderMonth,

    COUNT(*) AS TotalOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS CompletedPickingOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NULL THEN 1
            ELSE 0
        END
    ) AS IncompletePickingOrders,

    CAST(
        100.0 * SUM(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL THEN 1
                ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(10,2)
    ) AS PickingCompletionPercentage,

    CAST(
        AVG(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    OrderDate,
                    PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AveragePickingDays

FROM Sales.Orders

GROUP BY
    YEAR(OrderDate),
    MONTH(OrderDate)

ORDER BY
    OrderYear,
    OrderMonth;

/*========================================================
  Section 85: Picking Performance by Backorder Status
========================================================*/

SELECT
    CASE
        WHEN BackorderOrderID IS NOT NULL
            THEN 'Backorder Linked'
        ELSE 'No Backorder Link'
    END AS BackorderStatus,

    COUNT(*) AS TotalOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NOT NULL THEN 1
            ELSE 0
        END
    ) AS CompletedPickingOrders,

    SUM(
        CASE
            WHEN PickingCompletedWhen IS NULL THEN 1
            ELSE 0
        END
    ) AS IncompletePickingOrders,

    CAST(
        100.0 * SUM(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL THEN 1
                ELSE 0
            END
        ) / COUNT(*)
        AS DECIMAL(10,2)
    ) AS PickingCompletionPercentage,

    CAST(
        AVG(
            CASE
                WHEN PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    OrderDate,
                    PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AveragePickingDays

FROM Sales.Orders

GROUP BY
    CASE
        WHEN BackorderOrderID IS NOT NULL
            THEN 'Backorder Linked'
        ELSE 'No Backorder Link'
    END

ORDER BY
    BackorderStatus;

/*========================================================
  Section 86: Original vs Linked Backorder Performance
========================================================*/

SELECT
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Backorder Picking Completed'
        ELSE 'Backorder Picking Incomplete'
    END AS LinkedBackorderStatus,

    COUNT(*) AS LinkedOrderPairs,

    SUM(
        CASE
            WHEN Original.PickingCompletedWhen IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS OriginalPickingCompleted,

    SUM(
        CASE
            WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS BackorderPickingCompleted,

    CAST(
        AVG(
            CASE
                WHEN Original.PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    Original.OrderDate,
                    Original.PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AverageOriginalPickingDays,

    CAST(
        AVG(
            CASE
                WHEN Backorder.PickingCompletedWhen IS NOT NULL
                THEN DATEDIFF(
                    MINUTE,
                    Backorder.OrderDate,
                    Backorder.PickingCompletedWhen
                ) / 1440.0
            END
        )
        AS DECIMAL(10,2)
    ) AS AverageBackorderPickingDays

FROM Sales.Orders Original

JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

GROUP BY
    CASE
        WHEN Backorder.PickingCompletedWhen IS NOT NULL
            THEN 'Backorder Picking Completed'
        ELSE 'Backorder Picking Incomplete'
    END

ORDER BY
    LinkedBackorderStatus;

/*========================================================
  Section 87: Backorder Fulfillment Time Distribution
========================================================*/

WITH BackorderFulfillment AS
(
    SELECT
        Backorder.OrderID,

        DATEDIFF(
            MINUTE,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        ) / 1440.0 AS PickingDays

    FROM Sales.Orders Original

    INNER JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    WHERE Backorder.PickingCompletedWhen IS NOT NULL
),

CategorizedBackorders AS
(
    SELECT
        CASE
            WHEN PickingDays <= 7 THEN '0-7 Days'
            WHEN PickingDays <= 30 THEN '8-30 Days'
            WHEN PickingDays <= 60 THEN '31-60 Days'
            WHEN PickingDays <= 90 THEN '61-90 Days'
            ELSE 'Above 90 Days'
        END AS FulfillmentTimeCategory,

        CASE
            WHEN PickingDays <= 7 THEN 1
            WHEN PickingDays <= 30 THEN 2
            WHEN PickingDays <= 60 THEN 3
            WHEN PickingDays <= 90 THEN 4
            ELSE 5
        END AS SortOrder,

        PickingDays

    FROM BackorderFulfillment
)

SELECT
    FulfillmentTimeCategory,

    COUNT(*) AS BackorderCount,

    CAST(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS PercentageOfCompletedBackorders,

    CAST(
        AVG(PickingDays)
        AS DECIMAL(10,2)
    ) AS AveragePickingDays

FROM CategorizedBackorders

GROUP BY
    FulfillmentTimeCategory,
    SortOrder

ORDER BY
    SortOrder;

/*========================================================
  Section 88: Backorder Fulfillment Time by Year
========================================================*/

SELECT
    YEAR(Backorder.OrderDate) AS OrderYear,

    COUNT(*) AS CompletedBackorders,

    CAST(
        AVG(
            DATEDIFF(
                MINUTE,
                Backorder.OrderDate,
                Backorder.PickingCompletedWhen
            ) / 1440.0
        )
        AS DECIMAL(10,2)
    ) AS AveragePickingDays,

    MIN(
        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        )
    ) AS MinimumPickingDays,

    MAX(
        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        )
    ) AS MaximumPickingDays

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Backorder.PickingCompletedWhen IS NOT NULL

GROUP BY
    YEAR(Backorder.OrderDate)

ORDER BY
    OrderYear;

/*========================================================
  Section 89: Longest Completed Backorder Picking Times
========================================================*/

SELECT TOP 20

    Original.OrderID AS OriginalOrderID,

    Backorder.OrderID AS BackorderOrderID,

    Original.OrderDate AS OriginalOrderDate,

    Backorder.OrderDate AS BackorderOrderDate,

    Original.PickingCompletedWhen AS OriginalPickingDate,

    Backorder.PickingCompletedWhen AS BackorderPickingDate,

    DATEDIFF(
        DAY,
        Backorder.OrderDate,
        Backorder.PickingCompletedWhen
    ) AS BackorderPickingDays,

    DATEDIFF(
        DAY,
        Original.PickingCompletedWhen,
        Backorder.PickingCompletedWhen
    ) AS GapAfterOriginalPicking

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE
    Backorder.PickingCompletedWhen IS NOT NULL
    AND Original.PickingCompletedWhen IS NOT NULL

ORDER BY
    BackorderPickingDays DESC;

/*========================================================
  Section 90: Validate Extreme Backorder Fulfillment
========================================================*/

WITH BackorderDetails AS
(
    SELECT TOP 20
        Original.OrderID AS OriginalOrderID,
        Backorder.OrderID AS BackorderOrderID,
        Original.OrderDate,
        Backorder.PickingCompletedWhen,

        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        ) AS BackorderPickingDays

    FROM Sales.Orders Original

    INNER JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    WHERE
        Backorder.PickingCompletedWhen IS NOT NULL
        AND Original.PickingCompletedWhen IS NOT NULL

    ORDER BY
        BackorderPickingDays DESC
),

LineSummary AS
(
    SELECT
        OrderID,
        COUNT(*) AS TotalOrderLines,
        SUM(Quantity) AS TotalOrderedQuantity,
        SUM(PickedQuantity) AS TotalPickedQuantity
    FROM Sales.OrderLines
    GROUP BY OrderID
),

InvoiceSummary AS
(
    SELECT
        OrderID,
        COUNT(*) AS InvoiceCount
    FROM Sales.Invoices
    WHERE OrderID IS NOT NULL
    GROUP BY OrderID
)

SELECT
    B.OriginalOrderID,
    B.BackorderOrderID,
    B.BackorderPickingDays,

    O.TotalOrderLines AS OriginalOrderLines,
    O.TotalOrderedQuantity AS OriginalOrderedQty,
    O.TotalPickedQuantity AS OriginalPickedQty,

    BO.TotalOrderLines AS BackorderLines,
    BO.TotalOrderedQuantity AS BackorderOrderedQty,
    BO.TotalPickedQuantity AS BackorderPickedQty,

    COALESCE(OI.InvoiceCount, 0) AS OriginalInvoiceCount,
    COALESCE(BI.InvoiceCount, 0) AS BackorderInvoiceCount

FROM BackorderDetails B

LEFT JOIN LineSummary O
    ON B.OriginalOrderID = O.OrderID

LEFT JOIN LineSummary BO
    ON B.BackorderOrderID = BO.OrderID

LEFT JOIN InvoiceSummary OI
    ON B.OriginalOrderID = OI.OrderID

LEFT JOIN InvoiceSummary BI
    ON B.BackorderOrderID = BI.OrderID

ORDER BY
    B.BackorderPickingDays DESC;

/*========================================================
  Section 91: Extreme Backorder Invoice Date Validation
========================================================*/

WITH BackorderDetails AS
(
    SELECT TOP 20
        Original.OrderID AS OriginalOrderID,
        Backorder.OrderID AS BackorderOrderID,
        Backorder.OrderDate AS BackorderOrderDate,
        Backorder.PickingCompletedWhen AS BackorderPickingDate,

        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        ) AS BackorderPickingDays

    FROM Sales.Orders Original

    INNER JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    WHERE
        Backorder.PickingCompletedWhen IS NOT NULL
        AND Original.PickingCompletedWhen IS NOT NULL

    ORDER BY
        BackorderPickingDays DESC
)

SELECT
    B.OriginalOrderID,
    B.BackorderOrderID,
    B.BackorderPickingDays,

    I.InvoiceDate AS OriginalInvoiceDate,
    BI.InvoiceDate AS BackorderInvoiceDate,

    DATEDIFF(
        DAY,
        B.BackorderOrderDate,
        BI.InvoiceDate
    ) AS DaysFromBackorderToInvoice,

    DATEDIFF(
        DAY,
        BI.InvoiceDate,
        B.BackorderPickingDate
    ) AS DaysFromInvoiceToPicking

FROM BackorderDetails B

LEFT JOIN Sales.Invoices I
    ON B.OriginalOrderID = I.OrderID

LEFT JOIN Sales.Invoices BI
    ON B.BackorderOrderID = BI.OrderID

ORDER BY
    B.BackorderPickingDays DESC;

/*========================================================
  Section 92: Backorder Customer and Product Validation
========================================================*/

WITH BackorderDetails AS
(
    SELECT TOP 20
        Original.OrderID AS OriginalOrderID,
        Backorder.OrderID AS BackorderOrderID,
        Original.CustomerID AS OriginalCustomerID,
        Backorder.CustomerID AS BackorderCustomerID,

        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        ) AS BackorderPickingDays

    FROM Sales.Orders Original

    INNER JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    WHERE
        Backorder.PickingCompletedWhen IS NOT NULL
        AND Original.PickingCompletedWhen IS NOT NULL

    ORDER BY
        BackorderPickingDays DESC
)

SELECT
    B.OriginalOrderID,
    B.BackorderOrderID,
    B.BackorderPickingDays,

    B.OriginalCustomerID,
    B.BackorderCustomerID,

    CASE
        WHEN B.OriginalCustomerID = B.BackorderCustomerID
        THEN 'Same Customer'
        ELSE 'Different Customer'
    END AS CustomerValidation,

    COUNT(DISTINCT OL.StockItemID) AS OriginalDistinctProducts,
    COUNT(DISTINCT BL.StockItemID) AS BackorderDistinctProducts,

    SUM(OL.Quantity) AS OriginalOrderedQuantity,
    SUM(BL.Quantity) AS BackorderOrderedQuantity

FROM BackorderDetails B

LEFT JOIN Sales.OrderLines OL
    ON B.OriginalOrderID = OL.OrderID

LEFT JOIN Sales.OrderLines BL
    ON B.BackorderOrderID = BL.OrderID

GROUP BY
    B.OriginalOrderID,
    B.BackorderOrderID,
    B.BackorderPickingDays,
    B.OriginalCustomerID,
    B.BackorderCustomerID

ORDER BY
    B.BackorderPickingDays DESC;

/*========================================================
  Section 93: Exact Product Matching in Backorders
========================================================*/

WITH BackorderDetails AS
(
    SELECT TOP 20
        Original.OrderID AS OriginalOrderID,
        Backorder.OrderID AS BackorderOrderID,

        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        ) AS BackorderPickingDays

    FROM Sales.Orders Original

    INNER JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    WHERE
        Backorder.PickingCompletedWhen IS NOT NULL
        AND Original.PickingCompletedWhen IS NOT NULL

    ORDER BY
        BackorderPickingDays DESC
)

SELECT
    B.OriginalOrderID,
    B.BackorderOrderID,
    B.BackorderPickingDays,

    OL.StockItemID,
    SI.StockItemName,

    OL.Quantity AS OriginalOrderedQuantity,
    BL.Quantity AS BackorderOrderedQuantity,

    OL.PickedQuantity AS OriginalPickedQuantity,
    BL.PickedQuantity AS BackorderPickedQuantity,

    CASE
        WHEN BL.StockItemID IS NOT NULL
        THEN 'Product Matched'
        ELSE 'Product Not Matched'
    END AS ProductValidation

FROM BackorderDetails B

INNER JOIN Sales.OrderLines OL
    ON B.OriginalOrderID = OL.OrderID

LEFT JOIN Sales.OrderLines BL
    ON B.BackorderOrderID = BL.OrderID
    AND OL.StockItemID = BL.StockItemID

INNER JOIN Warehouse.StockItems SI
    ON OL.StockItemID = SI.StockItemID

ORDER BY
    B.BackorderPickingDays DESC,
    B.OriginalOrderID,
    OL.StockItemID;

/*========================================================
  Section 94: Original vs Backorder Product Details
========================================================*/

WITH BackorderDetails AS
(
    SELECT TOP 20
        Original.OrderID AS OriginalOrderID,
        Backorder.OrderID AS BackorderOrderID,

        DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Backorder.PickingCompletedWhen
        ) AS BackorderPickingDays

    FROM Sales.Orders Original

    INNER JOIN Sales.Orders Backorder
        ON Original.BackorderOrderID = Backorder.OrderID

    WHERE
        Backorder.PickingCompletedWhen IS NOT NULL
        AND Original.PickingCompletedWhen IS NOT NULL

    ORDER BY
        BackorderPickingDays DESC
)

SELECT
    B.OriginalOrderID,
    B.BackorderOrderID,
    B.BackorderPickingDays,

    'Original Order' AS OrderType,

    OL.StockItemID,
    SI.StockItemName,
    OL.Quantity,
    OL.PickedQuantity

FROM BackorderDetails B

INNER JOIN Sales.OrderLines OL
    ON B.OriginalOrderID = OL.OrderID

INNER JOIN Warehouse.StockItems SI
    ON OL.StockItemID = SI.StockItemID

UNION ALL

SELECT
    B.OriginalOrderID,
    B.BackorderOrderID,
    B.BackorderPickingDays,

    'Linked Backorder' AS OrderType,

    BL.StockItemID,
    SI.StockItemName,
    BL.Quantity,
    BL.PickedQuantity

FROM BackorderDetails B

INNER JOIN Sales.OrderLines BL
    ON B.BackorderOrderID = BL.OrderID

INNER JOIN Warehouse.StockItems SI
    ON BL.StockItemID = SI.StockItemID

ORDER BY
    BackorderPickingDays DESC,
    OriginalOrderID,
    OrderType,
    StockItemID;

/*========================================================
  Section 95: Product Matching Across All Backorders
========================================================*/

WITH LinkedPairs AS
(
    SELECT
        OrderID AS OriginalOrderID,
        BackorderOrderID
    FROM Sales.Orders
    WHERE BackorderOrderID IS NOT NULL
),

OriginalProducts AS
(
    SELECT
        LP.OriginalOrderID,
        COUNT(DISTINCT OL.StockItemID) AS OriginalProductCount
    FROM LinkedPairs LP
    INNER JOIN Sales.OrderLines OL
        ON LP.OriginalOrderID = OL.OrderID
    GROUP BY LP.OriginalOrderID
),

BackorderProducts AS
(
    SELECT
        LP.OriginalOrderID,
        COUNT(DISTINCT BL.StockItemID) AS BackorderProductCount
    FROM LinkedPairs LP
    INNER JOIN Sales.OrderLines BL
        ON LP.BackorderOrderID = BL.OrderID
    GROUP BY LP.OriginalOrderID
),

MatchedProducts AS
(
    SELECT
        LP.OriginalOrderID,
        COUNT(DISTINCT OL.StockItemID) AS MatchedProductCount
    FROM LinkedPairs LP
    INNER JOIN Sales.OrderLines OL
        ON LP.OriginalOrderID = OL.OrderID
    WHERE EXISTS
    (
        SELECT 1
        FROM Sales.OrderLines BL
        WHERE
            BL.OrderID = LP.BackorderOrderID
            AND BL.StockItemID = OL.StockItemID
    )
    GROUP BY LP.OriginalOrderID
),

PairResults AS
(
    SELECT
        LP.OriginalOrderID,
        OP.OriginalProductCount,
        BP.BackorderProductCount,
        ISNULL(MP.MatchedProductCount, 0) AS MatchedProductCount,

        CASE
            WHEN ISNULL(MP.MatchedProductCount, 0) = 0
                THEN 'No Product Match'

            WHEN MP.MatchedProductCount = OP.OriginalProductCount
             AND MP.MatchedProductCount = BP.BackorderProductCount
                THEN 'Exact Product Match'

            ELSE 'Partial Product Match'
        END AS MatchStatus

    FROM LinkedPairs LP

    INNER JOIN OriginalProducts OP
        ON LP.OriginalOrderID = OP.OriginalOrderID

    INNER JOIN BackorderProducts BP
        ON LP.OriginalOrderID = BP.OriginalOrderID

    LEFT JOIN MatchedProducts MP
        ON LP.OriginalOrderID = MP.OriginalOrderID
)

SELECT
    MatchStatus,
    COUNT(*) AS TotalBackorderPairs,

    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(10,2)
    ) AS PercentageOfPairs

FROM PairResults

GROUP BY MatchStatus

ORDER BY TotalBackorderPairs DESC;

/*========================================================
  Section 95: Customer Matching in Linked Backorders
========================================================*/

SELECT
    CASE
        WHEN Original.CustomerID = Backorder.CustomerID
            THEN 'Same Customer'
        ELSE 'Different Customer'
    END AS CustomerMatchStatus,

    COUNT(*) AS TotalBackorderPairs,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS PercentageOfPairs

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

GROUP BY
    CASE
        WHEN Original.CustomerID = Backorder.CustomerID
            THEN 'Same Customer'
        ELSE 'Different Customer'
    END;

/*========================================================
  Section 96: Original vs Linked Backorder Order Dates
========================================================*/

SELECT
    CASE
        WHEN Original.OrderDate = Backorder.OrderDate
            THEN 'Same Order Date'
        ELSE 'Different Order Date'
    END AS OrderDateMatchStatus,

    COUNT(*) AS TotalBackorderPairs,

    CAST(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS PercentageOfPairs,

    AVG(
        CAST(
            DATEDIFF(
                DAY,
                Original.OrderDate,
                Backorder.OrderDate
            ) AS DECIMAL(10,2)
        )
    ) AS AverageOrderDateGapDays

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

GROUP BY
    CASE
        WHEN Original.OrderDate = Backorder.OrderDate
            THEN 'Same Order Date'
        ELSE 'Different Order Date'
    END;

/*========================================================
  Section 97: Original vs Linked Backorder Quantities
========================================================*/

WITH OrderQuantities AS
(
    SELECT
        OrderID,
        SUM(Quantity) AS TotalOrderedQuantity,
        SUM(PickedQuantity) AS TotalPickedQuantity,
        COUNT(*) AS TotalOrderLines

    FROM Sales.OrderLines

    GROUP BY OrderID
)

SELECT
    COUNT(*) AS TotalBackorderPairs,

    SUM(OQ.TotalOrderedQuantity) AS OriginalTotalQuantity,
    SUM(BQ.TotalOrderedQuantity) AS LinkedBackorderTotalQuantity,

    AVG(
        CAST(OQ.TotalOrderedQuantity AS DECIMAL(18,2))
    ) AS AverageOriginalOrderQuantity,

    AVG(
        CAST(BQ.TotalOrderedQuantity AS DECIMAL(18,2))
    ) AS AverageLinkedBackorderQuantity,

    SUM(OQ.TotalOrderLines) AS OriginalOrderLines,
    SUM(BQ.TotalOrderLines) AS LinkedBackorderLines

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

INNER JOIN OrderQuantities OQ
    ON Original.OrderID = OQ.OrderID

INNER JOIN OrderQuantities BQ
    ON Backorder.OrderID = BQ.OrderID;

WITH LinkedOrderPicking AS
(
    SELECT
        OL.OrderID,
        SUM(OL.Quantity) AS OrderedQuantity,
        SUM(OL.PickedQuantity) AS PickedQuantity
    FROM Sales.OrderLines OL
    WHERE OL.OrderID IN
    (
        SELECT BackorderOrderID
        FROM Sales.Orders
        WHERE BackorderOrderID IS NOT NULL
    )
    GROUP BY OL.OrderID
),
ClassifiedOrders AS
(
    SELECT
        OrderID,
        OrderedQuantity,
        PickedQuantity,
        CASE
            WHEN OrderedQuantity = PickedQuantity
                THEN 'Fully Picked'
            WHEN PickedQuantity = 0
                THEN 'Not Picked'
            ELSE 'Partially Picked'
        END AS PickingStatus
    FROM LinkedOrderPicking
)

SELECT
    PickingStatus,
    COUNT(*) AS TotalOrders,
    SUM(OrderedQuantity) AS TotalOrderedQuantity,
    SUM(PickedQuantity) AS TotalPickedQuantity,

    CAST(
        SUM(PickedQuantity) * 100.0 /
        NULLIF(SUM(OrderedQuantity), 0)
        AS DECIMAL(5,2)
    ) AS PickingCompletionPercentage

FROM ClassifiedOrders
GROUP BY PickingStatus
ORDER BY PickingStatus;

--99. Check linked order status against invoice records

WITH LinkedOrderPicking AS
(
    SELECT
        O.OrderID,
        SUM(OL.Quantity) AS OrderedQuantity,
        SUM(OL.PickedQuantity) AS PickedQuantity
    FROM Sales.Orders O
    INNER JOIN Sales.OrderLines OL
        ON O.OrderID = OL.OrderID
    WHERE O.OrderID IN
    (
        SELECT BackorderOrderID
        FROM Sales.Orders
        WHERE BackorderOrderID IS NOT NULL
    )
    GROUP BY O.OrderID
),
ClassifiedOrders AS
(
    SELECT
        OrderID,
        CASE
            WHEN OrderedQuantity = PickedQuantity
                THEN 'Fully Picked'
            WHEN PickedQuantity = 0
                THEN 'Not Picked'
            ELSE 'Partially Picked'
        END AS PickingStatus
    FROM LinkedOrderPicking
)

SELECT
    C.PickingStatus,

    CASE
        WHEN I.OrderID IS NOT NULL
            THEN 'Invoice Exists'
        ELSE 'No Invoice'
    END AS InvoiceStatus,

    COUNT(*) AS TotalOrders

FROM ClassifiedOrders C

LEFT JOIN
(
    SELECT DISTINCT OrderID
    FROM Sales.Invoices
    WHERE OrderID IS NOT NULL
) I
    ON C.OrderID = I.OrderID

GROUP BY
    C.PickingStatus,
    CASE
        WHEN I.OrderID IS NOT NULL
            THEN 'Invoice Exists'
        ELSE 'No Invoice'
    END

ORDER BY
    C.PickingStatus,
    InvoiceStatus;

-- 100 — Investigate the 3,080 unpicked linked orders.

SELECT
    CASE
        WHEN O.PickingCompletedWhen IS NULL
            THEN 'No Picking Timestamp'
        ELSE 'Picking Timestamp Exists'
    END AS PickingTimestampStatus,

    COUNT(*) AS TotalOrders

FROM Sales.Orders O

WHERE O.OrderID IN
(
    SELECT BackorderOrderID
    FROM Sales.Orders
    WHERE BackorderOrderID IS NOT NULL
)

AND NOT EXISTS
(
    SELECT 1
    FROM Sales.OrderLines OL
    WHERE OL.OrderID = O.OrderID
    GROUP BY OL.OrderID
    HAVING SUM(OL.Quantity) = SUM(OL.PickedQuantity)
)

GROUP BY
    CASE
        WHEN O.PickingCompletedWhen IS NULL
            THEN 'No Picking Timestamp'
        ELSE 'Picking Timestamp Exists'
    END;

-- 101 — Check the original orders linked to these 3,080 unpicked orders
SELECT
    CASE
        WHEN Original.PickingCompletedWhen IS NULL
            THEN 'Original Not Picked'
        ELSE 'Original Picked'
    END AS OriginalPickingStatus,

    COUNT(*) AS TotalOrders

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE Backorder.PickingCompletedWhen IS NULL

GROUP BY
    CASE
        WHEN Original.PickingCompletedWhen IS NULL
            THEN 'Original Not Picked'
        ELSE 'Original Picked'
    END;

-- 102 — Compare original and linked order dates and picking timestamps
SELECT
    COUNT(*) AS TotalPairs,

    AVG(
        CAST(
            DATEDIFF(
                DAY,
                Original.PickingCompletedWhen,
                Backorder.OrderDate
            ) AS DECIMAL(10,2)
        )
    ) AS AverageDaysBetweenOriginalPickingAndLinkedOrder,

    MIN(
        DATEDIFF(
            DAY,
            Original.PickingCompletedWhen,
            Backorder.OrderDate
        )
    ) AS MinimumDays,

    MAX(
        DATEDIFF(
            DAY,
            Original.PickingCompletedWhen,
            Backorder.OrderDate
        )
    ) AS MaximumDays

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE
    Backorder.PickingCompletedWhen IS NULL
    AND Original.PickingCompletedWhen IS NOT NULL;

-- 103 — Distribution of date gaps
SELECT
    CASE
        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) = 0 THEN 'Same Day'

        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) BETWEEN 1 AND 7 THEN '1-7 Days'

        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) BETWEEN 8 AND 30 THEN '8-30 Days'

        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) BETWEEN 31 AND 90 THEN '31-90 Days'

        ELSE 'Above 90 Days'
    END AS DateGapCategory,

    COUNT(*) AS TotalPairs,

    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS PercentageOfPairs

FROM Sales.Orders Original

INNER JOIN Sales.Orders Backorder
    ON Original.BackorderOrderID = Backorder.OrderID

WHERE
    Backorder.PickingCompletedWhen IS NULL
    AND Original.PickingCompletedWhen IS NOT NULL

GROUP BY
    CASE
        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) = 0 THEN 'Same Day'
        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) BETWEEN 1 AND 7 THEN '1-7 Days'
        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) BETWEEN 8 AND 30 THEN '8-30 Days'
        WHEN DATEDIFF(
            DAY,
            Backorder.OrderDate,
            Original.PickingCompletedWhen
        ) BETWEEN 31 AND 90 THEN '31-90 Days'
        ELSE 'Above 90 Days'
    END

ORDER BY
    MIN(DATEDIFF(
        DAY,
        Backorder.OrderDate,
        Original.PickingCompletedWhen
    ));
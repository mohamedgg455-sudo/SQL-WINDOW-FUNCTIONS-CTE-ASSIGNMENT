/*
SQL WINDOW FUNCTIONS & CTE — ASSIGNMENT 01
Database: Northwind (SQL Server / T-SQL)

Assumed standard Northwind tables:
  Customers, Orders, [Order Details], Products, Categories, Employees

Sales amount is calculated as:
  UnitPrice * Quantity * (1 - Discount)

Run each numbered query separately in SQL Server Management Studio (SSMS).
*/

USE Northwind;
GO

/* =========================================================
   Q1. Rank each customer by total order value (highest = 1)
   ========================================================= */
WITH CustomerSales AS
(
    SELECT
        c.CustomerID,
        c.CompanyName,
        SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)) AS TotalOrderValue
    FROM Customers AS c
    INNER JOIN Orders AS o
        ON o.CustomerID = c.CustomerID
    INNER JOIN [Order Details] AS od
        ON od.OrderID = o.OrderID
    GROUP BY c.CustomerID, c.CompanyName
)
SELECT
    CustomerID,
    CompanyName,
    TotalOrderValue,
    RANK() OVER (ORDER BY TotalOrderValue DESC) AS CustomerRank
FROM CustomerSales
ORDER BY CustomerRank, CustomerID;
GO

/* =========================================================
   Q2. Second-highest unit price of products in each category
   DENSE_RANK returns the second distinct price.
   ========================================================= */
WITH RankedPrices AS
(
    SELECT
        c.CategoryID,
        c.CategoryName,
        p.ProductID,
        p.ProductName,
        p.UnitPrice,
        DENSE_RANK() OVER
        (
            PARTITION BY c.CategoryID
            ORDER BY p.UnitPrice DESC
        ) AS PriceRank
    FROM Categories AS c
    INNER JOIN Products AS p
        ON p.CategoryID = c.CategoryID
)
SELECT
    CategoryID,
    CategoryName,
    ProductID,
    ProductName,
    UnitPrice
FROM RankedPrices
WHERE PriceRank = 2
ORDER BY CategoryName, ProductName;
GO

/* =========================================================
   Q3. Total sales per employee and a running total
   Running total is ordered by EmployeeID.
   ========================================================= */
WITH EmployeeSales AS
(
    SELECT
        e.EmployeeID,
        e.FirstName,
        e.LastName,
        SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)) AS TotalSales
    FROM Employees AS e
    INNER JOIN Orders AS o
        ON o.EmployeeID = e.EmployeeID
    INNER JOIN [Order Details] AS od
        ON od.OrderID = o.OrderID
    GROUP BY e.EmployeeID, e.FirstName, e.LastName
)
SELECT
    EmployeeID,
    FirstName,
    LastName,
    TotalSales,
    SUM(TotalSales) OVER
    (
        ORDER BY EmployeeID
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS RunningTotalSales
FROM EmployeeSales
ORDER BY EmployeeID;
GO

/* =========================================================
   Q4. Employees whose average order value is above the
       average order value across all orders.
   ========================================================= */
WITH OrderValues AS
(
    SELECT
        o.OrderID,
        o.EmployeeID,
        SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)) AS OrderValue
    FROM Orders AS o
    INNER JOIN [Order Details] AS od
        ON od.OrderID = o.OrderID
    GROUP BY o.OrderID, o.EmployeeID
),
EmployeeAverages AS
(
    SELECT
        EmployeeID,
        AVG(OrderValue) AS EmployeeAverageOrderValue
    FROM OrderValues
    GROUP BY EmployeeID
),
OverallAverage AS
(
    SELECT AVG(OrderValue) AS OverallAverageOrderValue
    FROM OrderValues
)
SELECT
    e.EmployeeID,
    e.FirstName,
    e.LastName,
    ea.EmployeeAverageOrderValue,
    oa.OverallAverageOrderValue
FROM EmployeeAverages AS ea
INNER JOIN Employees AS e
    ON e.EmployeeID = ea.EmployeeID
CROSS JOIN OverallAverage AS oa
WHERE ea.EmployeeAverageOrderValue > oa.OverallAverageOrderValue
ORDER BY ea.EmployeeAverageOrderValue DESC;
GO

/* =========================================================
   Q5. Employee(s) who processed the most orders each year
   RANK preserves ties.
   ========================================================= */
WITH EmployeeYearOrders AS
(
    SELECT
        YEAR(o.OrderDate) AS OrderYear,
        o.EmployeeID,
        COUNT(*) AS OrdersProcessed
    FROM Orders AS o
    WHERE o.OrderDate IS NOT NULL
    GROUP BY YEAR(o.OrderDate), o.EmployeeID
),
RankedEmployees AS
(
    SELECT
        OrderYear,
        EmployeeID,
        OrdersProcessed,
        RANK() OVER
        (
            PARTITION BY OrderYear
            ORDER BY OrdersProcessed DESC
        ) AS YearRank
    FROM EmployeeYearOrders
)
SELECT
    r.OrderYear,
    e.EmployeeID,
    e.FirstName,
    e.LastName,
    r.OrdersProcessed
FROM RankedEmployees AS r
INNER JOIN Employees AS e
    ON e.EmployeeID = r.EmployeeID
WHERE r.YearRank = 1
ORDER BY r.OrderYear, e.EmployeeID;
GO

/* =========================================================
   Q6. Top 3 most expensive products in each category
   ROW_NUMBER returns at most three products per category.
   Use RANK instead if ties at position 3 should all appear.
   ========================================================= */
WITH RankedProducts AS
(
    SELECT
        c.CategoryID,
        c.CategoryName,
        p.ProductID,
        p.ProductName,
        p.UnitPrice,
        ROW_NUMBER() OVER
        (
            PARTITION BY c.CategoryID
            ORDER BY p.UnitPrice DESC, p.ProductID
        ) AS ProductPosition
    FROM Categories AS c
    INNER JOIN Products AS p
        ON p.CategoryID = c.CategoryID
)
SELECT
    CategoryID,
    CategoryName,
    ProductID,
    ProductName,
    UnitPrice,
    ProductPosition
FROM RankedProducts
WHERE ProductPosition <= 3
ORDER BY CategoryName, ProductPosition;
GO

/* =========================================================
   Q7. Rank products by total sales within each category
   ========================================================= */
WITH ProductSales AS
(
    SELECT
        c.CategoryID,
        c.CategoryName,
        p.ProductID,
        p.ProductName,
        SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)) AS TotalSales
    FROM Categories AS c
    INNER JOIN Products AS p
        ON p.CategoryID = c.CategoryID
    INNER JOIN [Order Details] AS od
        ON od.ProductID = p.ProductID
    GROUP BY
        c.CategoryID,
        c.CategoryName,
        p.ProductID,
        p.ProductName
)
SELECT
    CategoryID,
    CategoryName,
    ProductID,
    ProductName,
    TotalSales,
    RANK() OVER
    (
        PARTITION BY CategoryID
        ORDER BY TotalSales DESC
    ) AS SalesRankWithinCategory
FROM ProductSales
ORDER BY CategoryName, SalesRankWithinCategory, ProductName;
GO

/* =========================================================
   Q8. Highest order value handled by each employee and
       the corresponding order (ties are retained).
   ========================================================= */
WITH OrderValues AS
(
    SELECT
        o.EmployeeID,
        o.OrderID,
        o.OrderDate,
        SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)) AS OrderValue
    FROM Orders AS o
    INNER JOIN [Order Details] AS od
        ON od.OrderID = o.OrderID
    GROUP BY o.EmployeeID, o.OrderID, o.OrderDate
),
RankedOrders AS
(
    SELECT
        EmployeeID,
        OrderID,
        OrderDate,
        OrderValue,
        RANK() OVER
        (
            PARTITION BY EmployeeID
            ORDER BY OrderValue DESC
        ) AS OrderValueRank
    FROM OrderValues
)
SELECT
    e.EmployeeID,
    e.FirstName,
    e.LastName,
    r.OrderID,
    r.OrderDate,
    r.OrderValue
FROM RankedOrders AS r
INNER JOIN Employees AS e
    ON e.EmployeeID = r.EmployeeID
WHERE r.OrderValueRank = 1
ORDER BY e.EmployeeID, r.OrderID;
GO

/* =========================================================
   Q9. Total sales per category and percentage of all sales
   ========================================================= */
WITH CategorySales AS
(
    SELECT
        c.CategoryID,
        c.CategoryName,
        SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)) AS TotalSales
    FROM Categories AS c
    INNER JOIN Products AS p
        ON p.CategoryID = c.CategoryID
    INNER JOIN [Order Details] AS od
        ON od.ProductID = p.ProductID
    GROUP BY c.CategoryID, c.CategoryName
)
SELECT
    CategoryID,
    CategoryName,
    TotalSales,
    100.0 * TotalSales / NULLIF(SUM(TotalSales) OVER (), 0)
        AS PercentageOfTotalSales
FROM CategorySales
ORDER BY TotalSales DESC;
GO

/* =========================================================
   Q10. Customers whose total order value is above the
        average customer order value.
   Average includes all customers; customers with no orders
   have a total of zero.
   ========================================================= */
WITH CustomerSales AS
(
    SELECT
        c.CustomerID,
        c.CompanyName,
        COALESCE
        (
            SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)),
            0
        ) AS TotalOrderValue
    FROM Customers AS c
    LEFT JOIN Orders AS o
        ON o.CustomerID = c.CustomerID
    LEFT JOIN [Order Details] AS od
        ON od.OrderID = o.OrderID
    GROUP BY c.CustomerID, c.CompanyName
),
CustomerAverage AS
(
    SELECT AVG(TotalOrderValue) AS AverageCustomerOrderValue
    FROM CustomerSales
)
SELECT
    cs.CustomerID,
    cs.CompanyName,
    cs.TotalOrderValue,
    ca.AverageCustomerOrderValue
FROM CustomerSales AS cs
CROSS JOIN CustomerAverage AS ca
WHERE cs.TotalOrderValue > ca.AverageCustomerOrderValue
ORDER BY cs.TotalOrderValue DESC;
GO

/* =========================================================
   Q11. Products that have never been ordered
   ========================================================= */
SELECT
    p.ProductID,
    p.ProductName
FROM Products AS p
WHERE NOT EXISTS
(
    SELECT 1
    FROM [Order Details] AS od
    WHERE od.ProductID = p.ProductID
)
ORDER BY p.ProductID;
GO

/* =========================================================
   Q12. Total sales per employee per year
   ========================================================= */
SELECT
    e.EmployeeID,
    e.FirstName,
    e.LastName,
    YEAR(o.OrderDate) AS SalesYear,
    SUM(od.UnitPrice * od.Quantity * (1.0 - od.Discount)) AS TotalSales
FROM Employees AS e
INNER JOIN Orders AS o
    ON o.EmployeeID = e.EmployeeID
INNER JOIN [Order Details] AS od
    ON od.OrderID = o.OrderID
WHERE o.OrderDate IS NOT NULL
GROUP BY
    e.EmployeeID,
    e.FirstName,
    e.LastName,
    YEAR(o.OrderDate)
ORDER BY e.EmployeeID, SalesYear;
GO

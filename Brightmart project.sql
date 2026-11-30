--Part A — Data Cleaning
--A1.	Remove the exact duplicate rows from Sales so each SaleID appears only once. Hint: use ROW_NUMBER() OVER (PARTITION BY SaleID ORDER BY SaleID) inside a CTE, then delete the rows where that number is greater than 1.

SELECT COUNT(*) AS TotalRows
FROM Sales;
SELECT SaleID, 
COUNT(*) AS DuplicateCount
FROM Sales
GROUP BY SaleID
Having COUNT(*)>1;
WITH DuplicatesSales AS
(
SELECT *,
ROW_NUMBER()Over(PARTITION BY SaleID
Order by SaleID
)AS RowNum
FROM Sales
)
SELECT * FROM DuplicatesSales
WHERE RowNum>1;

WITH DuplicateSales AS
(
    SELECT *,
        ROW_NUMBER() OVER
        (
            PARTITION BY SaleID
            ORDER BY SaleID
        ) AS RowNum
    FROM Sales
)
DELETE FROM DuplicateSales
WHERE RowNum > 1;

SELECT COUNT(*) AS TotalRows
FROM Sales;
--A2 — SaleDate ko DATE mein convert karna
SELECT TOP 10
SaleDateText
FROM Sales;
ALTER TABLE Sales
ADD SaleDate DATE;
UPDATE Sales
SET SaleDate = CONVERT(DATE, SaleDateText, 106);
SELECT TOP 10
    SaleDateText,
    SaleDate
FROM Sales;
SELECT 
MIN(SaleDate) AS EarlierDate,
MAX(SaleDate) AS LatestDate
FROM Sales;
--A3.	Standardize PaymentMethod so only three clean values remain: Cash, Card, Mobile Wallet — trim extra spaces and fix inconsistent casing.
SELECT DISTINCT Paymentmethod
FROM Sales;
    

    UPDATE Sales
SET PaymentMethod =
    CASE
        WHEN UPPER(TRIM(PaymentMethod)) = 'CASH'
            THEN 'Cash'

        WHEN UPPER(TRIM(PaymentMethod)) = 'CARD'
            THEN 'Card'

        WHEN UPPER(TRIM(PaymentMethod)) = 'MOBILE WALLET'
            THEN 'Mobile Wallet'

        ELSE TRIM(PaymentMethod)
    END;
    SELECT DISTINCT PaymentMethod
    FROM Sales;
   -- A4.	Fill the NULL UnitCost values in Products with the average UnitCost of that product's own Category (use a subquery, not a single global average).
   SELECT * FROM  Products
   WHERE UnitCost IS NULL;
   SELECT Category,
   AVG(UnitCost ) AS AverageUnitCost
   FROM Products
   GROUP BY Category;
   UPDATE Products
   SET UnitCost=
   (
       SELECT AVG(P2.UnitCost) 
       FROM Products AS P2
       WHERE P2.Category=Products.Category
   )
   WHERE UnitCost IS NULL;
   SELECT *
FROM Products
WHERE UnitCost IS NULL;
--A5.	Fill the NULL Role values in Employees with the text 'Unspecified'.

SELECT * FROM Employees
WHERE Role IS NULL;
UPDATE Employees
SET Role= 'Unspecified'
WHERE Role IS NULL;
SELECT *
FROM Employees
WHERE Role IS NULL;
--A6.	Standardize EmployeeName in Employees so every name is in the same case (your choice — just be consistent).
SELECT EmployeeName,EmployeeID
FROM Employees;
UPDATE Employees
SET EmployeeName =
    UPPER(LEFT(EmployeeName, 1)) +
    LOWER(SUBSTRING(EmployeeName, 2, CHARINDEX(' ', EmployeeName) - 1)) +
    ' ' +
    UPPER(SUBSTRING(EmployeeName, CHARINDEX(' ', EmployeeName) + 1, 1)) +
    LOWER(SUBSTRING(EmployeeName, CHARINDEX(' ', EmployeeName) + 2, LEN(EmployeeName)));
    SELECT EmployeeID, EmployeeName
FROM Employees;

--Part B — Joins
--B1.	Write a query that lists every sale together with its Store name, Employee name, Product name, and Category (use your cleaned SaleDate).
SELECT
    Sales.SaleID,
    Sales.SaleDate,
    Stores.StoreName,
    Employees.EmployeeName,
    Products.ProductName,
    Products.Category,
    Sales.Quantity,
    Sales.TotalAmount
FROM Sales
INNER JOIN Stores
    ON Sales.StoreID = Stores.StoreID

INNER JOIN Employees
    ON Sales.EmployeeID = Employees.EmployeeID

INNER JOIN Products
    ON Sales.ProductID = Products.ProductID;
    --B2.	Write a query that shows total revenue by Region and by Store within it.
    SELECT 
         Stores.Region,
         Stores.StoreName,
         SUM(Sales.TotalAmount) AS TotalRevenue
    FROM Stores
    INNER JOIN Sales
        ON Stores.StoreID=Sales.StoreID
    GROUP BY 
          Stores.Region,
          Stores.StoreName
    ORDER BY TotalRevenue DESC;
   -- B3.	Write a query that lists employees who have never made a single sale (hint: LEFT JOIN from Employees to Sales, then filter where the Sales side is NULL).

   SELECT
        Employees.EmployeeID,
        Employees.EmployeeName,
        Employees.Role,
        Employees.StoreID,
        'No Sale' AS SalesStatus
FROM Employees
LEFT JOIN Sales
ON Employees.EmployeeID= Sales.EmployeeID
WHERE Sales.EmployeeID IS NULL;
--Part C — CTEs
--C1.	Write a CTE called StoreRevenue that computes total revenue per store. Then, in an outer query against that CTE, show only the stores whose revenue is above the average revenue across all stores.
WITH StoreRevenue AS 
(
  SELECT 
     Stores.StoreID,
     Stores.StoreName,
     SUM (Sales.TotalAmount) AS TotalRevenue
 FROM Stores
 INNER JOIN Sales
            ON Stores.StoreID=Sales.StoreID
GROUP BY 
     Stores.StoreID,
     Stores.StoreName
)
SELECT *
FROM StoreRevenue
WHERE TotalRevenue >
(
    SELECT AVG(TotalRevenue)
    FROM StoreRevenue
)
ORDER BY TotalRevenue DESC;

--C2.	Write a CTE that computes total revenue by month. Then, in an outer query against that CTE, find the single month with the highest revenue.


WITH MonthlyRevenue AS
(
    SELECT
        MONTH(SaleDate) AS SaleMonth,
        SUM(TotalAmount) AS TotalRevenue
    FROM Sales
    GROUP BY MONTH(SaleDate)
)

SELECT TOP 1
    SaleMonth,
    TotalRevenue
FROM MonthlyRevenue
ORDER BY TotalRevenue DESC;
--Part D — Window Functions
--D1.	Using a CTE that totals revenue per employee, rank employees within their own store by revenue, highest first, using RANK() OVER (PARTITION BY StoreID ORDER BY TotalRevenue DESC).
WITH EmployeeRevenue AS
(
    SELECT
        Employees.EmployeeID,
        Employees.EmployeeName,
        Employees.StoreID,
        SUM(Sales.TotalAmount) AS TotalRevenue
    FROM Employees
    INNER JOIN Sales
        ON Employees.EmployeeID = Sales.EmployeeID
    WHERE Employees.StoreID =
    (
        SELECT StoreID
        FROM Stores
        WHERE StoreName = 'Multan - Cantt Branch'
    )
    GROUP BY
        Employees.EmployeeID,
        Employees.EmployeeName,
        Employees.StoreID
)

SELECT
    EmployeeID,
    EmployeeName,
    StoreID,
    TotalRevenue,
    RANK() OVER
    (
        ORDER BY TotalRevenue DESC
    ) AS EmployeeRank
FROM EmployeeRevenue
ORDER BY EmployeeRank;
     -- D2.	Write a query that shows a running total of daily revenue per store, using SUM(...) OVER (PARTITION BY StoreID ORDER BY SaleDate ROWS UNBOUNDED PRECEDING).  
     WITH DailyRevenue AS 
     ( 
         SELECT
        StoreID,
        SaleDate,
        SUM(TotalAmount) AS DailyRevenue
    FROM Sales
    GROUP BY
        StoreID,
        SaleDate
)
  SELECT
    StoreID,
    SaleDate,
    DailyRevenue,
    SUM(DailyRevenue) OVER(PARTITION BY StoreID ORDER BY SaleDate ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW ) AS RunningTotal
      FROM DailyRevenue
      ORDER BY
    StoreID,
    SaleDate;

--  D3.	Write a query that shows month-over-month revenue growth % per store, using LAG() to pull the previous month's revenue into the same row.
WITH MonthlyRevenue AS 
(
   SELECT 
          StoreID,
          YEAR(SaleDate) AS SaleYear,
          MONTH(SaleDate) AS SaleMonth,
          SUM(TotalAmount) AS TotalRevenue
  FROM Sales
  GROUP BY
         StoreID,
          YEAR(SaleDate) ,
          MONTH(SaleDate) 
  )
  SELECT *
FROM MonthlyRevenue
ORDER BY StoreID, SaleYear, SaleMonth;


WITH MonthlyRevenue AS
(
    SELECT
        StoreID,
        YEAR(SaleDate) AS SaleYear,
        MONTH(SaleDate) AS SaleMonth,
        SUM(TotalAmount) AS TotalRevenue
    FROM Sales
    GROUP BY
        StoreID,
        YEAR(SaleDate),
        MONTH(SaleDate)
),
PreviousRevenue AS
(
    SELECT
        StoreID,
        SaleYear,
        SaleMonth,
        TotalRevenue,
        LAG(TotalRevenue) OVER
        (
            PARTITION BY StoreID
            ORDER BY SaleYear, SaleMonth
        ) AS PreviousMonthRevenue
    FROM MonthlyRevenue
)
SELECT *
FROM PreviousRevenue
ORDER BY StoreID, SaleYear, SaleMonth;

WITH MonthlyRevenue AS
(
    SELECT
        StoreID,
        YEAR(SaleDate) AS SaleYear,
        MONTH(SaleDate) AS SaleMonth,
        SUM(TotalAmount) AS TotalRevenue
    FROM Sales
    GROUP BY
        StoreID,
        YEAR(SaleDate),
        MONTH(SaleDate)
),
PreviousRevenue AS
(
    SELECT
        StoreID,
        SaleYear,
        SaleMonth,
        TotalRevenue,
        LAG(TotalRevenue) OVER
        (
            PARTITION BY StoreID
            ORDER BY SaleYear, SaleMonth
        ) AS PreviousMonthRevenue
    FROM MonthlyRevenue
)
SELECT
    StoreID,
    SaleYear,
    SaleMonth,
    TotalRevenue,
    PreviousMonthRevenue,
    ROUND(
        (TotalRevenue - PreviousMonthRevenue) * 100.0
        / NULLIF(PreviousMonthRevenue, 0),
        2
    ) AS GrowthPercentage
FROM PreviousRevenue
ORDER BY StoreID, SaleYear, SaleMonth;
--D4.	Write a query that shows a 3-month moving average of revenue per store, using AVG(...) OVER (... ROWS BETWEEN 2 PRECEDING AND CURRENT ROW).

WITH MonthlyRevenue AS
(
    SELECT
        StoreID,
        YEAR(SaleDate) AS SaleYear,
        MONTH(SaleDate) AS SaleMonth,
        SUM(TotalAmount) AS TotalRevenue
    FROM Sales
    GROUP BY
        StoreID,
        YEAR(SaleDate),
        MONTH(SaleDate)
)
SELECT *
FROM MonthlyRevenue
ORDER BY StoreID, SaleYear, SaleMonth;

WITH MonthlyRevenue AS
(
    SELECT
        StoreID,
        YEAR(SaleDate) AS SaleYear,
        MONTH(SaleDate) AS SaleMonth,
        SUM(TotalAmount) AS TotalRevenue
    FROM Sales
    GROUP BY
        StoreID,
        YEAR(SaleDate),
        MONTH(SaleDate)
)
SELECT
    StoreID,
    SaleYear,
    SaleMonth,
    TotalRevenue,
    AVG(TotalRevenue) OVER
    (
        PARTITION BY StoreID
        ORDER BY SaleYear, SaleMonth
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS MovingAverage3Months
FROM MonthlyRevenue
ORDER BY StoreID, SaleYear, SaleMonth;
--D5.	Write a query that finds the top 3 best-selling products (by total quantity sold) within each Category, using ROW_NUMBER() OVER (PARTITION BY Category ORDER BY TotalQty DESC) inside a CTE, then filtering where that number is 3 or less.
WITH ProductSales AS
(
    SELECT
        Products.Category,
        Products.ProductID,
        Products.ProductName,
        SUM(Sales.Quantity) AS TotalQty
    FROM Products
    INNER JOIN Sales
        ON Products.ProductID = Sales.ProductID
    GROUP BY
        Products.Category,
        Products.ProductID,
        Products.ProductName
)
SELECT *
FROM ProductSales
ORDER BY Category, TotalQty DESC;
         
WITH ProductSales AS
(
    SELECT
        Products.Category,
        Products.ProductID,
        Products.ProductName,
        SUM(Sales.Quantity) AS TotalQty
    FROM Products
    INNER JOIN Sales
        ON Products.ProductID = Sales.ProductID
    GROUP BY
        Products.Category,
        Products.ProductID,
        Products.ProductName
),
ProductRanking AS
(
    SELECT
        Category,
        ProductID,
        ProductName,
        TotalQty,
        ROW_NUMBER() OVER
        (
            PARTITION BY Category
            ORDER BY TotalQty DESC
        ) AS ProductRank
    FROM ProductSales
)
SELECT *
FROM ProductRanking
WHERE ProductRank <= 3
ORDER BY Category, ProductRank;

--Part E: Final Validation
SELECT COUNT(*) AS TotalSalesRows
FROM Sales;
--E2: Earliest aur Latest Sale Date
SELECT
    MIN(SaleDate) AS EarliestSaleDate,
    MAX(SaleDate) AS LatestSaleDate
FROM Sales;
--E3: Employees mein NULL Role check karna
SELECT COUNT(*) AS NullRoleCount
FROM Employees
WHERE Role IS NULL;
--E4: Products mein NULL UnitCost check karna
SELECT COUNT(*) AS NullUnitCostCount
FROM Products
WHERE UnitCost IS NULL;
--E5: Payment Methods verify karna
SELECT DISTINCT PaymentMethod
FROM Sales
ORDER BY PaymentMethod;
--E6: Total Net Revenue verify karna
SELECT
    SUM(TotalAmount) AS TotalNetRevenue
FROM Sales;
--E7: Highest Revenue Store Verify Karna
SELECT TOP 1
    Stores.StoreName,
    SUM(Sales.TotalAmount) AS TotalRevenue
FROM Stores
INNER JOIN Sales
    ON Stores.StoreID = Sales.StoreID
GROUP BY Stores.StoreName
ORDER BY TotalRevenue DESC;
--E8: Multan - Cantt Branch ka Top Employee
SELECT TOP 1
    Employees.EmployeeName,
    Stores.StoreName,
    SUM(Sales.TotalAmount) AS TotalRevenue
FROM Employees
INNER JOIN Sales
    ON Employees.EmployeeID = Sales.EmployeeID
INNER JOIN Stores
    ON Employees.StoreID = Stores.StoreID
WHERE Stores.StoreName = 'Multan - Cantt Branch'
GROUP BY
    Employees.EmployeeName,
    Stores.StoreName
ORDER BY TotalRevenue DESC;
--E9: Highest Month-over-Month Revenue Growth
WITH MonthlyRevenue AS
(
    SELECT
        MONTH(SaleDate) AS SaleMonth,
        SUM(TotalAmount) AS TotalRevenue
    FROM Sales
    GROUP BY MONTH(SaleDate)
),
PreviousRevenue AS
(
    SELECT
        SaleMonth,
        TotalRevenue,
        LAG(TotalRevenue) OVER
        (
            ORDER BY SaleMonth
        ) AS PreviousMonthRevenue
    FROM MonthlyRevenue
),
MonthlyGrowth AS
(
    SELECT
        SaleMonth,
        ROUND(
            (TotalRevenue - PreviousMonthRevenue) * 100.0
            / NULLIF(PreviousMonthRevenue, 0),
            2
        ) AS GrowthPercentage
    FROM PreviousRevenue
)
SELECT TOP 1 *
FROM MonthlyGrowth
ORDER BY GrowthPercentage DESC;
--E10: Top 3 Grocery Products by Quantity
WITH GrocerySales AS
(
    SELECT
        Products.ProductID,
        Products.ProductName,
        SUM(Sales.Quantity) AS TotalQty
    FROM Products
    INNER JOIN Sales
        ON Products.ProductID = Sales.ProductID
    WHERE Products.Category = 'Grocery'
    GROUP BY
        Products.ProductID,
        Products.ProductName
),
ProductRanking AS
(
    SELECT
        ProductID,
        ProductName,
        TotalQty,
        ROW_NUMBER() OVER
        (
            ORDER BY TotalQty DESC
        ) AS ProductRank
    FROM GrocerySales
)
SELECT *
FROM ProductRanking
WHERE ProductRank <= 3
ORDER BY ProductRank;
--E11: Employees Who Never Made a Sale
SELECT
    Employees.EmployeeID,
    Employees.EmployeeName,
    Employees.Role
FROM Employees
LEFT JOIN Sales
    ON Employees.EmployeeID = Sales.EmployeeID
WHERE Sales.EmployeeID IS NULL;
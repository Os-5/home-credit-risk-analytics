WITH FactStats AS (
     SELECT 
        COUNT(*) AS TotalRows,
        SUM(CASE WHEN CustomerKey IS NULL OR CustomerKey = -1 THEN 1 ELSE 0 END) AS Missing_CustomerKey,
        SUM(CASE WHEN LoanProfileKey IS NULL OR LoanProfileKey = -1 THEN 1 ELSE 0 END) AS Missing_LoanProfileKey,
        SUM(CASE WHEN OrganizationKey IS NULL OR OrganizationKey = -1 THEN 1 ELSE 0 END) AS Missing_OrganizationKey,
        SUM(CASE WHEN LoanAmount IS NULL THEN 1 ELSE 0 END) AS Null_LoanAmount,
        SUM(CASE WHEN PaymentDifficultyFlag IS NULL THEN 1 ELSE 0 END) AS Null_PaymentFlag
    FROM [warehouse].[Fact_LoanApplications]
)
SELECT 
    TotalRows,
    Missing_CustomerKey,
    CAST(Missing_CustomerKey * 100.0 / NULLIF(TotalRows, 0) AS DECIMAL(5,2)) AS Pct_Missing_CustomerKey,
    Missing_LoanProfileKey,
    CAST(Missing_LoanProfileKey * 100.0 / NULLIF(TotalRows, 0) AS DECIMAL(5,2)) AS Pct_Missing_LoanProfileKey,
    Missing_OrganizationKey,
    CAST(Missing_OrganizationKey * 100.0 / NULLIF(TotalRows, 0) AS DECIMAL(5,2)) AS Pct_Missing_OrganizationKey,
    Null_LoanAmount,
    Null_PaymentFlag
FROM FactStats;




SELECT 
    COUNT(*) AS TotalCustomers,
    SUM(CASE WHEN AgeGroup IS NULL OR AgeGroup = 'Unknown' THEN 1 ELSE 0 END) AS Unknown_AgeGroup,
    SUM(CASE WHEN EducationLevel IS NULL OR EducationLevel = 'Unknown' THEN 1 ELSE 0 END) AS Unknown_Education,
    SUM(CASE WHEN CustomerKey = -1 THEN 1 ELSE 0 END) AS Unassigned_Member_Rows
FROM [warehouse].[Dim_Customer];





WITH LoanStats AS (
    SELECT 
        CAST(MIN(LoanAmount) AS DECIMAL(18,2)) AS Min_LoanAmount,
        CAST(MAX(LoanAmount) AS DECIMAL(18,2)) AS Max_LoanAmount,
        CAST(AVG(CAST(LoanAmount AS FLOAT)) AS DECIMAL(18,2)) AS Avg_LoanAmount
    FROM [warehouse].[Fact_LoanApplications]
    WHERE LoanAmount IS NOT NULL AND LoanAmount > 0
)
SELECT 
    s.Min_LoanAmount,
    s.Max_LoanAmount,
    s.Avg_LoanAmount,
    COUNT(f.LoanAmount) AS High_Outlier_Count,
    CAST(COUNT(f.LoanAmount) * 100.0 / NULLIF((SELECT COUNT(*) FROM [warehouse].[Fact_LoanApplications] WHERE LoanAmount IS NOT NULL), 0) AS DECIMAL(5,2)) AS Pct_High_Outliers
FROM LoanStats s
CROSS JOIN [warehouse].[Fact_LoanApplications] f
WHERE f.LoanAmount > s.Avg_LoanAmount * 3
GROUP BY 
    s.Min_LoanAmount, 
    s.Max_LoanAmount, 
    s.Avg_LoanAmount;
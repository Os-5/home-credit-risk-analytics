--6.Loan Distribution and Default Rate by Age Group and Education Level--

SELECT 
    c.AgeGroup,
    c.EducationLevel,
    COUNT(f.ApplicationID) AS TotalApplicants,
    ROUND(AVG(f.LoanAmount), 2) AS AvgLoanAmount,
    SUM(f.PaymentDifficultyFlag) AS DefaultCount,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Customer] c 
    ON f.CustomerKey = c.CustomerKey
WHERE f.CustomerKey <> -1
GROUP BY c.AgeGroup, c.EducationLevel, c.AgeGroupSort
ORDER BY c.AgeGroupSort, TotalApplicants DESC;




--7.Impact of Housing Type and Asset Ownership on Loan Amount--

SELECT 
    h.HousingType,
    h.OwnsCar,
    h.OwnsRealty,
    COUNT(f.ApplicationID) AS TotalClients,
    ROUND(AVG(f.IncomeAmount), 2) AS AvgIncome,
    ROUND(AVG(f.LoanAmount), 2) AS AvgLoanAmount,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Household] h 
    ON f.HouseholdKey = h.HouseholdKey
WHERE f.HouseholdKey <> -1
GROUP BY h.HousingType, h.OwnsCar, h.OwnsRealty
ORDER BY TotalClients DESC;




--8.High-Income Clients Analysis by Occupation and Experience --

SELECT 
    e.OccupationType,
    e.EmploymentTenureBand,
    COUNT(f.ApplicationID) AS TotalLoans,
    ROUND(AVG(f.LoanAmount), 2) AS AvgLoanAmount
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Employment] e 
    ON f.EmploymentKey = e.EmploymentKey
WHERE f.EmploymentKey <> -1
  AND e.OccupationType <> 'Unassigned'
  AND f.IncomeAmount > (
      SELECT AVG(IncomeAmount) 
      FROM [warehouse].[Fact_LoanApplications] 
      WHERE PaymentDifficultyFlag = 0
  )
GROUP BY e.OccupationType, e.EmploymentTenureBand, e.EmploymentTenureSort
ORDER BY e.OccupationType, e.EmploymentTenureSort;





--9.Family Status and Number of Children Impact on Monthly Installments--

SELECT 
    c.FamilyStatus,
    c.ChildrenBand,
    lp.ContractType,
    COUNT(f.ApplicationID) AS TotalLoans,
    ROUND(AVG(f.AnnuityAmount), 2) AS AvgMonthlyInstallment,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Customer] c 
    ON f.CustomerKey = c.CustomerKey
INNER JOIN [warehouse].[Dim_LoanProfile] lp 
    ON f.LoanProfileKey = lp.LoanProfileKey
WHERE f.CustomerKey <> -1 
  AND f.LoanProfileKey <> -1
GROUP BY c.FamilyStatus, c.ChildrenBand, c.ChildrenBandSort, lp.ContractType
ORDER BY c.FamilyStatus, c.ChildrenBandSort;




--10.Top 10 Occupations by Total Loan Volume--

WITH OccupationLoans AS (
    SELECT 
        e.IncomeSource,
        e.OccupationType,
        COUNT(f.ApplicationID) AS LoanCount,
        SUM(f.LoanAmount) AS TotalLoanVolume,
        ROUND(AVG(CAST(f.PaymentDifficultyFlag AS FLOAT)) * 100, 2) AS DefaultRatePct
    FROM [warehouse].[Fact_LoanApplications] f
    INNER JOIN [warehouse].[Dim_Employment] e 
        ON f.EmploymentKey = e.EmploymentKey
    WHERE f.EmploymentKey <> -1 
      AND e.OccupationType <> 'Unassigned'
    GROUP BY e.IncomeSource, e.OccupationType
)
SELECT TOP 10
    IncomeSource,
    OccupationType,
    LoanCount,
    ROUND(TotalLoanVolume, 2) AS TotalLoanVolume,
    DefaultRatePct
FROM OccupationLoans
ORDER BY TotalLoanVolume DESC;

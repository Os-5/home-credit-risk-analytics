--1.Defalut Rate by Loan Contract Type and income Band--

SELECT 
    lp.ContractType,
    lp.IncomeBand,
    COUNT(f.ApplicationID) AS TotalLoans,
    SUM(f.PaymentDifficultyFlag) AS DefaultCount,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_LoanProfile] lp 
    ON f.LoanProfileKey = lp.LoanProfileKey
WHERE f.LoanProfileKey <> -1
GROUP BY lp.ContractType, lp.IncomeBand
ORDER BY DefaultRatePct DESC;



--2.Impact of Credit History and Past Refusals on Current Defalut--

SELECT 
    rh.BureauHistoryGroup,
    rh.PreviousRefusalGroup,
    COUNT(f.ApplicationID) AS TotalLoans,
    SUM(f.PaymentDifficultyFlag) AS Defaulters,
    ROUND(AVG(f.LoanAmount), 2) AS AvgLoanAmount
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_RiskAndHistory] rh 
    ON f.RiskHistoryKey = rh.RiskHistoryKey
WHERE f.RiskHistoryKey <> -1
GROUP BY rh.BureauHistoryGroup, rh.PreviousRefusalGroup
HAVING COUNT(f.ApplicationID) > 50
ORDER BY Defaulters DESC;



--3.Customer Risk Classification Based on External Score--

WITH CustomerScores AS (
    SELECT 
        ApplicationID,
        PaymentDifficultyFlag,
        LoanAmount,
        ExtSource2
    FROM [warehouse].[Fact_LoanApplications]
)
SELECT 
    CASE 
        WHEN ExtSource2 IS NULL THEN 'No Score'
        WHEN ExtSource2 < 0.3 THEN 'High Risk'
        WHEN ExtSource2 <= 0.6 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS RiskLevel,
    COUNT(ApplicationID) AS TotalCustomers,
    SUM(PaymentDifficultyFlag) AS DefaultCount,
    ROUND(AVG(LoanAmount), 2) AS AvgLoanAmount
FROM CustomerScores
GROUP BY 
    CASE 
        WHEN ExtSource2 IS NULL THEN 'No Score'
        WHEN ExtSource2 < 0.3 THEN 'High Risk'
        WHEN ExtSource2 <= 0.6 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END
ORDER BY DefaultCount DESC;





--4.High Value Loans Defaulat Analysis By Organization Sector --

SELECT 
    o.OrganizationSector,
    COUNT(f.ApplicationID) AS HighValueLoans,
    SUM(f.PaymentDifficultyFlag) AS DefaultCases,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Organization] o 
    ON f.OrganizationKey = o.OrganizationKey
WHERE f.OrganizationKey <> -1
  AND f.LoanAmount > (SELECT AVG(LoanAmount) FROM [warehouse].[Fact_LoanApplications])
GROUP BY o.OrganizationSector
ORDER BY DefaultRatePct DESC;





--5.Payment Burden Comparison: Defaulter VS Non-Defaulter--

WITH ClientStatusCTE AS (
    SELECT 
        ApplicationID,
        CASE 
            WHEN PaymentDifficultyFlag = 1 THEN 'Defaulter'
            ELSE 'Non-Defaulter'
        END AS ClientStatus,
        AnnuityToIncomeRatio,
        BureauDebtToCreditRatio
    FROM [warehouse].[Fact_LoanApplications]
    WHERE IncomeAmount > 0
)
SELECT 
    ClientStatus,
    COUNT(ApplicationID) AS TotalClients,
    ROUND(AVG(AnnuityToIncomeRatio) * 100, 2) AS AvgAnnuityToIncomePct,
    ROUND(AVG(BureauDebtToCreditRatio) * 100, 2) AS AvgDebtToCreditPct
FROM ClientStatusCTE
GROUP BY ClientStatus;
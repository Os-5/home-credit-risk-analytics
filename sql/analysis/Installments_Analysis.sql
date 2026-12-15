--11.Impact of Historical Installment Delays on Current Default Rate--

SELECT 
    rh.InstallmentLateGroup,
    rh.InstallmentSevereLateGroup,
    COUNT(f.ApplicationID) AS TotalClients,
    SUM(f.PaymentDifficultyFlag) AS CurrentDefaulters,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_RiskAndHistory] rh 
    ON f.RiskHistoryKey = rh.RiskHistoryKey
WHERE f.RiskHistoryKey <> -1
GROUP BY rh.InstallmentLateGroup, rh.InstallmentLateSort, rh.InstallmentSevereLateGroup
ORDER BY rh.InstallmentLateSort;





--12.Installment Payment Timing Analysis: Early, On-Time, vs. Late --

SELECT 
    CASE 
        WHEN ([DAYS_LAST_PAYMENT] - [DAYS_INSTALMENT]) > 0 THEN 'Late Payment'
        WHEN ([DAYS_LAST_PAYMENT] - [DAYS_INSTALMENT]) = 0 THEN 'On Time'
        ELSE 'Early Payment'
    END AS PaymentTiming,
    COUNT(*) AS TotalInstallments,
    ROUND(AVG(CAST([DAYS_LAST_PAYMENT] - [DAYS_INSTALMENT] AS FLOAT)), 1) AS AvgDaysDiff,
    ROUND(SUM([AMT_INSTALMENT] - ISNULL([AMT_PAID], 0)), 2) AS UnpaidDifference
FROM [analytics].[installment_level]
WHERE [DAYS_LAST_PAYMENT] IS NOT NULL
GROUP BY 
    CASE 
        WHEN ([DAYS_LAST_PAYMENT] - [DAYS_INSTALMENT]) > 0 THEN 'Late Payment'
        WHEN ([DAYS_LAST_PAYMENT] - [DAYS_INSTALMENT]) = 0 THEN 'On Time'
        ELSE 'Early Payment'
    END;





 --13.Installment Behavior Comparison: Defaulters vs. Non-Defaulters--

 SELECT 
    CASE 
        WHEN PaymentDifficultyFlag = 1 THEN 'Defaulter' 
        ELSE 'Non-Defaulter' 
    END AS LoanStatus,
    COUNT(ApplicationID) AS TotalLoans,
    ROUND(AVG(CAST(InstallmentCount AS FLOAT)), 1) AS AvgTotalInstallments,
    ROUND(AVG(CAST(InstallmentLateCount AS FLOAT)), 1) AS AvgLateInstallments,
    ROUND(AVG(CAST(InstallmentUnderpaidCount AS FLOAT)), 1) AS AvgUnderpaidInstallments,
    ROUND(AVG(InstallmentAvgDaysLate), 2) AS AvgDaysLate
FROM [warehouse].[Fact_LoanApplications]
WHERE InstallmentCount > 0
GROUP BY PaymentDifficultyFlag;






--14.Clients with Repeated Underpaid Installments--

WITH UnderpaidClients AS (
    SELECT 
        [SK_ID_CURR],
        COUNT(*) AS UnderpaidCount,
        SUM([AMT_INSTALMENT] - ISNULL([AMT_PAID], 0)) AS TotalShortage
    FROM [analytics].[installment_level]
    WHERE [AMT_PAID] < [AMT_INSTALMENT]
    GROUP BY [SK_ID_CURR]
    HAVING COUNT(*) >= 3
)
SELECT TOP 50
    u.[SK_ID_CURR] AS ApplicationID,
    u.UnderpaidCount,
    ROUND(u.TotalShortage, 2) AS TotalShortageAmount,
    f.LoanAmount,
    f.PaymentDifficultyFlag
FROM UnderpaidClients u
INNER JOIN [warehouse].[Fact_LoanApplications] f 
    ON u.[SK_ID_CURR] = f.ApplicationID
ORDER BY u.TotalShortage DESC;






--15.Regional Credit Performance and Historical Late Rates--

SELECT 
    h.RegionRating,
    COUNT(f.ApplicationID) AS TotalLoans,
    ROUND(SUM(f.LoanAmount) / 1000000.0, 2) AS TotalLoansInMillions,
    ROUND(AVG(f.InstallmentLateRate) * 100, 2) AS AvgHistoricalLatePct,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS CurrentDefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Household] h 
    ON f.HouseholdKey = h.HouseholdKey
WHERE f.HouseholdKey <> -1
GROUP BY h.RegionRating
ORDER BY h.RegionRating;
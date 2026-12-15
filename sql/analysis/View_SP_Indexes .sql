-- 1. View لملخص المخاطر حسب القطاعات الوظيفية 

CREATE VIEW [warehouse].[vw_SectorRiskSummary] AS
SELECT 
    o.OrganizationSector,
    COUNT(f.ApplicationID) AS TotalLoans,
    SUM(f.PaymentDifficultyFlag) AS TotalDefaulters,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct,
    ROUND(AVG(f.LoanAmount), 2) AS AvgLoanAmount
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Organization] o ON f.OrganizationKey = o.OrganizationKey
WHERE f.OrganizationKey <> -1
GROUP BY o.OrganizationSector;
GO



-- 2. View لملخص سلوك العملاء حسب الفئة العمرية
CREATE VIEW [warehouse].[vw_CustomerAgeRiskSummary] AS
SELECT 
    c.AgeGroup,
    c.EducationLevel,
    COUNT(f.ApplicationID) AS TotalApplicants,
    SUM(f.PaymentDifficultyFlag) AS DefaultCount,
    ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / COUNT(f.ApplicationID), 2) AS DefaultRatePct
FROM [warehouse].[Fact_LoanApplications] f
INNER JOIN [warehouse].[Dim_Customer] c ON f.CustomerKey = c.CustomerKey
WHERE f.CustomerKey <> -1
GROUP BY c.AgeGroup, c.EducationLevel, c.AgeGroupSort;
GO


SELECT * FROM [warehouse].[vw_SectorRiskSummary];
SELECT * FROM [warehouse].[vw_CustomerAgeRiskSummary];


--Stored Procedure--

CREATE PROCEDURE [warehouse].[sp_GetLoanSummaryByType]
    @ContractType VARCHAR(50)
AS
BEGIN
    SELECT 
        lp.ContractType,
        lp.IncomeBand,
        COUNT(f.ApplicationID) AS TotalLoans,
        SUM(f.PaymentDifficultyFlag) AS TotalDefaults,
        ROUND(SUM(f.PaymentDifficultyFlag) * 100.0 / NULLIF(COUNT(f.ApplicationID), 0), 2) AS DefaultRatePct,
        ROUND(AVG(f.LoanAmount), 2) AS AvgLoanAmount
    FROM [warehouse].[Fact_LoanApplications] f
    INNER JOIN [warehouse].[Dim_LoanProfile] lp ON f.LoanProfileKey = lp.LoanProfileKey
    WHERE lp.ContractType = @ContractType
      AND f.LoanProfileKey <> -1
    GROUP BY lp.ContractType, lp.IncomeBand;
END;
GO


EXEC [warehouse].[sp_GetLoanSummaryByType] @ContractType = 'Cash loans';



--Performance Indexes--

CREATE NONCLUSTERED INDEX IX_Fact_CustomerKey ON [warehouse].[Fact_LoanApplications](CustomerKey);
CREATE NONCLUSTERED INDEX IX_Fact_LoanProfileKey ON [warehouse].[Fact_LoanApplications](LoanProfileKey);
CREATE NONCLUSTERED INDEX IX_Fact_RiskHistoryKey ON [warehouse].[Fact_LoanApplications](RiskHistoryKey);
CREATE NONCLUSTERED INDEX IX_Fact_PaymentFlag ON [warehouse].[Fact_LoanApplications](PaymentDifficultyFlag);

EXEC sp_helpindex '[warehouse].[Fact_LoanApplications]';
USE BancoDB;
GO

IF OBJECT_ID('contabilidad.vw_BalanceGeneral') IS NOT NULL
    DROP VIEW contabilidad.vw_BalanceGeneral;
GO

CREATE VIEW contabilidad.vw_BalanceGeneral
AS
SELECT 
    CASE 
        WHEN LEFT(c.Codigo,1) = '1' THEN 'ACTIVO'
        WHEN LEFT(c.Codigo,1) = '2' THEN 'PASIVO'
        WHEN LEFT(c.Codigo,1) = '3' THEN 'PATRIMONIO'
        WHEN LEFT(c.Codigo,1) = '4' THEN 'INGRESOS'
        WHEN LEFT(c.Codigo,1) = '5' THEN 'GASTOS'
        ELSE 'OTROS'
    END AS Categoria,
    c.Codigo AS CodigoCuenta,
    c.Nombre AS NombreCuenta,
    SUM(ISNULL(l.Debito,0)) AS TotalDebito,
    SUM(ISNULL(l.Credito,0)) AS TotalCredito,
    SUM(ISNULL(l.Debito,0)) - SUM(ISNULL(l.Credito,0)) AS Saldo,
    COUNT(DISTINCT a.DiarioEntryId) AS NumAsientos
FROM contabilidad.LineaAsiento l
JOIN contabilidad.Asiento a ON a.DiarioEntryId = l.DiarioEntryId
JOIN contabilidad.CuentaContable c ON c.GLCuentaId = l.GLCuentaId
GROUP BY 
    CASE 
        WHEN LEFT(c.Codigo,1) = '1' THEN 'ACTIVO'
        WHEN LEFT(c.Codigo,1) = '2' THEN 'PASIVO'
        WHEN LEFT(c.Codigo,1) = '3' THEN 'PATRIMONIO'
        WHEN LEFT(c.Codigo,1) = '4' THEN 'INGRESOS'
        WHEN LEFT(c.Codigo,1) = '5' THEN 'GASTOS'
        ELSE 'OTROS'
    END,
    c.Codigo, c.Nombre;
GO
SELECT * FROM contabilidad.vw_BalanceGeneral;

USE BancoDB;
GO

IF OBJECT_ID('prestamos.vw_PrestamosResumen') IS NOT NULL
    DROP VIEW prestamos.vw_PrestamosResumen;
GO

CREATE VIEW prestamos.vw_PrestamosResumen
AS
SELECT
    c.ClienteId,
    ISNULL(pers.Nombres + ' ' + pers.Apellidos, org.RazonSocial) AS NombreCliente,
    cp.LoanCuentaId,
    cta.NumeroCuenta AS NumeroCuentaVinculada,
    cp.MontoPrincipal AS MontoDesembolsado,
    cp.TasaInteres,
    cp.FechaDesembolso,
    cp.FechaVencimiento,
    DATEDIFF(DAY, cp.FechaVencimiento, GETDATE()) AS DiasMora,
    ISNULL(SUM(pg.Monto), 0) AS TotalPagado,
    cp.MontoPrincipal - ISNULL(SUM(pg.Monto), 0) AS SaldoPendiente,
    COUNT(DISTINCT cr.AmortizationScheduleId) AS CuotasTotales,
    SUM(CASE WHEN cr.MontoPagado > 0 THEN 1 ELSE 0 END) AS CuotasPagadas,
    CASE 
        WHEN DATEDIFF(DAY, cp.FechaVencimiento, GETDATE()) <= 0 THEN 'AL DÍA'
        WHEN DATEDIFF(DAY, cp.FechaVencimiento, GETDATE()) BETWEEN 1 AND 30 THEN 'MORA LEVE'
        WHEN DATEDIFF(DAY, cp.FechaVencimiento, GETDATE()) BETWEEN 31 AND 60 THEN 'MORA MEDIA'
        ELSE 'MORA SEVERA'
    END AS EstadoMora,
    CASE 
        WHEN cc.CollectionCaseId IS NOT NULL THEN 'EN COBRANZA'
        ELSE 'NORMAL'
    END AS EstadoCobranza
FROM prestamos.CuentaPrestamo cp
LEFT JOIN nucleo.Cuenta cta ON cta.CuentaId = cp.CuentaId
LEFT JOIN nucleo.Cliente c ON c.ClienteId = (
    SELECT TOP 1 tc.ClienteId 
    FROM nucleo.TitularCuenta tc 
    WHERE tc.CuentaId = cp.CuentaId
)
LEFT JOIN nucleo.Persona pers ON c.PersonaId = pers.PersonaId
LEFT JOIN nucleo.Organizacion org ON c.OrganizacionId = org.OrganizacionId
LEFT JOIN prestamos.Pago pg ON pg.LoanCuentaId = cp.LoanCuentaId
LEFT JOIN prestamos.Cronograma cr ON cr.LoanCuentaId = cp.LoanCuentaId
LEFT JOIN prestamos.CasoCobranza cc ON cc.LoanCuentaId = cp.LoanCuentaId
GROUP BY
    c.ClienteId,
    pers.Nombres, pers.Apellidos,
    org.RazonSocial,
    cp.LoanCuentaId,
    cta.NumeroCuenta,
    cp.MontoPrincipal,
    cp.TasaInteres,
    cp.FechaDesembolso,
    cp.FechaVencimiento,
    cc.CollectionCaseId;
GO

-- Ver datos
SELECT TOP 1000 * FROM prestamos.vw_PrestamosResumen ORDER BY ClienteId;
GO

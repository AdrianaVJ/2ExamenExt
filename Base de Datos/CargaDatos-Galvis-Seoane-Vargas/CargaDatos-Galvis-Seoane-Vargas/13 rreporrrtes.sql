CREATE OR ALTER PROCEDURE reportes.sp_poblar_reportes
AS
BEGIN
    SET NOCOUNT ON;

    PRINT '=== INICIO DE CARGA REALISTA DEL ESQUEMA REPORTES ===';

    -- 🔹 Limpieza previa
    DELETE FROM reportes.ProgramacionReporte;
    DELETE FROM reportes.Instantanea;
    DELETE FROM reportes.KPI;
    DELETE FROM reportes.Reporte;

    DECLARE @FechaBase DATETIME = GETDATE();

    ------------------------------------------------------------
    -- 1️⃣ REPORTES PRINCIPALES
    ------------------------------------------------------------
    INSERT INTO reportes.Reporte (Codigo, Nombre, DefinicionSql, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
    ('RPT001', 'Cuentas Activas', 'SELECT * FROM nucleo.Cuenta WHERE Estado = 1', 1, NEWID(), DATEADD(DAY, -500, @FechaBase), 'analista', DATEADD(DAY, -15, @FechaBase), 'system'),
    ('RPT002', 'Clientes Nuevos por Mes', 'SELECT FORMAT(CreadoEn, ''yyyy-MM'') AS Mes, COUNT(*) FROM nucleo.Cliente GROUP BY FORMAT(CreadoEn, ''yyyy-MM'')', 1, NEWID(), DATEADD(DAY, -450, @FechaBase), 'admin', DATEADD(DAY, -10, @FechaBase), 'system'),
    ('RPT003', 'Pagos Recientes', 'SELECT TOP 100 * FROM prestamos.Pago ORDER BY PagadoEn DESC', 1, NEWID(), DATEADD(DAY, -400, @FechaBase), 'finanzas', DATEADD(DAY, -5, @FechaBase), 'admin'),
    ('RPT004', 'Morosidad de Créditos', 'SELECT * FROM prestamos.CuentaPrestamo WHERE Estado = 0', 1, NEWID(), DATEADD(DAY, -350, @FechaBase), 'riesgos', DATEADD(DAY, -3, @FechaBase), 'riesgos'),
    ('RPT005', 'Transferencias Diarias', 'SELECT TOP 200 * FROM pagos.Transferencia ORDER BY EjecutadoEn DESC', 1, NEWID(), DATEADD(DAY, -300, @FechaBase), 'tesoreria', DATEADD(DAY, -1, @FechaBase), 'auditor');

    ------------------------------------------------------------
    -- 2️⃣ KPI (Indicadores Clave de Rendimiento)
    ------------------------------------------------------------
    INSERT INTO reportes.KPI (Codigo, Nombre, Formula, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
    ('KPI001', 'Tasa de Morosidad', '(PrestamosVencidos / TotalPrestamos) * 100', 1, NEWID(), DATEADD(DAY, -600, @FechaBase), 'analista', DATEADD(DAY, -30, @FechaBase), 'system'),
    ('KPI002', 'Crecimiento de Clientes', '((ClientesNuevos - ClientesAntiguos) / ClientesAntiguos) * 100', 1, NEWID(), DATEADD(DAY, -550, @FechaBase), 'admin', DATEADD(DAY, -25, @FechaBase), 'system'),
    ('KPI003', 'Rentabilidad de Depósitos', '(InteresesGanados / MontoDepositado) * 100', 1, NEWID(), DATEADD(DAY, -500, @FechaBase), 'finanzas', DATEADD(DAY, -20, @FechaBase), 'auditor'),
    ('KPI004', 'Eficiencia Operativa', '(TransaccionesExitosas / TotalTransacciones) * 100', 1, NEWID(), DATEADD(DAY, -450, @FechaBase), 'tesoreria', DATEADD(DAY, -10, @FechaBase), 'admin'),
    ('KPI005', 'Riesgo Promedio Clientes', '(SUM(PuntajeRiesgo) / COUNT(*))', 1, NEWID(), DATEADD(DAY, -400, @FechaBase), 'riesgos', DATEADD(DAY, -5, @FechaBase), 'riesgos');

    ------------------------------------------------------------
    -- 3️⃣ PROGRAMACIÓN DE REPORTES
    ------------------------------------------------------------
    INSERT INTO reportes.ProgramacionReporte (ReporteId, CronExpresion, ProximaEjecucionEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        r.ReporteId,
        CASE 
            WHEN r.ReporteId % 3 = 0 THEN '0 6 * * *'      -- Diario 6 AM
            WHEN r.ReporteId % 3 = 1 THEN '0 12 * * MON'   -- Semanal lunes 12 PM
            ELSE '0 8 1 * *'                              -- Mensual día 1
        END,
        DATEADD(DAY, (r.ReporteId * 2) % 10, @FechaBase),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 600, @FechaBase),
        'system',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 100, @FechaBase),
        'auditor'
    FROM reportes.Reporte r;

    ------------------------------------------------------------
    -- 4️⃣ INSTANTÁNEAS REALISTAS (1000 CLIENTES)
    ------------------------------------------------------------
    INSERT INTO reportes.Instantanea (NombreEntidad, EntidadId, AFecha, Payload, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        'Cliente' AS NombreEntidad,
        c.ClienteId,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 720, @FechaBase),
        CONCAT(
            '{ "Cliente": "', c.ClienteId, '", ',
            '"Sucursal": "', s.Nombre, '", ',
            '"EstadoKYC": "', c.EstadoKYC, '", ',
            '"RiskGrade": "', rg.Nombre, '", ',
            '"FechaAlta": "', CONVERT(VARCHAR(10), c.AltaEn, 120), '" }'
        ),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 720, @FechaBase),
        'system',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 180, @FechaBase),
        'auditor'
    FROM nucleo.Cliente c
    INNER JOIN nucleo.Sucursal s ON s.SucursalId = c.SucursalPrincipalId
    INNER JOIN referencial.GradoRiesgo rg ON rg.RiskGradeId = c.RiskGradeId;

    PRINT '=== CARGA REALISTA DEL ESQUEMA REPORTES COMPLETADA ===';
END;
GO

EXEC reportes.sp_poblar_reportes;

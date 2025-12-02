USE BancoDB;
GO

IF OBJECT_ID('cumplimiento.sp_poblar_cumplimiento') IS NOT NULL
    DROP PROCEDURE cumplimiento.sp_poblar_cumplimiento;
GO

CREATE PROCEDURE cumplimiento.sp_poblar_cumplimiento
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA CUMPLIMIENTO ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM cumplimiento.ROS;
    DELETE FROM cumplimiento.AlertaTransaccion;
    DELETE FROM cumplimiento.ReglaMonitoreoTransacciones;
    DELETE FROM cumplimiento.ResultadoScreening;
    DELETE FROM cumplimiento.EntradaPEP;
    DELETE FROM cumplimiento.PerfilKYC;
    DELETE FROM cumplimiento.DocumentoKYC;

    ------------------------------------------------------------
    -- 1️⃣ DOCUMENTOS KYC
    ------------------------------------------------------------
    INSERT INTO cumplimiento.DocumentoKYC
        (ClienteId, DocumentTypeId, DocumentNumero, PaisEmisionId,
         FechaExpiracion, HashArchivo, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 1000
        c.ClienteId,
        (SELECT TOP 1 DocumentTypeId FROM referencial.TipoDocumento ORDER BY NEWID()),
        CONCAT('DOC-', RIGHT('000000' + CAST(ABS(CHECKSUM(NEWID()))%999999 AS VARCHAR(6)),6)),
        (SELECT TOP 1 PaisId FROM referencial.Pais ORDER BY NEWID()),
        DATEADD(DAY, 365 + ABS(CHECKSUM(NEWID()))%800, GETDATE()),
        CONVERT(VARBINARY(64), HASHBYTES('SHA2_256', CONCAT(c.ClienteId, NEWID()))),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1000, GETDATE()), 'kyc_admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%500, GETDATE()), 'system'
    FROM nucleo.Cliente c;

    ------------------------------------------------------------
    -- 2️⃣ PERFIL KYC
    ------------------------------------------------------------
    INSERT INTO cumplimiento.PerfilKYC
        (ClienteId, RiskGradeId, ReviewedEn, Reviewer,
         Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        c.ClienteId,
        (SELECT TOP 1 RiskGradeId FROM referencial.GradoRiesgo ORDER BY NEWID()),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID()))%4, 1 + ABS(CHECKSUM(NEWID()))%12, 1 + ABS(CHECKSUM(NEWID()))%28),
        CASE WHEN c.ClienteId % 2 = 0 THEN 'Oficial A' ELSE 'Oficial B' END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM nucleo.Cliente c;

    ------------------------------------------------------------
    -- 3️⃣ LISTA PEP (personas políticamente expuestas)
    ------------------------------------------------------------
    INSERT INTO cumplimiento.EntradaPEP
        (NombreCompleto, PaisId, Rol, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('Luis Arce Catacora', (SELECT TOP 1 PaisId FROM referencial.Pais WHERE Nombre LIKE '%Bolivia%'), 'Presidente', 1, NEWID(), '2023-01-05', 'analista', '2024-01-15', 'system'),
        ('Evo Morales Ayma', (SELECT TOP 1 PaisId FROM referencial.Pais WHERE Nombre LIKE '%Bolivia%'), 'Ex Presidente', 1, NEWID(), '2022-07-02', 'analista', '2023-12-10', 'system'),
        ('Carlos Mesa Gisbert', (SELECT TOP 1 PaisId FROM referencial.Pais WHERE Nombre LIKE '%Bolivia%'), 'Político', 1, NEWID(), '2023-03-21', 'analista', '2024-02-01', 'system'),
        ('Jeanine Áñez', (SELECT TOP 1 PaisId FROM referencial.Pais WHERE Nombre LIKE '%Bolivia%'), 'Ex Mandataria', 1, NEWID(), '2022-08-14', 'analista', '2024-01-10', 'system');

    ------------------------------------------------------------
    -- 4️⃣ RESULTADOS DE SCREENING (Listas PEP / Sanciones / OFAC)
    ------------------------------------------------------------
    INSERT INTO cumplimiento.ResultadoScreening
        (ClienteId, ScreenedEn, Proveedor, Resultado, Detalles,
         Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 600
        c.ClienteId,
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID()))%4, 1 + ABS(CHECKSUM(NEWID()))%12, 1 + ABS(CHECKSUM(NEWID()))%28),
        CASE WHEN c.ClienteId % 2 = 0 THEN 'WorldCheck' ELSE 'OFAC' END,
        CASE WHEN c.ClienteId % 5 = 0 THEN 'Match' ELSE 'Clear' END,
        CASE WHEN c.ClienteId % 5 = 0 THEN 'Posible coincidencia con persona PEP' ELSE 'Sin coincidencias detectadas' END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1000, GETDATE()), 'system',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'analista'
    FROM nucleo.Cliente c;

    ------------------------------------------------------------
    -- 5️⃣ REGLAS DE MONITOREO DE TRANSACCIONES
    ------------------------------------------------------------
    INSERT INTO cumplimiento.ReglaMonitoreoTransacciones
        (Codigo, Nombre, DefinitionJson, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('AML001', 'Depósitos Repetitivos', '{"montoMinimo":10000,"dias":7,"accion":"alertar"}', 1, NEWID(), '2022-03-10', 'aml_admin', '2024-01-12', 'system'),
        ('AML002', 'Transferencias Internacionales Sospechosas', '{"paisDestino":["PAN","CAY","BVI"],"accion":"bloquear"}', 1, NEWID(), '2023-01-18', 'aml_admin', '2024-02-20', 'system'),
        ('AML003', 'Depósitos en Efectivo Frecuentes', '{"umbralMensual":50000,"accion":"investigar"}', 1, NEWID(), '2022-05-07', 'aml_admin', '2023-12-15', 'system');

    ------------------------------------------------------------
    -- 6️⃣ ALERTAS DE TRANSACCIONES
    ------------------------------------------------------------
    INSERT INTO cumplimiento.AlertaTransaccion
        (RuleId, CuentaId, LevantadaEn, Severidad, Message,
         Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 300
        (SELECT TOP 1 TransactionMonitoringRuleId FROM cumplimiento.ReglaMonitoreoTransacciones ORDER BY NEWID()),
        c.CuentaId,
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID()))%4, 1 + ABS(CHECKSUM(NEWID()))%12, 1 + ABS(CHECKSUM(NEWID()))%28),
        CASE ABS(CHECKSUM(NEWID()))%3 WHEN 0 THEN 'ALTA' WHEN 1 THEN 'MEDIA' ELSE 'BAJA' END,
        CASE WHEN ABS(CHECKSUM(NEWID()))%2=0 THEN 'Depósito sospechoso superior al límite' ELSE 'Transacción inusual detectada' END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%800, GETDATE()), 'aml_system',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'analista'
    FROM nucleo.Cuenta c;

   ------------------------------------------------------------
-- 7️⃣ REPORTES ROS (Reportes de Operaciones Sospechosas)
------------------------------------------------------------
INSERT INTO cumplimiento.ROS
    (AMLCaseId, PresentadoEn, RefReporte, DatosReporte, Estado, IdExterno,
     CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
SELECT TOP 50
    ABS(CHECKSUM(NEWID())),  -- ✅ CONVERTIMOS EL GUID A BIGINT VÁLIDO
    DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID()))%4, 1 + ABS(CHECKSUM(NEWID()))%12, 1 + ABS(CHECKSUM(NEWID()))%28),
    CONCAT('ROS-', RIGHT('00000' + CAST(ABS(CHECKSUM(NEWID()))%99999 AS VARCHAR(5)),5)),
    'Reporte generado automáticamente por regla AML002',
    1, NEWID(),
    DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%700, GETDATE()), 'aml_admin',
    DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'system'
FROM nucleo.Cliente;


    COMMIT;
    PRINT('✅ CARGA COMPLETA Y REALISTA DEL ESQUEMA CUMPLIMIENTO FINALIZADA.');
END;
GO

-- Ejecutar
EXEC cumplimiento.sp_poblar_cumplimiento;
GO

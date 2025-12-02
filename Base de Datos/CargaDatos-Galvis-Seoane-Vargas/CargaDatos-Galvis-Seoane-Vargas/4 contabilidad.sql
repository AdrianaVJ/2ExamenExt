USE BancoDB;
GO

IF OBJECT_ID('contabilidad.sp_poblar_contabilidad') IS NOT NULL
    DROP PROCEDURE contabilidad.sp_poblar_contabilidad;
GO

CREATE PROCEDURE contabilidad.sp_poblar_contabilidad
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA LIMPIA DEL ESQUEMA CONTABILIDAD ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM contabilidad.BalancePruebaCorte;
    DELETE FROM contabilidad.Conciliacion;
    DELETE FROM contabilidad.LineaAsiento;
    DELETE FROM contabilidad.Asiento;
    DELETE FROM contabilidad.LoteAsiento;
    DELETE FROM contabilidad.Diario;
    DELETE FROM contabilidad.CuentaContable;
    DELETE FROM contabilidad.CentroCosto;
    DELETE FROM contabilidad.PeriodoCierre;
    DELETE FROM contabilidad.ReglaContable;

    ------------------------------------------------------------
    -- 1️⃣ CENTROS DE COSTO (por sucursal)
    ------------------------------------------------------------
    INSERT INTO contabilidad.CentroCosto
        (Codigo, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('CC', RIGHT('00' + CAST(SucursalId AS VARCHAR(2)), 2)),
        CONCAT('Centro Sucursal ', Nombre),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%500, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'system'
    FROM nucleo.Sucursal;

    ------------------------------------------------------------
    -- 2️⃣ PLAN CONTABLE
    ------------------------------------------------------------
    DECLARE @MonedaId INT = (SELECT TOP 1 MonedaId FROM referencial.Moneda WHERE Codigo = 'BOB');

    INSERT INTO contabilidad.CuentaContable
        (Codigo, Nombre, ParentId, MonedaId, IsLeaf, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('1', 'ACTIVO', NULL, @MonedaId, 0, 1, NEWID(), '2022-01-01', 'admin', '2023-12-31', 'system'),
        ('2', 'PASIVO', NULL, @MonedaId, 0, 1, NEWID(), '2022-01-01', 'admin', '2023-12-31', 'system'),
        ('3', 'PATRIMONIO', NULL, @MonedaId, 0, 1, NEWID(), '2022-01-01', 'admin', '2023-12-31', 'system'),
        ('4', 'INGRESOS', NULL, @MonedaId, 0, 1, NEWID(), '2022-01-01', 'admin', '2023-12-31', 'system'),
        ('5', 'GASTOS', NULL, @MonedaId, 0, 1, NEWID(), '2022-01-01', 'admin', '2023-12-31', 'system');

    -- Subcuentas de Activo y Gasto
    INSERT INTO contabilidad.CuentaContable
        (Codigo, Nombre, ParentId, MonedaId, IsLeaf, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('1.', ROW_NUMBER() OVER (ORDER BY (SELECT NULL))),
        v.Nombre,
        (SELECT TOP 1 GLCuentaId FROM contabilidad.CuentaContable WHERE Codigo = '1'),
        @MonedaId, 1, 1, NEWID(), '2022-06-01', 'admin', '2024-01-01', 'system'
    FROM (VALUES
        ('Caja y Bancos'),('Cuentas por Cobrar'),('Inventarios'),('Activos Fijos')) AS v(Nombre);

    INSERT INTO contabilidad.CuentaContable
        (Codigo, Nombre, ParentId, MonedaId, IsLeaf, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('5.', ROW_NUMBER() OVER (ORDER BY (SELECT NULL))),
        v.Nombre,
        (SELECT TOP 1 GLCuentaId FROM contabilidad.CuentaContable WHERE Codigo = '5'),
        @MonedaId, 1, 1, NEWID(), '2022-06-01', 'admin', '2024-01-01', 'system'
    FROM (VALUES
        ('Gastos Administrativos'),('Servicios'),('Depreciación'),('Otros Gastos')) AS v(Nombre);

    ------------------------------------------------------------
    -- 3️⃣ DIARIOS CONTABLES
    ------------------------------------------------------------
    INSERT INTO contabilidad.Diario
        (Codigo, Nombre, IsOpen, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('GEN', 'Diario General', 1, 1, NEWID(), '2022-02-01', 'admin', '2024-01-01', 'system'),
        ('CAJ', 'Diario de Caja', 1, 1, NEWID(), '2022-03-01', 'admin', '2024-01-01', 'system'),
        ('BAN', 'Diario de Bancos', 1, 1, NEWID(), '2022-04-01', 'admin', '2024-01-01', 'system');

    ------------------------------------------------------------
    -- 4️⃣ LOTES DE ASIENTOS (por mes)
    ------------------------------------------------------------
    DECLARE @i INT = 1;
    WHILE @i <= 12
    BEGIN
        INSERT INTO contabilidad.LoteAsiento
            (DiarioId, BatchFecha, PostedEn, PostedBy, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
        SELECT 
            (SELECT TOP 1 DiarioId FROM contabilidad.Diario ORDER BY NEWID()),
            DATEFROMPARTS(2024, @i, 1),
            DATEADD(DAY, 2, DATEFROMPARTS(2024, @i, 1)),
            'system', 1, NEWID(), DATEADD(DAY, -10, GETDATE()), 'admin', GETDATE(), 'system';
        SET @i += 1;
    END;

    ------------------------------------------------------------
    -- 5️⃣ ASIENTOS Y LÍNEAS
    ------------------------------------------------------------
    DECLARE @LoteId BIGINT;
    DECLARE cur CURSOR FOR SELECT PostingBatchId FROM contabilidad.LoteAsiento;
    OPEN cur;
    FETCH NEXT FROM cur INTO @LoteId;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @n INT = 1;
        WHILE @n <= 10
        BEGIN
            DECLARE @Fecha DATE = DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 25, GETDATE());
            DECLARE @AsientoId BIGINT;

            INSERT INTO contabilidad.Asiento
                (PostingBatchId, EntryFecha, Reference, Descripcion, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES
                (@LoteId, @Fecha, CONCAT('REF-', @n, '-', @LoteId), 'Asiento contable generado', 1, NEWID(), @Fecha, 'admin', @Fecha, 'system');

            SET @AsientoId = SCOPE_IDENTITY();

            -- Línea Débito
            INSERT INTO contabilidad.LineaAsiento
                (DiarioEntryId, GLCuentaId, CostCenterId, MonedaId, Debito, Credito, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES
                (@AsientoId, 
                 (SELECT TOP 1 GLCuentaId FROM contabilidad.CuentaContable WHERE Codigo LIKE '1.%'),
                 (SELECT TOP 1 CostCenterId FROM contabilidad.CentroCosto ORDER BY NEWID()),
                 @MonedaId,
                 ROUND((RAND() * 5000) + 500, 2), 0,
                 1, NEWID(), @Fecha, 'admin', @Fecha, 'system');

            -- Línea Crédito
            INSERT INTO contabilidad.LineaAsiento
                (DiarioEntryId, GLCuentaId, CostCenterId, MonedaId, Debito, Credito, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES
                (@AsientoId,
                 (SELECT TOP 1 GLCuentaId FROM contabilidad.CuentaContable WHERE Codigo LIKE '5.%'),
                 (SELECT TOP 1 CostCenterId FROM contabilidad.CentroCosto ORDER BY NEWID()),
                 @MonedaId,
                 0, ROUND((RAND() * 5000) + 500, 2),
                 1, NEWID(), @Fecha, 'admin', @Fecha, 'system');

            SET @n += 1;
        END;
        FETCH NEXT FROM cur INTO @LoteId;
    END;
    CLOSE cur;
    DEALLOCATE cur;

    ------------------------------------------------------------
    -- 6️⃣ CONCILIACIONES (sin columna Diferencia)
    ------------------------------------------------------------
    INSERT INTO contabilidad.Conciliacion
        (CuentaId, FechaCorte, SaldoEstado, SaldoLibro, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        (SELECT TOP 1 CuentaId FROM nucleo.Cuenta ORDER BY NEWID()),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 30, GETDATE()),
        ROUND((RAND()*100000)+5000, 2),
        ROUND((RAND()*100000)+5000, 2),
        1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM contabilidad.CentroCosto;

    ------------------------------------------------------------
    -- 7️⃣ BALANCE DE PRUEBA
    ------------------------------------------------------------
    INSERT INTO contabilidad.BalancePruebaCorte
        (FechaCorte, GLCuentaId, Saldo, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        GETDATE(), GLCuentaId, ROUND((RAND()*100000)-5000, 2), 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM contabilidad.CuentaContable;

    ------------------------------------------------------------
    -- 8️⃣ CIERRES DE PERIODO
    ------------------------------------------------------------
    INSERT INTO contabilidad.PeriodoCierre
        (Anio, Mes, CerradoEn, ClosedBy, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        2024, n, DATEADD(DAY, 5, DATEFROMPARTS(2024, n, 1)), 'system', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM (SELECT TOP 12 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n FROM sys.all_objects) AS t;

    ------------------------------------------------------------
    -- 9️⃣ REGLAS CONTABLES JSON
    ------------------------------------------------------------
    INSERT INTO contabilidad.ReglaContable
        (Codigo, Nombre, DefinitionJson, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('RC-001', 'Ingreso por Intereses',
         '{"CuentaDebito":"1.1","CuentaCredito":"4.1","Condicion":"TipoOperacion=INTERES"}',
         1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'),
        ('RC-002', 'Gasto por Servicios',
         '{"CuentaDebito":"5.1","CuentaCredito":"1.1","Condicion":"TipoOperacion=SERVICIO"}',
         1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system');

    COMMIT;
    PRINT('✅ CARGA TOTAL DEL ESQUEMA CONTABILIDAD FINALIZADA CORRECTAMENTE.');
END;
GO

-- Ejecutar
EXEC contabilidad.sp_poblar_contabilidad;
GO

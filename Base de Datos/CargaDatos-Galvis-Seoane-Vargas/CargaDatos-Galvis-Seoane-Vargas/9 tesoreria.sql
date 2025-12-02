ALTER TABLE tesoreria.Operacion
ALTER COLUMN TipoOperacion VARCHAR(50);


USE BancoDB;
GO

IF OBJECT_ID('tesoreria.sp_poblar_tesoreria') IS NOT NULL
    DROP PROCEDURE tesoreria.sp_poblar_tesoreria;
GO

CREATE PROCEDURE tesoreria.sp_poblar_tesoreria
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA TESORERIA ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM tesoreria.Operacion;
    DELETE FROM tesoreria.Posicion;
    DELETE FROM tesoreria.CuentaNostro;
    DELETE FROM tesoreria.TipoCambio;
    DELETE FROM tesoreria.Contraparte;
    DELETE FROM tesoreria.CuboLiquidez;

    ------------------------------------------------------------
    -- 1️⃣ CONTRAPARTES BANCARIAS
    ------------------------------------------------------------
    PRINT('Insertando contrapartes bancarias...');
    INSERT INTO tesoreria.Contraparte (Nombre, SwiftBic, PaisId, Estado,
                                       IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 10
        CONCAT('Banco ', Nombre),
        CONCAT('BIC', RIGHT('0000'+CAST(ABS(CHECKSUM(NEWID()))%9999 AS VARCHAR(4)),4)),
        PaisId,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM referencial.Pais
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 2️⃣ CUBOS DE LIQUIDEZ (Rangos de vencimientos)
    ------------------------------------------------------------
    PRINT('Insertando cubos de liquidez...');
    INSERT INTO tesoreria.CuboLiquidez (NombreCubo, DiasMin, DiasMax, Estado,
                                        IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('Overnight', 0, 1, 1, NEWID(),'2022-04-10','admin','2024-01-01','system'),
        ('1 Semana', 2, 7, 1, NEWID(),'2022-05-12','admin','2024-01-20','system'),
        ('1 Mes', 8, 30, 1, NEWID(),'2022-06-01','admin','2024-02-05','system'),
        ('3 Meses', 31, 90, 1, NEWID(),'2022-08-15','admin','2024-03-08','system'),
        ('6 Meses', 91, 180, 1, NEWID(),'2023-01-10','admin','2024-04-02','system'),
        ('1 Año', 181, 365, 1, NEWID(),'2023-03-01','admin','2024-04-10','system');

    ------------------------------------------------------------
    -- 3️⃣ CUENTAS NOSTRO (Cuentas interbancarias)
    ------------------------------------------------------------
    PRINT('Insertando cuentas nostro...');
    INSERT INTO tesoreria.CuentaNostro (ContraparteId, NumeroCuenta, MonedaId, Estado,
                                        IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        c.ContraparteId,
        CONCAT('NOSTRO-', RIGHT('000000'+CAST(ABS(CHECKSUM(NEWID()))%999999 AS VARCHAR(6)),6)),
        (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'system'
    FROM tesoreria.Contraparte c
    CROSS JOIN (SELECT TOP 3 * FROM referencial.Moneda) m;

    ------------------------------------------------------------
    -- 4️⃣ TIPOS DE CAMBIO (Histórico y actual)
    ------------------------------------------------------------
    PRINT('Insertando tipos de cambio...');
    INSERT INTO tesoreria.TipoCambio (MonedaOrigenId, MonedaDestinoId, AFecha, Tasa, Estado,
                                      IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        m1.MonedaId,
        m2.MonedaId,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%60, GETDATE()),
        CASE 
            WHEN m1.Codigo='USD' AND m2.Codigo='BOB' THEN 6.96
            WHEN m1.Codigo='EUR' AND m2.Codigo='USD' THEN 1.07
            WHEN m1.Codigo='USD' AND m2.Codigo='EUR' THEN 0.93
            WHEN m1.Codigo='BRL' AND m2.Codigo='BOB' THEN 1.38
            ELSE ROUND(0.5 + RAND(CHECKSUM(NEWID()))*10,4)
        END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%30, GETDATE()), 'system'
    FROM referencial.Moneda m1
    CROSS JOIN referencial.Moneda m2
    WHERE m1.MonedaId <> m2.MonedaId;

    ------------------------------------------------------------
    -- 5️⃣ POSICIONES DE LIQUIDEZ
    ------------------------------------------------------------
    PRINT('Insertando posiciones de liquidez...');
    INSERT INTO tesoreria.Posicion (MonedaId, AFecha, Monto, Estado,
                                    IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 30 
        m.MonedaId,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%30, GETDATE()),
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*5000000)+100000,2) AS DECIMAL(18,2)),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%60, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%20, GETDATE()), 'system'
    FROM referencial.Moneda m;

    ------------------------------------------------------------
    -- 6️⃣ OPERACIONES DE TESORERÍA
    ------------------------------------------------------------
    PRINT('Insertando operaciones de tesorería...');
    INSERT INTO tesoreria.Operacion (ContraparteId, TipoOperacion, FechaOperacion, FechaValor, FechaVencimiento,
                                     Nominal, MonedaId, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 50 
        c.ContraparteId,
        CASE ABS(CHECKSUM(NEWID()))%4 
            WHEN 0 THEN 'DEPÓSITO INTERBANCARIO'
            WHEN 1 THEN 'SWAP CAMBIARIO'
            WHEN 2 THEN 'COMPRA DE DIVISAS'
            ELSE 'VENTA DE DIVISAS' END,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%60, GETDATE()),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%59, GETDATE()),
        DATEADD(DAY, ABS(CHECKSUM(NEWID()))%180, GETDATE()),
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*1000000)+50000,2) AS DECIMAL(18,2)),
        (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%90, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%30, GETDATE()), 'system'
    FROM tesoreria.Contraparte c;

    COMMIT;
    PRINT('✅ CARGA COMPLETA Y REALISTA DEL ESQUEMA TESORERIA FINALIZADA.');
END;
GO
EXEC tesoreria.sp_poblar_tesoreria;

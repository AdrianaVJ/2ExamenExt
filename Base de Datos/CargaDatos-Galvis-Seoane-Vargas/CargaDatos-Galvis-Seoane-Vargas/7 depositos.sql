USE BancoDB;
GO

IF OBJECT_ID('depositos.sp_poblar_depositos') IS NOT NULL
    DROP PROCEDURE depositos.sp_poblar_depositos;
GO

CREATE PROCEDURE depositos.sp_poblar_depositos
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA DEPOSITOS ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM depositos.AbonoInteres;
    DELETE FROM depositos.DevengoInteres;
    DELETE FROM depositos.CuentaDeposito;
    DELETE FROM depositos.TasaInteres;
    DELETE FROM depositos.ReglaRetencion;
    DELETE FROM depositos.ProductoDeposito;

    ------------------------------------------------------------
    -- 1️⃣ PRODUCTOS DE DEPÓSITO
    ------------------------------------------------------------
    PRINT('Insertando productos de depósito...');
    INSERT INTO depositos.ProductoDeposito (ProductoId, SaldoMinimo, MetodoCalculoInteres, PermiteSobregiro,
                                            Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 3 
        p.ProductoId,
        CASE p.Categoria 
            WHEN 'AHORRO' THEN 100
            WHEN 'CORRIENTE' THEN 0
            ELSE 500 END,
        CASE p.Categoria 
            WHEN 'PLAZO_FIJO' THEN 'INTERES_FIJO'
            ELSE 'INTERES_DIARIO' END,
        CASE p.Categoria 
            WHEN 'CORRIENTE' THEN 1 ELSE 0 END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM nucleo.Producto p;

    ------------------------------------------------------------
    -- 2️⃣ TASAS DE INTERÉS POR PRODUCTO
    ------------------------------------------------------------
    PRINT('Insertando tasas de interés...');
    INSERT INTO depositos.TasaInteres (ProductoId, VigenteDesde, NominalTasa, Estado,
                                       IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        pd.ProductoId,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()),
        CASE p.Categoria 
            WHEN 'AHORRO' THEN 1.8
            WHEN 'CORRIENTE' THEN 0.5
            ELSE 4.2 END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM depositos.ProductoDeposito pd
    JOIN nucleo.Producto p ON pd.ProductoId = p.ProductoId;

    ------------------------------------------------------------
    -- 3️⃣ REGLAS DE RETENCIÓN (por país)
    ------------------------------------------------------------
    PRINT('Insertando reglas de retención...');
    INSERT INTO depositos.ReglaRetencion (PaisId, Tasa, VigenteDesde, Estado,
                                          IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        PaisId,
        CASE WHEN Nombre='Bolivia' THEN 13.0
             WHEN Nombre='Chile' THEN 10.0
             WHEN Nombre='Argentina' THEN 15.0
             ELSE 12.0 END,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1200, GETDATE()),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%700, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'system'
    FROM referencial.Pais;

    ------------------------------------------------------------
    -- 4️⃣ CUENTAS DE DEPÓSITO (basadas en cuentas núcleo)
    ------------------------------------------------------------
    PRINT('Insertando cuentas de depósito...');
    INSERT INTO depositos.CuentaDeposito (CuentaId, LimiteSobregiro, Estado,
                                          IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 1000 
        c.CuentaId,
        CASE WHEN RAND(CHECKSUM(NEWID()))>0.85 THEN 1000 ELSE 0 END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%600, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM nucleo.Cuenta c
    WHERE c.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 5️⃣ DEVENGO DE INTERESES
    ------------------------------------------------------------
    PRINT('Insertando devengos de interés...');
    INSERT INTO depositos.DevengoInteres (CuentaId, FechaDevengo, MontoDevengado, Estado,
                                          IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 800 
        cd.CuentaId,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%60, GETDATE()),
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*120)+10,2) AS DECIMAL(18,2)),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%30, GETDATE()), 'system'
    FROM depositos.CuentaDeposito cd;

    ------------------------------------------------------------
    -- 6️⃣ ABONOS DE INTERESES
    ------------------------------------------------------------
    PRINT('Insertando abonos de interés...');
    INSERT INTO depositos.AbonoInteres (CuentaId, FechaAbono, Monto, Estado,
                                        IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 600 
        cd.CuentaId,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%90, GETDATE()),
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*150)+20,2) AS DECIMAL(18,2)),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%90, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%30, GETDATE()), 'system'
    FROM depositos.CuentaDeposito cd;

    COMMIT;
    PRINT('✅ CARGA COMPLETA Y REALISTA DEL ESQUEMA DEPOSITOS FINALIZADA.');
END;
GO

EXEC depositos.sp_poblar_depositos;

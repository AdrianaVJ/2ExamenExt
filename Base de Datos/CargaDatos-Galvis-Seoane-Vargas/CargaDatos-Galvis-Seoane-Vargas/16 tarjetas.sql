USE BancoDB;
GO

IF OBJECT_ID('tarjetas.sp_poblar_tarjetas') IS NOT NULL
    DROP PROCEDURE tarjetas.sp_poblar_tarjetas;
GO

CREATE PROCEDURE tarjetas.sp_poblar_tarjetas
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRAN;

    ------------------------------------------------------------
    -- LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM tarjetas.Disputa;
    DELETE FROM tarjetas.Captura;
    DELETE FROM tarjetas.Autorizacion;
    DELETE FROM tarjetas.TarjetaCuentaLink;
    DELETE FROM tarjetas.Tarjeta;
    DELETE FROM tarjetas.Comercio;

    ------------------------------------------------------------
    -- 1️⃣ COMERCIOS
    ------------------------------------------------------------
    INSERT INTO tarjetas.Comercio
        (Nombre, CodigoCategoria, PaisId, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        Comercio, Codigo,
        (SELECT TOP 1 PaisId FROM referencial.Pais ORDER BY NEWID()),
        1, NEWID(),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'admin',
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system'
    FROM (VALUES
        ('Supermercado Fidalga','5411'),
        ('Farmacia Chávez','5912'),
        ('Cine Center','7832'),
        ('Tiendas París','5651'),
        ('Burger King','5814'),
        ('Hipermaxi','5411'),
        ('Librería Martínez','5942'),
        ('Gasolinera Primax','5541'),
        ('Restaurante La Casona','5812'),
        ('Farmacorp','5912')
    ) AS C(Comercio,Codigo);

    ------------------------------------------------------------
    -- 2️⃣ TARJETAS
    ------------------------------------------------------------
    DECLARE @Clientes TABLE (ClienteId INT);
    INSERT INTO @Clientes
    SELECT TOP 1000 ClienteId FROM nucleo.Cliente ORDER BY NEWID();

    INSERT INTO tarjetas.Tarjeta
        (HashPAN, PANEnmascarado, MesExpiracion, AnioExpiracion, NombreTarjetahabiente,
         Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONVERT(VARBINARY(64), HASHBYTES('SHA2_256', CONCAT('5500', RIGHT('000000000000' + CAST(ABS(CHECKSUM(NEWID()))%999999999999 AS VARCHAR(12)), 12)))),
        CONCAT('5500 **** **** ', RIGHT('0000' + CAST(ABS(CHECKSUM(NEWID()))%9999 AS VARCHAR(4)), 4)),
        RIGHT('00' + CAST(1 + ABS(CHECKSUM(NEWID()))%12 AS VARCHAR(2)),2),
        2023 + ABS(CHECKSUM(NEWID()))%5,
        CONCAT('Cliente ', c.ClienteId),
        1, NEWID(),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system',
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system'
    FROM @Clientes c;

    ------------------------------------------------------------
    -- 3️⃣ TARJETAS → CUENTAS
    ------------------------------------------------------------
    INSERT INTO tarjetas.TarjetaCuentaLink
        (TarjetaId, CuentaId, LinkType, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        t.TarjetaId,
        c.CuentaId,
        CASE WHEN ABS(CHECKSUM(NEWID()))%2=0 THEN 'Débito' ELSE 'Crédito' END,
        1, NEWID(),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'admin',
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system'
    FROM tarjetas.Tarjeta t
    CROSS APPLY (SELECT TOP 1 CuentaId FROM nucleo.Cuenta ORDER BY NEWID()) c;

    ------------------------------------------------------------
    -- 4️⃣ AUTORIZACIONES
    ------------------------------------------------------------
    INSERT INTO tarjetas.Autorizacion
        (TarjetaId, ComercioId, MonedaId, Monto, AutorizadoEn,
         Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 2000
        t.TarjetaId,
        (SELECT TOP 1 ComercioId FROM tarjetas.Comercio ORDER BY NEWID()),
        (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*1000)+50,2) AS DECIMAL(10,2)),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        1, NEWID(),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system',
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system'
    FROM tarjetas.Tarjeta t
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 5️⃣ CAPTURAS
    ------------------------------------------------------------
    INSERT INTO tarjetas.Captura
        (AutorizacionId, CapturadoEn, MontoCapturado, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        a.AutorizacionId,
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        a.Monto * (0.95 + RAND()*0.1),
        1, NEWID(),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system',
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system'
    FROM tarjetas.Autorizacion a;

    ------------------------------------------------------------
    -- 6️⃣ DISPUTAS
    ------------------------------------------------------------
    INSERT INTO tarjetas.Disputa
        (AutorizacionId, AbiertoEn, MotivoCodigo, ResueltaEn, Resolucion,
         Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 150
        a.AutorizacionId,
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        CASE ABS(CHECKSUM(NEWID()))%5
            WHEN 0 THEN '4837'
            WHEN 1 THEN '4863'
            WHEN 2 THEN '4853'
            WHEN 3 THEN '4860'
            ELSE '4862' END,
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        CASE WHEN ABS(CHECKSUM(NEWID()))%2=0 THEN 'Resuelta a favor del cliente' ELSE 'Pendiente' END,
        1, NEWID(),
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'analista',
        DATEFROMPARTS(2022 + ABS(CHECKSUM(NEWID())) % 4, 1 + ABS(CHECKSUM(NEWID())) % 12, 1 + ABS(CHECKSUM(NEWID())) % 28),
        'system'
    FROM tarjetas.Autorizacion a;

    COMMIT;
END;
GO

EXEC tarjetas.sp_poblar_tarjetas;
GO

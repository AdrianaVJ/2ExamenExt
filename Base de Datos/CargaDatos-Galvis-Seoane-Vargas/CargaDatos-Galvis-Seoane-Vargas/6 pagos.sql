USE BancoDB;
GO

IF OBJECT_ID('pagos.sp_poblar_pagos') IS NOT NULL
    DROP PROCEDURE pagos.sp_poblar_pagos;
GO

CREATE PROCEDURE pagos.sp_poblar_pagos
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA PAGOS ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM pagos.HistorialEstadoPago;
    DELETE FROM pagos.MensajePago;
    DELETE FROM pagos.InstruccionPago;
    DELETE FROM pagos.Transferencia;
    DELETE FROM pagos.OrdenPermanente;
    DELETE FROM pagos.MandatoDebitoDirecto;
    DELETE FROM pagos.Beneficiario;

    ------------------------------------------------------------
    -- 🔹 BENEFICIARIOS (usando los 1000 clientes)
    ------------------------------------------------------------
    PRINT('Insertando beneficiarios...');
    INSERT INTO pagos.Beneficiario (ClienteId, Nombre, NombreBanco, NumeroCuenta, SwiftBic,
                                    Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 1000 
        c.ClienteId,
        ISNULL(p.Nombres + ' ' + p.Apellidos, o.RazonSocial),
        CASE ABS(CHECKSUM(NEWID()))%4
            WHEN 0 THEN 'Banco Unión'
            WHEN 1 THEN 'Banco Mercantil Santa Cruz'
            WHEN 2 THEN 'Banco BISA'
            ELSE 'Banco Ganadero' END,
        CONCAT('CTA', RIGHT('000000000'+CAST(ABS(CHECKSUM(NEWID()))%1000000000 AS VARCHAR(10)),10)),
        CONCAT('BIC', RIGHT('0000'+CAST(ABS(CHECKSUM(NEWID()))%9999 AS VARCHAR(4)),4)),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%400, GETDATE()), 'system'
    FROM nucleo.Cliente c
    LEFT JOIN nucleo.Persona p ON c.PersonaId=p.PersonaId
    LEFT JOIN nucleo.Organizacion o ON c.OrganizacionId=o.OrganizacionId
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 🔹 MANDATOS DE DÉBITO DIRECTO
    ------------------------------------------------------------
    PRINT('Insertando mandatos de débito directo...');
    INSERT INTO pagos.MandatoDebitoDirecto (ClienteId, CreditorNombre, IBAN, FirmadoEn, RevocadoEn,
                                            Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 400 
        c.ClienteId,
        CONCAT('Mandato - ', ISNULL(p.Nombres, o.RazonSocial)),
        CONCAT('BO', RIGHT('000000000000'+CAST(ABS(CHECKSUM(NEWID()))%999999999999 AS VARCHAR(12)),12)),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%700, GETDATE()),
        CASE WHEN RAND(CHECKSUM(NEWID()))>0.9 THEN DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()) ELSE NULL END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%700, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM nucleo.Cliente c
    LEFT JOIN nucleo.Persona p ON c.PersonaId=p.PersonaId
    LEFT JOIN nucleo.Organizacion o ON c.OrganizacionId=o.OrganizacionId
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 🔹 ÓRDENES PERMANENTES
    ------------------------------------------------------------
    PRINT('Insertando órdenes permanentes...');
    INSERT INTO pagos.OrdenPermanente (CuentaOrigenId, BeneficiarioId, Monto, MonedaId, CronExpresion,
                                       VigenteDesde, VigenteHasta, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 300 
        cu.CuentaId,
        b.BeneficiarioId,
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*4000)+200,2) AS DECIMAL(18,2)),
        (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
        '0 0 15 * *', -- día 15 de cada mes
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%500, GETDATE()),
        DATEADD(DAY, ABS(CHECKSUM(NEWID()))%500, GETDATE()),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%400, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'system'
    FROM nucleo.Cuenta cu
    CROSS JOIN (SELECT TOP 200 BeneficiarioId FROM pagos.Beneficiario ORDER BY NEWID()) b
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 🔹 INSTRUCCIONES DE PAGO
    ------------------------------------------------------------
    PRINT('Insertando instrucciones de pago...');
    INSERT INTO pagos.InstruccionPago (PaymentOrderId, Canal, InstructionData, Estado,
                                       IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 400 
        ABS(CHECKSUM(NEWID()))%99999,
        CASE ABS(CHECKSUM(NEWID()))%3 WHEN 0 THEN 'APP' WHEN 1 THEN 'WEB' ELSE 'CAJERO' END,
        CONCAT('Instrucción generada en ', 
               CASE ABS(CHECKSUM(NEWID()))%3 WHEN 0 THEN 'APP' WHEN 1 THEN 'WEB' ELSE 'CAJERO' END),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%90, GETDATE()), 'system'
    FROM pagos.OrdenPermanente;

    ------------------------------------------------------------
    -- 🔹 MENSAJES DE PAGO
    ------------------------------------------------------------
    PRINT('Insertando mensajes de pago...');
    INSERT INTO pagos.MensajePago (PaymentOrderId, Estandar, TipoMensaje, Payload, Estado,
                                   IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 400 
        ABS(CHECKSUM(NEWID()))%99999,
        'ISO20022',
        CASE WHEN RAND(CHECKSUM(NEWID()))>0.5 THEN 'CREDIT' ELSE 'DEBIT' END,
        CONCAT('{ "detalle": "Pago recurrente procesado", "fecha": "', CONVERT(VARCHAR(10), GETDATE(), 120), '" }'),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'system'
    FROM pagos.InstruccionPago;

    ------------------------------------------------------------
    -- 🔹 HISTORIAL DE ESTADO DE PAGO
    ------------------------------------------------------------
    PRINT('Insertando historial de estado de pago...');
    INSERT INTO pagos.HistorialEstadoPago (PaymentOrderId, DesdeEstado, HastaEstado, CambiadoEn, Motivo,
                                           Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 400 
        ABS(CHECKSUM(NEWID()))%99999,
        'PENDIENTE', 'COMPLETADO',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%60, GETDATE()),
        'Pago confirmado en sistema central',
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%50, GETDATE()), 'system'
    FROM pagos.MensajePago;

    ------------------------------------------------------------
    -- 🔹 TRANSFERENCIAS
    ------------------------------------------------------------
    PRINT('Insertando transferencias...');
    INSERT INTO pagos.Transferencia (PaymentOrderId, EjecutadoEn, ReferenciaTxn, MontoComision, Estado,
                                     IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 200 
        ABS(CHECKSUM(NEWID()))%99999,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%90, GETDATE()),
        CONCAT('TXN', RIGHT('000000'+CAST(ABS(CHECKSUM(NEWID()))%999999 AS VARCHAR(6)),6)),
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*50)+5,2) AS DECIMAL(18,2)),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%60, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%20, GETDATE()), 'system'
    FROM pagos.HistorialEstadoPago;

    COMMIT;
    PRINT('✅ CARGA FINALIZADA: PAGOS POBLADOS EXITOSAMENTE.');
END;
GO
EXEC pagos.sp_poblar_pagos;


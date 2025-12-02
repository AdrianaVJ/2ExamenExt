USE BancoDB;
GO

IF OBJECT_ID('operaciones.sp_poblar_operaciones') IS NOT NULL
    DROP PROCEDURE operaciones.sp_poblar_operaciones;
GO

CREATE PROCEDURE operaciones.sp_poblar_operaciones
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA OPERACIONES ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM operaciones.ProblemaCalidadDatos;
    DELETE FROM operaciones.MensajeIntegracion;
    DELETE FROM operaciones.PuntoIntegracion;
    DELETE FROM operaciones.ImportacionArchivo;
    DELETE FROM operaciones.TareaLote;

    ------------------------------------------------------------
    -- 1️⃣ TAREAS PROGRAMADAS (BATCH JOBS)
    ------------------------------------------------------------
    PRINT('Insertando tareas en lote...');
    INSERT INTO operaciones.TareaLote (Codigo, Nombre, CronExpresion, Estado,
                                       IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('JOB001','Cierre Diario de Cuentas','0 2 * * *',1,NEWID(),'2022-04-01','admin','2024-01-15','system'),
        ('JOB002','Cálculo de Intereses','0 1 * * 1',1,NEWID(),'2022-05-10','admin','2024-01-10','system'),
        ('JOB003','Generación de Reportes Regulatorios','0 3 * * 5',1,NEWID(),'2023-01-05','admin','2024-02-18','system'),
        ('JOB004','Sincronización con Tesorería','0 4 * * *',1,NEWID(),'2022-11-09','admin','2024-03-12','system'),
        ('JOB005','Verificación de Pagos SWIFT','0 0 * * *',1,NEWID(),'2023-07-18','admin','2024-04-01','system');

    ------------------------------------------------------------
    -- 2️⃣ PUNTOS DE INTEGRACIÓN
    ------------------------------------------------------------
    PRINT('Insertando puntos de integración...');
    INSERT INTO operaciones.PuntoIntegracion (Codigo, Nombre, EndpointUrl, Estado,
                                              IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('API001','SWIFT Messaging API','https://api.swift.com/messages',1,NEWID(),'2022-05-12','admin','2024-02-01','system'),
        ('API002','SIB - Supervisión Bancaria','https://api.sib.bo/reporting',1,NEWID(),'2022-06-25','admin','2024-02-12','system'),
        ('API003','Sistema de Tesorería','https://intranet.banco.local/tesoreria',1,NEWID(),'2023-03-10','admin','2024-01-22','system'),
        ('API004','Integración con Odoo Contabilidad','https://contabilidad.odoo.local/api',1,NEWID(),'2023-07-14','admin','2024-03-19','system'),
        ('API005','Core Bancario Principal','https://core.bancodb.com/v1',1,NEWID(),'2022-10-08','admin','2024-04-05','system');

    ------------------------------------------------------------
    -- 3️⃣ IMPORTACIÓN DE ARCHIVOS (Simulación de cargas masivas)
    ------------------------------------------------------------
    PRINT('Insertando importaciones de archivos...');
    INSERT INTO operaciones.ImportacionArchivo (FileNombre, ImportedEn, FilasImportadas, Estado,
                                                IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('clientes_2023_01.csv','2023-01-10',1000,1,NEWID(),'2023-01-10','system','2023-01-10','system'),
        ('cuentas_2023_02.csv','2023-02-05',950,1,NEWID(),'2023-02-05','system','2023-02-05','system'),
        ('pagos_2023_03.csv','2023-03-20',870,1,NEWID(),'2023-03-20','system','2023-03-20','system'),
        ('prestamos_2023_04.csv','2023-04-12',1200,1,NEWID(),'2023-04-12','system','2023-04-12','system'),
        ('intereses_2023_05.csv','2023-05-18',670,1,NEWID(),'2023-05-18','system','2023-05-18','system'),
        ('movimientos_2023_06.csv','2023-06-09',1300,1,NEWID(),'2023-06-09','system','2023-06-09','system');

    ------------------------------------------------------------
    -- 4️⃣ MENSAJES DE INTEGRACIÓN
    ------------------------------------------------------------
    PRINT('Insertando mensajes de integración...');
    INSERT INTO operaciones.MensajeIntegracion (EndpointId, Direction, Payload, SentEn, ReceivedEn, Estado,
                                                IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        ep.IntegrationEndpointId,
        CASE WHEN RAND(CHECKSUM(NEWID()))>0.5 THEN 'OUTBOUND' ELSE 'INBOUND' END,
        CONCAT('{ "message": "Sincronización realizada desde ", "', ep.Nombre, '" }'),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%400, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM operaciones.PuntoIntegracion ep
    CROSS JOIN (SELECT TOP 5 * FROM operaciones.PuntoIntegracion) s;

    ------------------------------------------------------------
    -- 5️⃣ PROBLEMAS DE CALIDAD DE DATOS
    ------------------------------------------------------------
    PRINT('Insertando problemas de calidad de datos...');
    INSERT INTO operaciones.ProblemaCalidadDatos (NombreEntidad, EntidadId, EncontradoEn, Severidad, Descripcion,
                                                  Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 50
        'nucleo.Cliente',
        c.ClienteId,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%90, GETDATE()),
        CASE ABS(CHECKSUM(NEWID()))%3 WHEN 0 THEN 'ALTA' WHEN 1 THEN 'MEDIA' ELSE 'BAJA' END,
        CASE ABS(CHECKSUM(NEWID()))%4 
            WHEN 0 THEN 'Cliente sin teléfono registrado'
            WHEN 1 THEN 'Cuenta sin tipo de producto definido'
            WHEN 2 THEN 'Duplicado potencial detectado'
            ELSE 'Falta de dirección principal' END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'auditor',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%30, GETDATE()), 'system'
    FROM nucleo.Cliente c
    ORDER BY NEWID();

    COMMIT;
    PRINT('✅ CARGA COMPLETA Y REALISTA DEL ESQUEMA OPERACIONES FINALIZADA.');
END;
GO
EXEC operaciones.sp_poblar_operaciones;

USE BancoDB;
GO

CREATE OR ALTER PROCEDURE relaciones.sp_poblar_relaciones_realista
AS
BEGIN
    SET NOCOUNT ON;
    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA RELACIONES (2018–2025) ===');

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA ORDENADA
    ------------------------------------------------------------
    DELETE FROM relaciones.InteraccionCliente;
    DELETE FROM relaciones.Oportunidad;
    DELETE FROM relaciones.Reclamo;
    DELETE FROM relaciones.Prospecto;
    DELETE FROM relaciones.Campania;

    ------------------------------------------------------------
    -- 🔹 VARIABLES BASE
    ------------------------------------------------------------
    DECLARE @Hoy DATETIME = GETDATE();
    DECLARE @Inicio DATE = '2022-01-01';
    DECLARE @DiasTotales INT = DATEDIFF(DAY, @Inicio, @Hoy);

    ------------------------------------------------------------
    -- 1️⃣ CAMPAÑAS DE MARKETING (10 campañas con rango 2018–2025)
    ------------------------------------------------------------
    INSERT INTO relaciones.Campania (Codigo, Nombre, StartFecha, EndFecha, Budget, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 10
        CONCAT('CMP', RIGHT('00'+CAST(ROW_NUMBER() OVER(ORDER BY (SELECT NULL)) AS VARCHAR(2)),2)),
        CASE ROW_NUMBER() OVER(ORDER BY (SELECT NULL))
            WHEN 1 THEN 'Campaña Ahorro Jóvenes'
            WHEN 2 THEN 'Créditos PyME 2020'
            WHEN 3 THEN 'Depósitos Premium'
            WHEN 4 THEN 'Cuenta Sueldo Digital'
            WHEN 5 THEN 'Tarjeta Oro Verano'
            WHEN 6 THEN 'Promoción Digital Plus'
            WHEN 7 THEN 'Crédito Consumo 2022'
            WHEN 8 THEN 'Financiamiento Mi Vivienda'
            WHEN 9 THEN 'Cuenta Infantil'
            ELSE 'Fidelización Clientes 2024' END,
        DATEADD(DAY, ABS(CHECKSUM(NEWID())) % @DiasTotales, @Inicio),
        DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 600 + 30, @Inicio),
        ROUND((RAND(CHECKSUM(NEWID()))*90000)+10000,2),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 800, @Hoy),
        'marketing',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 200, @Hoy),
        'system'
    FROM sys.objects;

    ------------------------------------------------------------
    -- 2️⃣ PROSPECTOS
    ------------------------------------------------------------
    INSERT INTO relaciones.Prospecto (NombreCompleto, Correo, Telefono, Fuente, ClienteConvertidoId, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 500
        CONCAT(p.Nombres, ' ', p.Apellidos),
        LOWER(CONCAT(LEFT(p.Nombres,1), '.', p.Apellidos, '@correo.com')),
        CONCAT('+5917', RIGHT('000000'+CAST(ABS(CHECKSUM(NEWID()))%999999 AS VARCHAR(6)),6)),
        CASE WHEN ABS(CHECKSUM(NEWID()))%3=0 THEN 'Web' WHEN ABS(CHECKSUM(NEWID()))%3=1 THEN 'Evento' ELSE 'Referido' END,
        CASE WHEN ABS(CHECKSUM(NEWID()))%5=0 THEN c.ClienteId ELSE NULL END,
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1600, @Hoy),
        'prospect-system',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, @Hoy),
        'system'
    FROM nucleo.Persona p
    INNER JOIN nucleo.Cliente c ON c.PersonaId = p.PersonaId
    WHERE c.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 3️⃣ OPORTUNIDADES
    ------------------------------------------------------------
    INSERT INTO relaciones.Oportunidad (ClienteId, Nombre, Monto, FechaCierre, Etapa, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 400
        c.ClienteId,
        CASE WHEN ABS(CHECKSUM(NEWID()))%2=0 THEN 'Apertura de crédito personal' ELSE 'Ampliación de cuenta empresarial' END,
        ROUND((RAND(CHECKSUM(NEWID()))*20000)+3000,2),
        DATEADD(DAY, ABS(CHECKSUM(NEWID()))%1500, @Inicio),
        CASE WHEN ABS(CHECKSUM(NEWID()))%3=0 THEN 'En negociación'
             WHEN ABS(CHECKSUM(NEWID()))%3=1 THEN 'Cerrada - Ganada'
             ELSE 'Cerrada - Perdida' END,
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1600, @Hoy),
        'sales',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, @Hoy),
        'system'
    FROM nucleo.Cliente c
    WHERE c.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 4️⃣ INTERACCIONES
    ------------------------------------------------------------
    INSERT INTO relaciones.InteraccionCliente (ClienteId, CanalCodigo, OcurridoEn, Asunto, Notas, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 1000
        c.ClienteId,
        CASE WHEN ABS(CHECKSUM(NEWID()))%3=0 THEN 'MOB' WHEN ABS(CHECKSUM(NEWID()))%3=1 THEN 'WEB' ELSE 'API' END,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%2000, @Hoy),
        CASE WHEN ABS(CHECKSUM(NEWID()))%4=0 THEN 'Consulta de producto'
             WHEN ABS(CHECKSUM(NEWID()))%4=1 THEN 'Reclamo'
             WHEN ABS(CHECKSUM(NEWID()))%4=2 THEN 'Seguimiento postventa'
             ELSE 'Actualización de datos' END,
        CASE WHEN ABS(CHECKSUM(NEWID()))%2=0 THEN 'Atendido por agente virtual'
             ELSE 'Requiere respuesta de ejecutivo' END,
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1800, @Hoy),
        'contact-center',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%400, @Hoy),
        'system'
    FROM nucleo.Cliente c
    WHERE c.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 5️⃣ RECLAMOS
    ------------------------------------------------------------
    INSERT INTO relaciones.Reclamo (ClienteId, AbiertoEn, CerradoEn, Categoria, Detalles, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 300
        c.ClienteId,
        ca.AbiertoEn,
        CASE WHEN ABS(CHECKSUM(NEWID()))%5=0 THEN NULL 
             ELSE DATEADD(DAY, ABS(CHECKSUM(NEWID()))%60, ca.AbiertoEn) END,
        CASE WHEN ABS(CHECKSUM(NEWID()))%3=0 THEN 'Cobros indebidos'
             WHEN ABS(CHECKSUM(NEWID()))%3=1 THEN 'Problemas con cajero'
             ELSE 'Servicio digital' END,
        CASE WHEN ABS(CHECKSUM(NEWID()))%2=0 THEN 'El cliente reportó un inconveniente menor.'
             ELSE 'Se escaló al área técnica para seguimiento.' END,
        1,
        NEWID(),
        ca.AbiertoEn,
        'customer-care',
        DATEADD(DAY, ABS(CHECKSUM(NEWID()))%30, ca.AbiertoEn),
        'system'
    FROM nucleo.Cliente c
    CROSS APPLY (SELECT DATEADD(DAY, ABS(CHECKSUM(NEWID()))%2000, @Inicio) AS AbiertoEn) ca
    WHERE c.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    PRINT('✅ CARGA REALISTA DEL ESQUEMA RELACIONES COMPLETADA (2018–2025)');
END;
GO

-- Ejecutar
EXEC relaciones.sp_poblar_relaciones_realista;
GO

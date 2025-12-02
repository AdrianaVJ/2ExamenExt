USE BancoDB;
GO

CREATE OR ALTER PROCEDURE canales.sp_poblar_canales_realista
AS
BEGIN
    SET NOCOUNT ON;
    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA CANALES (2022–2025) ===');

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM canales.EventoWebhook;
    DELETE FROM canales.SuscripcionWebhook;
    DELETE FROM canales.IntentoIngreso;
    DELETE FROM canales.Notificacion;
    DELETE FROM canales.PreferenciaNotificacion;
    DELETE FROM canales.CodigoOtp;
    DELETE FROM canales.Consentimiento;
    DELETE FROM canales.Dispositivo;
    DELETE FROM canales.Canal;

    ------------------------------------------------------------
    -- VARIABLES BASE
    ------------------------------------------------------------
    DECLARE @Hoy DATETIME = GETDATE();

    ------------------------------------------------------------
    -- 1️⃣ CANALES DISPONIBLES
    ------------------------------------------------------------
    INSERT INTO canales.Canal (Codigo, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
    ('WEB', 'Portal Web Bancario', 1, NEWID(), '2022-02-10', 'admin', '2025-01-12', 'system'),
    ('MOB', 'Aplicación Móvil', 1, NEWID(), '2022-04-20', 'admin', '2025-02-18', 'system'),
    ('ATM', 'Cajero Automático', 1, NEWID(), '2022-06-01', 'admin', '2024-11-28', 'system'),
    ('AGC', 'Agencia Física', 1, NEWID(), '2022-08-14', 'admin', '2025-03-15', 'system'),
    ('API', 'Canal API Integrado', 1, NEWID(), '2023-01-10', 'admin', '2025-04-25', 'system');

    ------------------------------------------------------------
    -- 2️⃣ DISPOSITIVOS MÓVILES
    ------------------------------------------------------------
    INSERT INTO canales.Dispositivo (UsuarioId, Plataforma, TokenDispositivo, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        TOP 700 u.UsuarioId,
        CASE 
            WHEN ABS(CHECKSUM(NEWID())) % 3 = 0 THEN 'Android'
            WHEN ABS(CHECKSUM(NEWID())) % 3 = 1 THEN 'iOS'
            ELSE 'Windows' END,
        CONCAT('dev-', LOWER(CONVERT(VARCHAR(40), NEWID()))),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 800, @Hoy),
        'mobile-service',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 100, @Hoy),
        'system'
    FROM seguridad.Usuario u
    WHERE u.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 3️⃣ CONSENTIMIENTOS DE PRIVACIDAD
    ------------------------------------------------------------
    INSERT INTO canales.Consentimiento (UsuarioId, TipoConsentimiento, OtorgadoEn, RevocadoEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        u.UsuarioId,
        CASE 
            WHEN ABS(CHECKSUM(NEWID())) % 4 = 0 THEN 'DatosPersonales'
            WHEN ABS(CHECKSUM(NEWID())) % 4 = 1 THEN 'Notificaciones'
            WHEN ABS(CHECKSUM(NEWID())) % 4 = 2 THEN 'TérminosServicio'
            ELSE 'Promociones' END,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 900, @Hoy),
        CASE WHEN ABS(CHECKSUM(NEWID())) % 15 = 0 THEN DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 200, @Hoy) ELSE NULL END,
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 900, @Hoy),
        'consent-system',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 60, @Hoy),
        'system'
    FROM seguridad.Usuario u
    WHERE u.Estado = 1;

    ------------------------------------------------------------
    -- 4️⃣ CÓDIGOS OTP (válidos y expirados)
    ------------------------------------------------------------
    INSERT INTO canales.CodigoOtp (UsuarioId, CanalCodigo, Codigo, ExpiraEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        TOP 900 u.UsuarioId,
        CASE WHEN ABS(CHECKSUM(NEWID())) % 2 = 0 THEN 'WEB' ELSE 'MOB' END,
        RIGHT(CONCAT('000000', CAST(ABS(CHECKSUM(NEWID())) % 999999 AS VARCHAR(6))),6),
        DATEADD(MINUTE, 15, DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 180, @Hoy)),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 180, @Hoy),
        'auth-service',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 50, @Hoy),
        'system'
    FROM seguridad.Usuario u
    WHERE u.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 5️⃣ NOTIFICACIONES (realistas)
    ------------------------------------------------------------
    INSERT INTO canales.Notificacion (UsuarioId, CanalCodigo, Title, Body, SentEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        TOP 1000 u.UsuarioId,
        CASE WHEN ABS(CHECKSUM(NEWID())) % 3 = 0 THEN 'WEB'
             WHEN ABS(CHECKSUM(NEWID())) % 3 = 1 THEN 'MOB'
             ELSE 'API' END,
        CASE WHEN ABS(CHECKSUM(NEWID())) % 4 = 0 THEN 'Transacción exitosa'
             WHEN ABS(CHECKSUM(NEWID())) % 4 = 1 THEN 'Nuevo mensaje del banco'
             WHEN ABS(CHECKSUM(NEWID())) % 4 = 2 THEN 'Código OTP generado'
             ELSE 'Actualización de política de privacidad' END,
        CASE WHEN ABS(CHECKSUM(NEWID())) % 4 = 0 THEN 'Se realizó una transacción de débito en su cuenta.'
             WHEN ABS(CHECKSUM(NEWID())) % 4 = 1 THEN 'Tiene un mensaje nuevo en su bandeja del portal.'
             WHEN ABS(CHECKSUM(NEWID())) % 4 = 2 THEN 'Utilice este código OTP dentro de los próximos 15 minutos.'
             ELSE 'Le recordamos revisar las nuevas políticas de datos personales.' END,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 300, @Hoy),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 400, @Hoy),
        'notification-system',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 100, @Hoy),
        'system'
    FROM seguridad.Usuario u
    WHERE u.Estado = 1;

    ------------------------------------------------------------
    -- 6️⃣ PREFERENCIAS DE NOTIFICACIÓN
    ------------------------------------------------------------
    INSERT INTO canales.PreferenciaNotificacion (UsuarioId, CanalCodigo, Habilitado, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        u.UsuarioId,
        CASE WHEN ABS(CHECKSUM(NEWID())) % 2 = 0 THEN 'MOB' ELSE 'WEB' END,
        CASE WHEN ABS(CHECKSUM(NEWID())) % 10 = 0 THEN 0 ELSE 1 END,
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 500, @Hoy),
        'user-pref',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 150, @Hoy),
        'system'
    FROM seguridad.Usuario u
    WHERE u.Estado = 1;

    ------------------------------------------------------------
    -- 7️⃣ INTENTOS DE INGRESO (fallidos y exitosos)
    ------------------------------------------------------------
    INSERT INTO canales.IntentoIngreso (UsuarioId, UsuarioNombre, Exito, IntentadoEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        TOP 1200 u.UsuarioId,
        u.UsuarioNombre,
        CASE WHEN ABS(CHECKSUM(NEWID())) % 5 = 0 THEN 0 ELSE 1 END,
        DATEADD(MINUTE, -ABS(CHECKSUM(NEWID())) % 60000, @Hoy),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 600, @Hoy),
        'login-monitor',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 30, @Hoy),
        'system'
    FROM seguridad.Usuario u
    WHERE u.Estado = 1
    ORDER BY NEWID();

    ------------------------------------------------------------
    -- 8️⃣ SUSCRIPCIONES WEBHOOK
    ------------------------------------------------------------
    INSERT INTO canales.SuscripcionWebhook (TargetUrl, NombreEvento, Secret, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
    ('https://api.bancodb.com/webhooks/alerta', 'Transaccion.Creada', 'SECRET1', 1, NEWID(), '2023-01-10', 'api-service', '2025-01-05', 'system'),
    ('https://api.bancodb.com/webhooks/cliente', 'Cliente.Creado', 'SECRET2', 1, NEWID(), '2023-04-20', 'api-service', '2025-02-14', 'system'),
    ('https://api.bancodb.com/webhooks/pago', 'Pago.Realizado', 'SECRET3', 1, NEWID(), '2023-07-18', 'api-service', '2024-12-21', 'system');

    ------------------------------------------------------------
    -- 9️⃣ EVENTOS WEBHOOK (fechas coherentes)
    ------------------------------------------------------------
    INSERT INTO canales.EventoWebhook (SubscriptionId, NombreEvento, Payload, EntregadoEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        TOP 80 s.WebhookSubscriptionId,
        s.NombreEvento,
        CONCAT('{ "evento": "', s.NombreEvento, '", "resultado": "OK", "fecha": "', CONVERT(VARCHAR, @Hoy, 23), '" }'),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 60, @Hoy),
        1,
        NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 90, @Hoy),
        'webhook-service',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 30, @Hoy),
        'system'
    FROM canales.SuscripcionWebhook s;

    ------------------------------------------------------------
    PRINT('✅ CARGA COMPLETA Y REALISTA DEL ESQUEMA CANALES FINALIZADA (2022–2025)');
END;
GO

-- 🔹 Ejecutar
EXEC canales.sp_poblar_canales_realista;
GO

USE BancoDB;
GO

IF OBJECT_ID('seguridad.sp_poblar_seguridad') IS NOT NULL
    DROP PROCEDURE seguridad.sp_poblar_seguridad;
GO

CREATE PROCEDURE seguridad.sp_poblar_seguridad
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA CORREGIDA DEL ESQUEMA SEGURIDAD ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM seguridad.Sesion;
    DELETE FROM seguridad.UsuarioRol;
    DELETE FROM seguridad.RolPermiso;
    DELETE FROM seguridad.LlaveApi;
    DELETE FROM seguridad.ClienteApi;
    DELETE FROM seguridad.Usuario;
    DELETE FROM seguridad.Rol;
    DELETE FROM seguridad.Permiso;

    ------------------------------------------------------------
    -- 1️⃣ PERMISOS BÁSICOS
    ------------------------------------------------------------
    INSERT INTO seguridad.Permiso
        (Codigo, Descripcion, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('USR_CREAR', 'Crear usuarios del sistema', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'),
        ('USR_EDITAR', 'Editar usuarios del sistema', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'),
        ('USR_ELIMINAR', 'Eliminar usuarios del sistema', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'),
        ('CLI_CONSULTAR', 'Consultar información de clientes', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'),
        ('MOV_AUTORIZAR', 'Autorizar movimientos contables', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'),
        ('API_GESTIONAR', 'Gestionar acceso a clientes API', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'),
        ('AUDITORIA', 'Visualizar registros de auditoría', 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system');

    ------------------------------------------------------------
    -- 2️⃣ ROLES
    ------------------------------------------------------------
    INSERT INTO seguridad.Rol
        (Codigo, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('ADMIN', 'Administrador General', 1, NEWID(), '2022-01-01', 'admin', '2024-01-01', 'system'),
        ('ANALISTA', 'Analista Financiero', 1, NEWID(), '2022-05-01', 'admin', '2024-01-05', 'system'),
        ('CAJERO', 'Cajero Bancario', 1, NEWID(), '2022-07-01', 'admin', '2024-01-15', 'system'),
        ('CLIENTE', 'Cliente Externo', 1, NEWID(), '2022-09-01', 'admin', '2024-01-20', 'system'),
        ('AUDITOR', 'Auditor Interno', 1, NEWID(), '2023-01-01', 'admin', '2024-02-01', 'system');

    ------------------------------------------------------------
    -- 3️⃣ RELACIÓN ROL - PERMISO
    ------------------------------------------------------------
    INSERT INTO seguridad.RolPermiso
        (RolId, PermisoId, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT r.RolId, p.PermisoId, 1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM seguridad.Rol r
    CROSS JOIN seguridad.Permiso p
    WHERE r.Codigo IN ('ADMIN','ANALISTA','CAJERO','AUDITOR');

    ------------------------------------------------------------
    -- 4️⃣ USUARIOS (empleados y clientes)
    ------------------------------------------------------------
    -- 🔸 Empleados internos con usuario único (sin duplicados)
    INSERT INTO seguridad.Usuario
        (UsuarioNombre, Correo, HashContrasena, Sal, UltimoIngresoEn,
         ClienteId, EmpleadoId, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT(
            LOWER(REPLACE(e.Nombres,' ','')), '.', 
            LOWER(REPLACE(e.Apellidos,' ','')), '.', 
            CAST(e.EmpleadoId AS VARCHAR(5))
        ) AS UsuarioNombre,
        CONCAT(
            LOWER(REPLACE(e.Nombres,' ','')), '.', 
            LOWER(REPLACE(e.Apellidos,' ','')), '.', 
            CAST(e.EmpleadoId AS VARCHAR(5)), '@banco.com'
        ) AS Correo,
        CONVERT(VARBINARY(256), HASHBYTES('SHA2_256', CONCAT(e.Nombres, e.Apellidos, '123'))),
        CONVERT(VARBINARY(256), HASHBYTES('SHA1', CONCAT(e.Apellidos, e.EmpleadoId))),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()),
        NULL, e.EmpleadoId,
        1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM nucleo.Empleado e;

    -- 🔹 Clientes externos (100 primeros)
    INSERT INTO seguridad.Usuario
        (UsuarioNombre, Correo, HashContrasena, Sal, UltimoIngresoEn,
         ClienteId, EmpleadoId, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('cliente', c.ClienteId),
        CONCAT('cliente', c.ClienteId, '@mail.com'),
        CONVERT(VARBINARY(256), HASHBYTES('SHA2_256', CONCAT('cliente', c.ClienteId, 'pwd'))),
        CONVERT(VARBINARY(256), HASHBYTES('SHA1', CAST(c.ClienteId AS NVARCHAR(10)))),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%400, GETDATE()),
        c.ClienteId, NULL,
        1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM nucleo.Cliente c
    WHERE c.ClienteId <= 100;

    ------------------------------------------------------------
    -- 5️⃣ ASIGNACIÓN DE ROLES
    ------------------------------------------------------------
    INSERT INTO seguridad.UsuarioRol
        (UsuarioId, RolId, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT u.UsuarioId, 
           CASE 
                WHEN u.EmpleadoId IS NOT NULL AND u.Correo LIKE '%banco.com%' THEN (SELECT TOP 1 RolId FROM seguridad.Rol WHERE Codigo='ADMIN')
                WHEN u.EmpleadoId IS NOT NULL THEN (SELECT TOP 1 RolId FROM seguridad.Rol WHERE Codigo='ANALISTA')
                WHEN u.ClienteId IS NOT NULL THEN (SELECT TOP 1 RolId FROM seguridad.Rol WHERE Codigo='CLIENTE')
           END,
           1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM seguridad.Usuario u;

    ------------------------------------------------------------
    -- 6️⃣ SESIONES
    ------------------------------------------------------------
    INSERT INTO seguridad.Sesion
        (UsuarioId, Token, EmitidoEn, ExpiraEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        u.UsuarioId,
        CONVERT(VARBINARY(256), HASHBYTES('SHA2_256', CAST(NEWID() AS NVARCHAR(50)))),
        GETDATE(),
        DATEADD(DAY, 30, GETDATE()),
        1, NEWID(), GETDATE(), 'system', GETDATE(), 'system'
    FROM seguridad.Usuario u
    WHERE u.Estado = 1;

    ------------------------------------------------------------
    -- 7️⃣ CLIENTES API Y LLAVES
    ------------------------------------------------------------
    INSERT INTO seguridad.ClienteApi
        (Nombre, ClienteId, HashSecretoCliente, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('APICliente-', c.ClienteId),
        c.ClienteId,
        CONVERT(VARBINARY(256), HASHBYTES('SHA2_256', CONCAT('secret', c.ClienteId))),
        1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM nucleo.Cliente c
    WHERE c.ClienteId <= 10;

    INSERT INTO seguridad.LlaveApi
        (ApiClientId, HashLlave, ExpiraEn, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        ca.ApiClientId,
        CONVERT(VARBINARY(256), HASHBYTES('SHA2_256', CONCAT('key', ca.ApiClientId))),
        DATEADD(YEAR, 1, GETDATE()),
        1, NEWID(), GETDATE(), 'admin', GETDATE(), 'system'
    FROM seguridad.ClienteApi ca;

    COMMIT;
    PRINT('✅ CARGA COMPLETA DEL ESQUEMA SEGURIDAD FINALIZADA SIN ERRORES.');
END;
GO

-- Ejecutar
EXEC seguridad.sp_poblar_seguridad;
GO

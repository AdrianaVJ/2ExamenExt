USE BancoDB;
GO

IF OBJECT_ID('nucleo.sp_poblar_nucleo') IS NOT NULL
    DROP PROCEDURE nucleo.sp_poblar_nucleo;
GO

CREATE PROCEDURE nucleo.sp_poblar_nucleo
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA: NUCLEO ===');

    BEGIN TRAN;

    ------------------------------------------------------------
    -- LIMPIEZA PREVIA (orden inverso)
    ------------------------------------------------------------
    DELETE FROM nucleo.HistorialEstadoCuenta;
    DELETE FROM nucleo.SaldoCuenta;
    DELETE FROM nucleo.TitularCuenta;
    DELETE FROM nucleo.Cuenta;
    DELETE FROM nucleo.Relacion;
    DELETE FROM nucleo.TelefonoCliente;
    DELETE FROM nucleo.DireccionCliente;
    DELETE FROM nucleo.Cliente;
    DELETE FROM nucleo.Persona;
    DELETE FROM nucleo.Organizacion;
    DELETE FROM nucleo.Empleado;
    DELETE FROM nucleo.Sucursal;
    DELETE FROM nucleo.ProductoParametro;
    DELETE FROM nucleo.Producto;

    ------------------------------------------------------------
    -- 1️⃣ SUCURSALES (una por ciudad)
    ------------------------------------------------------------
    INSERT INTO nucleo.Sucursal (Codigo, Nombre, CiudadId, DireccionLinea1, DireccionLinea2,
                                 Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('SUC', RIGHT('00'+CAST(ROW_NUMBER() OVER(ORDER BY CiudadId) AS VARCHAR(2)),2)),
        CONCAT('Sucursal ', Nombre),
        CiudadId,
        CONCAT('Av. Central #', CiudadId * 10),
        NULL,
        1, NEWID(),
        '2022-01-10','admin','2024-01-15','admin'
    FROM referencial.Ciudad;

    ------------------------------------------------------------
    -- 2️⃣ EMPLEADOS (3 por sucursal)
    ------------------------------------------------------------
    INSERT INTO nucleo.Empleado (SucursalId, Nombres, Apellidos, Correo, Telefono, FechaContratacion,
                                 Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        s.SucursalId,
        CONCAT('Empleado_', s.Codigo, '_', n.v),
        CONCAT('Apellido', n.v),
        CONCAT('empleado', s.SucursalId, n.v, '@banco.com'),
        CONCAT('+5917', RIGHT('000000'+CAST(ABS(CHECKSUM(NEWID()))%999999 AS VARCHAR(6)),6)),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1200, GETDATE()),
        1, NEWID(),
        '2022-02-10','admin','2024-01-10','admin'
    FROM nucleo.Sucursal s
    CROSS APPLY (SELECT 1 AS v UNION ALL SELECT 2 UNION ALL SELECT 3) n;

    ------------------------------------------------------------
    -- 3️⃣ PRODUCTOS Y PARÁMETROS
    ------------------------------------------------------------
    INSERT INTO nucleo.Producto (Codigo, Nombre, Categoria, MonedaId, Estado,
                                 IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('PROD', RIGHT('00'+CAST(ROW_NUMBER() OVER(ORDER BY MonedaId) AS VARCHAR(2)),2)),
        CONCAT('Cuenta ', Nombre),
        'CUENTA',
        MonedaId,
        1, NEWID(),
        '2022-03-01','admin','2024-01-15','admin'
    FROM referencial.Moneda;

    INSERT INTO nucleo.ProductoParametro (ProductoId, ParamNombre, ParamValue, Estado,
                                          IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        p.ProductoId,
        'TasaInteres',
        CAST(ROUND(RAND(CHECKSUM(NEWID()))*5 + 1,2) AS VARCHAR(10)),
        1, NEWID(),
        '2022-03-01','admin','2024-01-15','admin'
    FROM nucleo.Producto p;

    ------------------------------------------------------------
    -- 4️⃣ PERSONAS (800)
    ------------------------------------------------------------
    DECLARE @totalPersonas INT = 800;
    DECLARE @i INT = 1;
    WHILE @i <= @totalPersonas
    BEGIN
        INSERT INTO nucleo.Persona (Nombres, SegundoNombre, Apellidos, FechaNacimiento, Genero,
                                    NacionalidadPaisId, IdNacional, Estado,
                                    IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
        VALUES (
            CONCAT('Nombre', @i),
            CASE WHEN @i%3=0 THEN 'Maria' ELSE 'Andres' END,
            CONCAT('Apellido', @i),
            DATEADD(YEAR, - (18 + (@i % 40)), GETDATE()),
            CASE WHEN @i%2=0 THEN 'M' ELSE 'F' END,
            (SELECT TOP 1 PaisId FROM referencial.Pais ORDER BY NEWID()),
            CAST(1000000 + @i AS NVARCHAR(20)),
            1, NEWID(),
            '2022-04-01','admin','2024-01-10','admin'
        );
        SET @i += 1;
    END;

    ------------------------------------------------------------
    -- 5️⃣ ORGANIZACIONES (200)
    ------------------------------------------------------------
    DECLARE @totalOrg INT = 200;
    SET @i = 1;
    WHILE @i <= @totalOrg
    BEGIN
        INSERT INTO nucleo.Organizacion (RazonSocial, NombreComercial, NIT, IndustriaId, PaisId,
                                         FechaRegistro, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
        VALUES (
            CONCAT('Empresa ', @i),
            CONCAT('Comercial ', @i),
            CAST(1000000000 + @i AS NVARCHAR(20)),
            (SELECT TOP 1 IndustriaId FROM referencial.Industria ORDER BY NEWID()),
            (SELECT TOP 1 PaisId FROM referencial.Pais ORDER BY NEWID()),
            DATEADD(DAY, -(@i%2000), GETDATE()),
            1, NEWID(),
            '2022-04-10','admin','2024-01-10','admin'
        );
        SET @i += 1;
    END;

    ------------------------------------------------------------
    -- 6️⃣ CLIENTES (referencia a Persona u Organizacion)
    ------------------------------------------------------------
    INSERT INTO nucleo.Cliente (TipoCliente, PersonaId, OrganizacionId, RiskGradeId, EstadoKYC,
                                AltaEn, SucursalPrincipalId, Estado,
                                IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        'Persona',
        p.PersonaId,
        NULL,
        (SELECT TOP 1 RiskGradeId FROM referencial.GradoRiesgo ORDER BY NEWID()),
        CASE WHEN p.PersonaId%5=0 THEN 'Pendiente' ELSE 'Aprobado' END,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%800, GETDATE()),
        (SELECT TOP 1 SucursalId FROM nucleo.Sucursal ORDER BY NEWID()),
        1, NEWID(),
        '2022-05-01','admin','2024-01-15','admin'
    FROM nucleo.Persona p;

    INSERT INTO nucleo.Cliente (TipoCliente, PersonaId, OrganizacionId, RiskGradeId, EstadoKYC,
                                AltaEn, SucursalPrincipalId, Estado,
                                IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        'Organizacion',
        NULL,
        o.OrganizacionId,
        (SELECT TOP 1 RiskGradeId FROM referencial.GradoRiesgo ORDER BY NEWID()),
        CASE WHEN o.OrganizacionId%4=0 THEN 'Pendiente' ELSE 'Aprobado' END,
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%800, GETDATE()),
        (SELECT TOP 1 SucursalId FROM nucleo.Sucursal ORDER BY NEWID()),
        1, NEWID(),
        '2022-05-01','admin','2024-01-15','admin'
    FROM nucleo.Organizacion o;

    ------------------------------------------------------------
    -- 7️⃣ DIRECCIONES Y TELÉFONOS
    ------------------------------------------------------------
    INSERT INTO nucleo.DireccionCliente (ClienteId, TipoDireccion, Linea1, Linea2, CiudadId,
                                         CodigoPostal, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        c.ClienteId,
        CASE WHEN c.ClienteId%2=0 THEN 'DOMICILIO' ELSE 'OFICINA' END,
        CONCAT('Calle ', c.ClienteId, ' #', (c.ClienteId%500)+10),
        NULL,
        (SELECT TOP 1 CiudadId FROM referencial.Ciudad ORDER BY NEWID()),
        RIGHT('0000'+CAST(1000 + (c.ClienteId%9000) AS VARCHAR(4)),4),
        1, NEWID(),
        '2022-06-01','admin','2024-01-10','admin'
    FROM nucleo.Cliente c;

    INSERT INTO nucleo.TelefonoCliente (ClienteId, TipoTelefono, TelefonoNumero, EsPrincipal, Estado,
                                        IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        c.ClienteId,
        CASE WHEN c.ClienteId%2=0 THEN 'Móvil' ELSE 'Fijo' END,
        CONCAT('+5917', RIGHT('000000'+CAST(ABS(CHECKSUM(NEWID()))%999999 AS VARCHAR(6)),6)),
        CASE WHEN c.ClienteId%3=0 THEN 1 ELSE 0 END,
        1, NEWID(),
        '2022-06-10','admin','2024-01-12','admin'
    FROM nucleo.Cliente c;

    ------------------------------------------------------------
    -- 8️⃣ CUENTAS (1–3 por cliente)
    ------------------------------------------------------------
    DECLARE @ClienteId INT;
    DECLARE cur CURSOR FOR SELECT ClienteId FROM nucleo.Cliente;
    OPEN cur;
    FETCH NEXT FROM cur INTO @ClienteId;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @numCuentas INT = 1 + ABS(CHECKSUM(NEWID())) % 3;
        DECLARE @n INT = 1;
        WHILE @n <= @numCuentas
        BEGIN
            DECLARE @CuentaId INT;
            INSERT INTO nucleo.Cuenta (NumeroCuenta, ProductoId, MonedaId, AbiertoEn, CerradoEn, Estado,
                                       IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES (
                CONCAT('CTA', RIGHT('0000000000'+CAST(ABS(CHECKSUM(NEWID()))%10000000000 AS VARCHAR(10)),10)),
                (SELECT TOP 1 ProductoId FROM nucleo.Producto ORDER BY NEWID()),
                (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
                DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1200, GETDATE()),
                NULL,
                1, NEWID(),
                '2022-07-01','admin','2024-01-10','admin'
            );

            SET @CuentaId = SCOPE_IDENTITY();

            INSERT INTO nucleo.TitularCuenta (CuentaId, ClienteId, RolTitular, Estado,
                                              IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES (@CuentaId, @ClienteId, 'PROPIETARIO', 1, NEWID(),
                    '2022-07-02','admin','2024-01-12','admin');

            INSERT INTO nucleo.SaldoCuenta (CuentaId, FechaCorte, Disponible, Contable, RetencionMonto,
                                            Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES (@CuentaId, GETDATE(),
                    CAST(RAND(CHECKSUM(NEWID()))*50000 AS DECIMAL(18,2)),
                    CAST(RAND(CHECKSUM(NEWID()))*50000 AS DECIMAL(18,2)),
                    CAST(RAND(CHECKSUM(NEWID()))*500 AS DECIMAL(18,2)),
                    1, NEWID(),
                    '2022-07-05','admin','2024-01-10','admin');

            INSERT INTO nucleo.HistorialEstadoCuenta (CuentaId, DesdeEstado, HastaEstado, CambiadoEn,
                                                      ChangedBy, Motivo, Estado, IdExterno,
                                                      CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES (@CuentaId, 'CREADA', 'ACTIVA', GETDATE(),
                    'system', 'Apertura inicial', 1, NEWID(),
                    '2022-07-05','admin','2024-01-10','admin');

            SET @n += 1;
        END;
        FETCH NEXT FROM cur INTO @ClienteId;
    END;

    CLOSE cur;
    DEALLOCATE cur;

    ------------------------------------------------------------
    -- 9️⃣ RELACIONES ENTRE CLIENTES (representante/apoderado)
    ------------------------------------------------------------
    INSERT INTO nucleo.Relacion (ClienteId, RelacionadoClienteId, RelationType, Estado,
                                 IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 300
        c1.ClienteId,
        c2.ClienteId,
        CASE WHEN c1.ClienteId%2=0 THEN 'APODERADO' ELSE 'REPRESENTANTE' END,
        1, NEWID(),
        '2023-01-10','admin','2024-01-10','admin'
    FROM nucleo.Cliente c1
    CROSS JOIN nucleo.Cliente c2
    WHERE c1.ClienteId <> c2.ClienteId
    ORDER BY NEWID();

    COMMIT;

    PRINT('=== ✅ CARGA COMPLETA DE NUCLEO FINALIZADA ===');
END;
GO

-- Ejecutar
EXEC nucleo.sp_poblar_nucleo;
GO

USE BancoDB;
GO

-- 🔄 Eliminar procedimiento si existe
IF OBJECT_ID('nucleo.sp_poblar_nucleo') IS NOT NULL
    DROP PROCEDURE nucleo.sp_poblar_nucleo;
GO

CREATE PROCEDURE nucleo.sp_poblar_nucleo
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    PRINT('=== INICIO DE CARGA REALISTA Y COHERENTE DEL ESQUEMA NUCLEO ===');
    BEGIN TRAN;

    ------------------------------------------------------------
    -- 🔹 DECLARACIÓN GLOBAL DE VARIABLES
    ------------------------------------------------------------
    DECLARE 
        @i INT,
        @ClienteId INT,
        @CuentaId INT,
        @n INT,
        @AbiertoEn DATE,
        @Creado DATE,
        @Modif DATE,
        @nombre NVARCHAR(50),
        @apellido NVARCHAR(50),
        @segundo NVARCHAR(50),
        @genero CHAR(1);

    ------------------------------------------------------------
    -- 🔹 LIMPIEZA PREVIA
    ------------------------------------------------------------
    EXEC sp_MSforeachtable 'ALTER TABLE ? NOCHECK CONSTRAINT ALL';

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

    EXEC sp_MSforeachtable 'ALTER TABLE ? WITH CHECK CHECK CONSTRAINT ALL';

    ------------------------------------------------------------
    -- 1️⃣ SUCURSALES
    ------------------------------------------------------------
    INSERT INTO nucleo.Sucursal (Codigo, Nombre, CiudadId, DireccionLinea1, DireccionLinea2,
                                 Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        CONCAT('SUC', RIGHT('00'+CAST(ROW_NUMBER() OVER(ORDER BY CiudadId) AS VARCHAR(2)),2)),
        CONCAT('Sucursal ', Nombre),
        CiudadId,
        CONCAT('Av. ', LEFT(Nombre,12), ' #', (CiudadId*10)+100),
        NULL,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1000, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%300, GETDATE()), 'system'
    FROM referencial.Ciudad;

    ------------------------------------------------------------
    -- 2️⃣ EMPLEADOS
    ------------------------------------------------------------
    DECLARE @empleados TABLE (Nombre NVARCHAR(50), Apellido NVARCHAR(50));
    INSERT INTO @empleados VALUES
    ('Carlos','Gómez'),('Lucía','Rojas'),('Jorge','Molina'),
    ('Patricia','Suárez'),('Andrés','Fernández'),('Sofía','García'),
    ('Raúl','Vargas'),('Gabriela','Torrez'),('Mario','Castro'),
    ('Daniela','López');

    INSERT INTO nucleo.Empleado (SucursalId, Nombres, Apellidos, Correo, Telefono, FechaContratacion,
                                 Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        s.SucursalId,
        e.Nombre,
        e.Apellido,
        CONCAT(LOWER(e.Nombre), '.', LOWER(e.Apellido), '.', RIGHT('00'+CAST(s.SucursalId AS VARCHAR(2)),2),
               '.', CAST(ABS(CHECKSUM(NEWID()))%1000 AS VARCHAR(3)), '@banco.com'),
        CONCAT('+5917', RIGHT('000000'+CAST(ABS(CHECKSUM(NEWID()))%999999 AS VARCHAR(6)),6)),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1200, GETDATE()),
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%200, GETDATE()), 'system'
    FROM nucleo.Sucursal s
    CROSS JOIN @empleados e;

    ------------------------------------------------------------
    -- 3️⃣ PRODUCTOS
    ------------------------------------------------------------
    INSERT INTO nucleo.Producto (Codigo, Nombre, Categoria, MonedaId, Estado,
                                 IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 'AHO01','Cuenta de Ahorro','AHORRO',
           (SELECT TOP 1 MonedaId FROM referencial.Moneda WHERE Codigo='BOB'),
           1,NEWID(),'2022-03-01','admin','2024-01-15','system'
    UNION ALL
    SELECT 'COR01','Cuenta Corriente','CORRIENTE',
           (SELECT TOP 1 MonedaId FROM referencial.Moneda WHERE Codigo='USD'),
           1,NEWID(),'2022-03-05','admin','2024-01-20','system'
    UNION ALL
    SELECT 'PFI01','Depósito a Plazo Fijo','PLAZO_FIJO',
           (SELECT TOP 1 MonedaId FROM referencial.Moneda WHERE Codigo='BOB'),
           1,NEWID(),'2022-03-10','admin','2024-01-25','system';

    ------------------------------------------------------------
    -- 4️⃣ PRODUCTO PARÁMETROS
    ------------------------------------------------------------
    INSERT INTO nucleo.ProductoParametro (ProductoId, ParamNombre, ParamValue, Estado,
                                          IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        ProductoId,
        'TasaInteres',
        CASE Categoria WHEN 'AHORRO' THEN '1.5%' WHEN 'PLAZO_FIJO' THEN '4.2%' ELSE '0%' END,
        1, NEWID(),
        '2022-03-01','admin','2024-02-10','system'
    FROM nucleo.Producto;

    ------------------------------------------------------------
    -- 5️⃣ PERSONAS (más de 60 nombres)
    ------------------------------------------------------------
    DECLARE @nombresM TABLE (nombre NVARCHAR(50));
    INSERT INTO @nombresM VALUES 
    ('Carlos'),('Jorge'),('Luis'),('Fernando'),('Miguel'),('Andrés'),('Pablo'),('Eduardo'),('Ricardo'),('Javier'),
    ('Rodrigo'),('Martín'),('Sergio'),('Adrián'),('Hugo'),('Nelson'),('Rubén'),('Esteban'),('Oscar'),('Raúl'),
    ('Ignacio'),('Manuel'),('Víctor'),('César'),('Antonio'),('Jaime'),('Héctor'),('Germán'),('Fabián'),('Julio');

    DECLARE @nombresF TABLE (nombre NVARCHAR(50));
    INSERT INTO @nombresF VALUES 
    ('María'),('Ana'),('Laura'),('Carla'),('Patricia'),('Gabriela'),('Sofía'),('Daniela'),('Paola'),('Lucía'),
    ('Alejandra'),('Beatriz'),('Claudia'),('Verónica'),('Lorena'),('Rocío'),('Natalia'),('Fernanda'),('Camila'),('Isabel'),
    ('Mónica'),('Liliana'),('Silvia'),('Valeria'),('Noelia'),('Cecilia'),('Tatiana'),('Carolina'),('Brenda'),('Adriana');

    DECLARE @apellidos TABLE (apellido NVARCHAR(50));
    INSERT INTO @apellidos VALUES 
    ('González'),('Rodríguez'),('Pérez'),('Gómez'),('Fernández'),
    ('López'),('Sánchez'),('Ramírez'),('Vargas'),('Castro'),
    ('Torrez'),('Molina'),('Suárez'),('Rojas'),('Méndez'),
    ('Morales'),('Gutiérrez'),('Flores'),('Ortiz'),('Rivera');

    SET @i = 1;
    WHILE @i <= 800
    BEGIN
        SET @genero = CASE WHEN @i%2=0 THEN 'M' ELSE 'F' END;
        IF @genero='M' SELECT TOP 1 @nombre = nombre FROM @nombresM ORDER BY NEWID();
        ELSE SELECT TOP 1 @nombre = nombre FROM @nombresF ORDER BY NEWID();
        SELECT TOP 1 @apellido = apellido FROM @apellidos ORDER BY NEWID();
        SET @segundo = NULL;
        IF RAND(CHECKSUM(NEWID())) > 0.5 SELECT TOP 1 @segundo = nombre FROM @nombresF ORDER BY NEWID();
        SET @Creado = DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE());
        SET @Modif = DATEADD(DAY, ABS(CHECKSUM(NEWID()))%150, @Creado);

        INSERT INTO nucleo.Persona (Nombres, SegundoNombre, Apellidos, FechaNacimiento, Genero,
                                    NacionalidadPaisId, IdNacional, Estado, IdExterno,
                                    CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
        VALUES (
            @nombre, @segundo, @apellido,
            DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%18250, '2005-01-01'),
            @genero,
            (SELECT TOP 1 PaisId FROM referencial.Pais ORDER BY NEWID()),
            CAST(1000000 + @i AS NVARCHAR(20)),
            1, NEWID(),
            @Creado, 'admin', @Modif, 'system'
        );
        SET @i += 1;
    END;

    ------------------------------------------------------------
    -- 6️⃣ ORGANIZACIONES
    ------------------------------------------------------------
    DECLARE @orgNombres TABLE (Razon NVARCHAR(100), Comercial NVARCHAR(100));
    INSERT INTO @orgNombres VALUES
    ('Constructora Andina S.R.L.','Andina Construcciones'),
    ('Farmacia Vida Plena','Vida Plena'),
    ('Agropecuaria El Trigal','El Trigal'),
    ('Transportes Cóndor','TransCondor'),
    ('Supermercado Sol','Sol Market'),
    ('Consultora Innovatech','Innovatech'),
    ('Textiles La Paz','Textil LPZ'),
    ('Hotel Las Palmeras','Palmeras'),
    ('Panadería San Jorge','San Jorge'),
    ('Distribuidora Cruz','Distribuciones Cruz');

    SET @i = 1;
    WHILE @i <= 200
    BEGIN
        SET @Creado = DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%900, GETDATE());
        SET @Modif = DATEADD(DAY, ABS(CHECKSUM(NEWID()))%100, @Creado);

        INSERT INTO nucleo.Organizacion (RazonSocial, NombreComercial, NIT, IndustriaId, PaisId,
                                         FechaRegistro, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
        SELECT TOP 1
            Razon, Comercial,
            CAST(50000000+@i AS NVARCHAR(20)),
            (SELECT TOP 1 IndustriaId FROM referencial.Industria ORDER BY NEWID()),
            (SELECT TOP 1 PaisId FROM referencial.Pais ORDER BY NEWID()),
            DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%1000, GETDATE()),
            1, NEWID(),
            @Creado,'admin',@Modif,'system'
        FROM @orgNombres ORDER BY NEWID();
        SET @i += 1;
    END;

    ------------------------------------------------------------
    -- 7️⃣ CLIENTES, CUENTAS, SALDOS E HISTORIAL
    ------------------------------------------------------------
    INSERT INTO nucleo.Cliente (TipoCliente, PersonaId, OrganizacionId, RiskGradeId, EstadoKYC,
                                AltaEn, SucursalPrincipalId, Estado, IdExterno,
                                CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 'Persona', p.PersonaId, NULL,
           (SELECT TOP 1 RiskGradeId FROM referencial.GradoRiesgo ORDER BY NEWID()),
           'Aprobado',
           DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%700, GETDATE()),
           (SELECT TOP 1 SucursalId FROM nucleo.Sucursal ORDER BY NEWID()),
           1, NEWID(),
           DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%800, GETDATE()), 'admin',
           DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'system'
    FROM nucleo.Persona p
    UNION ALL
    SELECT 'Organizacion', NULL, o.OrganizacionId,
           (SELECT TOP 1 RiskGradeId FROM referencial.GradoRiesgo ORDER BY NEWID()),
           'Aprobado',
           DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%700, GETDATE()),
           (SELECT TOP 1 SucursalId FROM nucleo.Sucursal ORDER BY NEWID()),
           1, NEWID(),
           DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%800, GETDATE()), 'admin',
           DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'system'
    FROM nucleo.Organizacion o;

    DECLARE cur CURSOR FOR SELECT ClienteId FROM nucleo.Cliente;
    OPEN cur;
    FETCH NEXT FROM cur INTO @ClienteId;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @n = 1 + ABS(CHECKSUM(NEWID())) % 3;

        WHILE @n > 0
        BEGIN
            SET @AbiertoEn = DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 1000, GETDATE());
            SET @Creado = DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 30, @AbiertoEn);
            SET @Modif = DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 60, @Creado);

            INSERT INTO nucleo.Cuenta (NumeroCuenta, ProductoId, MonedaId, AbiertoEn, CerradoEn, Estado,
                                       IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES (
                CONCAT('CTA', RIGHT('0000000000' + CAST(ABS(CHECKSUM(NEWID())) % 10000000000 AS VARCHAR(10)), 10)),
                (SELECT TOP 1 ProductoId FROM nucleo.Producto ORDER BY NEWID()),
                (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
                @AbiertoEn,
                NULL,
                1, NEWID(),
                @Creado, 'admin', @Modif, 'system'
            );

            SET @CuentaId = SCOPE_IDENTITY();

            INSERT INTO nucleo.TitularCuenta (CuentaId, ClienteId, RolTitular, Estado,
                                              IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES (@CuentaId, @ClienteId, 'PROPIETARIO', 1, NEWID(),
                    @Creado, 'admin', @Modif, 'system');

            INSERT INTO nucleo.SaldoCuenta (CuentaId, FechaCorte, Disponible, Contable, RetencionMonto,
                                            Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            SELECT 
                @CuentaId,
                DATEADD(DAY, -ABS(CHECKSUM(NEWID())) % 30, GETDATE()),
                CAST(ROUND((RAND(CHECKSUM(NEWID())) * 70000) + 500, 2) AS DECIMAL(18, 2)),
                CAST(ROUND((RAND(CHECKSUM(NEWID())) * 75000) + 1000, 2) AS DECIMAL(18, 2)),
                CAST(ROUND((RAND(CHECKSUM(NEWID())) * 1500), 2) AS DECIMAL(18, 2)),
                CASE WHEN @AbiertoEn < DATEADD(YEAR, -1, GETDATE()) THEN 1
                     WHEN @AbiertoEn < DATEADD(MONTH, -3, GETDATE()) THEN 2
                     ELSE 3 END,
                NEWID(), @Creado, 'admin', @Modif, 'system';

            INSERT INTO nucleo.HistorialEstadoCuenta (CuentaId, DesdeEstado, HastaEstado, CambiadoEn,
                                                      ChangedBy, Motivo, Estado, IdExterno,
                                                      CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
            VALUES (
                @CuentaId, 'CREADA', 'ACTIVA',
                DATEADD(DAY, ABS(CHECKSUM(NEWID())) % 30, @Creado),
                'system', 'Apertura inicial',
                1, NEWID(), @Creado, 'admin', @Modif, 'system'
            );

            SET @n -= 1;
        END;

        FETCH NEXT FROM cur INTO @ClienteId;
    END;

    CLOSE cur;
    DEALLOCATE cur;

    ------------------------------------------------------------
    -- 9️⃣ RELACIONES ENTRE CLIENTES
    ------------------------------------------------------------
    INSERT INTO nucleo.Relacion (ClienteId, RelacionadoClienteId, RelationType, Estado,
                                 IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 300
        c1.ClienteId,
        c2.ClienteId,
        CASE WHEN c1.ClienteId%2=0 THEN 'APODERADO' ELSE 'REPRESENTANTE' END,
        1, NEWID(),
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%700, GETDATE()), 'admin',
        DATEADD(DAY, -ABS(CHECKSUM(NEWID()))%100, GETDATE()), 'system'
    FROM nucleo.Cliente c1
    CROSS JOIN nucleo.Cliente c2
    WHERE c1.ClienteId <> c2.ClienteId
    ORDER BY NEWID();

    COMMIT;
    PRINT('✅ CARGA REALISTA Y TEMPORALMENTE COHERENTE DE NUCLEO COMPLETADA.');
END;
GO

-- 🔹 Ejecutar
EXEC nucleo.sp_poblar_nucleo;
GO

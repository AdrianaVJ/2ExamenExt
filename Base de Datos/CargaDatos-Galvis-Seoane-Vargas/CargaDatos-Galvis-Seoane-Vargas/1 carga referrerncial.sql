USE BancoDB;
GO

-- ==========================================================
-- PROCEDIMIENTO: referencial.sp_poblar_referencial
-- OBJETIVO: Poblar catálogos base (Moneda, Pais, Region, Ciudad,
--           Industria, Idioma, TipoDocumento, GradoRiesgo,
--           BusinessCalendar y Holiday)
-- ==========================================================
IF OBJECT_ID('referencial.sp_poblar_referencial') IS NOT NULL
    DROP PROCEDURE referencial.sp_poblar_referencial;
GO

CREATE PROCEDURE referencial.sp_poblar_referencial
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRAN;

    ------------------------------------------------------------
    -- LIMPIEZA (orden: hijas -> padres)
    ------------------------------------------------------------
    IF OBJECT_ID('referencial.Holiday')           IS NOT NULL DELETE FROM referencial.Holiday;
    IF OBJECT_ID('referencial.BusinessCalendar')  IS NOT NULL DELETE FROM referencial.BusinessCalendar;
    IF OBJECT_ID('referencial.Ciudad')            IS NOT NULL DELETE FROM referencial.Ciudad;
    IF OBJECT_ID('referencial.Region')            IS NOT NULL DELETE FROM referencial.Region;

    IF OBJECT_ID('referencial.GradoRiesgo')       IS NOT NULL DELETE FROM referencial.GradoRiesgo;
    IF OBJECT_ID('referencial.TipoDocumento')     IS NOT NULL DELETE FROM referencial.TipoDocumento;
    IF OBJECT_ID('referencial.Industria')         IS NOT NULL DELETE FROM referencial.Industria;
    IF OBJECT_ID('referencial.Idioma')            IS NOT NULL DELETE FROM referencial.Idioma;

    IF OBJECT_ID('referencial.Pais')              IS NOT NULL DELETE FROM referencial.Pais;
    IF OBJECT_ID('referencial.Moneda')            IS NOT NULL DELETE FROM referencial.Moneda;

    ------------------------------------------------------------
    -- MONEDA
    -- Campos: Codigo(CHAR(3)), Nombre, NumericCodigo, MinorUnit, Simbolo, Estado (tinyint)
    ------------------------------------------------------------
    INSERT INTO referencial.Moneda
        (Codigo, Nombre, NumericCodigo, MinorUnit, Simbolo, Estado,
         IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ('BOB','Boliviano',             68, 2, N'Bs', 1, NEWID(), '2022-06-10', 'admin', '2024-02-10', 'admin'),
      ('USD','Dólar Estadounidense', 840, 2, N'$',  1, NEWID(), '2022-08-15', 'admin', '2024-03-01', 'admin'),
      ('EUR','Euro',                 978, 2, N'€',  1, NEWID(), '2023-02-01', 'admin', '2024-01-25', 'admin'),
      ('ARS','Peso Argentino',        32, 2, N'$',  1, NEWID(), '2023-03-04', 'admin', '2024-02-14', 'admin'),
      ('BRL','Real Brasileño',       986, 2, N'R$', 1, NEWID(), '2023-01-11', 'admin', '2024-03-12', 'admin');

    ------------------------------------------------------------
    -- PAIS (usa DefaultMonedaId con sub-consulta)
    -- Campos: Iso2, Iso3, Nombre, TelefonoCodigo, DefaultMonedaId, Estado
    ------------------------------------------------------------
    INSERT INTO referencial.Pais
        (Iso2, Iso3, Nombre, TelefonoCodigo, DefaultMonedaId, Estado,
         IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ('BO','BOL',N'Bolivia',         N'591', (SELECT MonedaId FROM referencial.Moneda WHERE Codigo='BOB'), 1, NEWID(), '2022-05-12','admin','2023-10-04','admin'),
      ('AR','ARG',N'Argentina',       N'54',  (SELECT MonedaId FROM referencial.Moneda WHERE Codigo='ARS'), 1, NEWID(), '2022-11-10','admin','2023-07-02','admin'),
      ('BR','BRA',N'Brasil',          N'55',  (SELECT MonedaId FROM referencial.Moneda WHERE Codigo='BRL'), 1, NEWID(), '2023-04-02','admin','2024-01-28','admin'),
      ('US','USA',N'Estados Unidos',  N'1',   (SELECT MonedaId FROM referencial.Moneda WHERE Codigo='USD'), 1, NEWID(), '2023-01-20','admin','2024-03-11','admin'),
      ('ES','ESP',N'España',          N'34',  (SELECT MonedaId FROM referencial.Moneda WHERE Codigo='EUR'), 1, NEWID(), '2022-10-08','admin','2023-08-12','admin');

    ------------------------------------------------------------
    -- REGION (depende de Pais)
    -- Campos: PaisId, Nombre, Estado
    ------------------------------------------------------------
    INSERT INTO referencial.Region
        (PaisId, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ((SELECT PaisId FROM referencial.Pais WHERE Iso2='BO'), N'Santa Cruz',   1, NEWID(), '2022-09-01','admin','2023-10-12','admin'),
      ((SELECT PaisId FROM referencial.Pais WHERE Iso2='BO'), N'La Paz',       1, NEWID(), '2022-09-01','admin','2023-10-12','admin'),
      ((SELECT PaisId FROM referencial.Pais WHERE Iso2='BO'), N'Cochabamba',   1, NEWID(), '2022-09-01','admin','2023-10-12','admin'),
      ((SELECT PaisId FROM referencial.Pais WHERE Iso2='AR'), N'Buenos Aires', 1, NEWID(), '2023-01-22','admin','2024-02-10','admin'),
      ((SELECT PaisId FROM referencial.Pais WHERE Iso2='BR'), N'São Paulo',    1, NEWID(), '2023-01-22','admin','2024-02-10','admin'),
      ((SELECT PaisId FROM referencial.Pais WHERE Iso2='ES'), N'Madrid',       1, NEWID(), '2023-03-07','admin','2024-04-08','admin');

    ------------------------------------------------------------
    -- CIUDAD (depende de Region)
    -- Campos: RegionId, Nombre, CodigoPostal, Estado
    ------------------------------------------------------------
    INSERT INTO referencial.Ciudad
        (RegionId, Nombre, CodigoPostal, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ((SELECT RegionId FROM referencial.Region WHERE Nombre=N'Santa Cruz'),   N'Santa Cruz de la Sierra', N'SCZ',      1, NEWID(), '2022-10-05','admin','2024-01-10','admin'),
      ((SELECT RegionId FROM referencial.Region WHERE Nombre=N'La Paz'),       N'La Paz',                  N'LPZ',      1, NEWID(), '2022-10-05','admin','2024-01-10','admin'),
      ((SELECT RegionId FROM referencial.Region WHERE Nombre=N'Cochabamba'),   N'Cochabamba',              N'CBA',      1, NEWID(), '2022-10-05','admin','2024-01-10','admin'),
      ((SELECT RegionId FROM referencial.Region WHERE Nombre=N'Buenos Aires'), N'CABA',                    N'1000',     1, NEWID(), '2023-04-01','admin','2024-02-01','admin'),
      ((SELECT RegionId FROM referencial.Region WHERE Nombre=N'São Paulo'),    N'São Paulo',               N'01000-000',1, NEWID(), '2023-04-01','admin','2024-02-01','admin'),
      ((SELECT RegionId FROM referencial.Region WHERE Nombre=N'Madrid'),       N'Madrid',                  N'28001',    1, NEWID(), '2023-04-01','admin','2024-02-01','admin');

    ------------------------------------------------------------
    -- INDUSTRIA
    -- Campos: Codigo, Nombre, Estado
    ------------------------------------------------------------
    INSERT INTO referencial.Industria
        (Codigo, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ('RET', N'Comercio Minorista',   1, NEWID(),'2022-09-01','admin','2023-10-12','admin'),
      ('MNF', N'Manufactura',          1, NEWID(),'2023-01-22','admin','2024-02-10','admin'),
      ('AGR', N'Agroindustria',        1, NEWID(),'2023-05-10','admin','2024-03-14','admin'),
      ('FIN', N'Servicios Financieros',1, NEWID(),'2023-03-30','admin','2024-02-20','admin'),
      ('CON', N'Construcción',         1, NEWID(),'2022-11-19','admin','2023-08-30','admin'),
      ('EDU', N'Educación',            1, NEWID(),'2023-02-12','admin','2024-01-15','admin'),
      ('SAL', N'Salud',                1, NEWID(),'2022-12-28','admin','2024-02-25','admin'),
      ('TEC', N'Tecnología',           1, NEWID(),'2023-03-07','admin','2024-04-08','admin'),
      ('TRN', N'Transporte',           1, NEWID(),'2023-04-19','admin','2024-03-17','admin'),
      ('ENE', N'Energía',              1, NEWID(),'2023-01-03','admin','2024-01-28','admin');

    ------------------------------------------------------------
    -- IDIOMA
    -- Campos: Codigo, Nombre, IsDefault(bit), Estado
    ------------------------------------------------------------
    INSERT INTO referencial.Idioma
        (Codigo, Nombre, IsDefault, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ('es', N'Español',   1, 1, NEWID(), '2022-07-01','admin','2024-01-05','admin'),
      ('en', N'Inglés',    0, 1, NEWID(), '2022-08-01','admin','2024-02-05','admin'),
      ('pt', N'Portugués', 0, 1, NEWID(), '2022-09-01','admin','2024-03-05','admin');

    ------------------------------------------------------------
    -- TIPO DOCUMENTO
    -- Campos: Codigo, Nombre, IsPersonal(bit), Estado
    ------------------------------------------------------------
    INSERT INTO referencial.TipoDocumento
        (Codigo, Nombre, IsPersonal, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ('CI',  N'Cédula de Identidad',              1, 1, NEWID(), '2022-09-15','admin','2023-12-10','admin'),
      ('NIT', N'Número de Identificación Tributaria',0, 1, NEWID(), '2023-02-08','admin','2024-01-30','admin'),
      ('PAS', N'Pasaporte',                        1, 1, NEWID(), '2023-05-19','admin','2024-03-19','admin'),
      ('RUC', N'Registro Único de Contribuyente',  0, 1, NEWID(), '2022-12-22','admin','2024-01-02','admin');

    ------------------------------------------------------------
    -- GRADO DE RIESGO
    -- Campos: Codigo, Nombre, PuntajeMin, PuntajeMax, Estado
    ------------------------------------------------------------
    INSERT INTO referencial.GradoRiesgo
        (Codigo, Nombre, PuntajeMin, PuntajeMax, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ('A', N'Riesgo Muy Bajo',  0,  20, 1, NEWID(),'2022-11-04','admin','2023-10-10','admin'),
      ('B', N'Riesgo Bajo',     21,  40, 1, NEWID(),'2023-02-01','admin','2024-03-10','admin'),
      ('C', N'Riesgo Medio',    41,  60, 1, NEWID(),'2023-03-15','admin','2024-02-15','admin'),
      ('D', N'Riesgo Alto',     61,  80, 1, NEWID(),'2023-04-20','admin','2024-03-30','admin'),
      ('E', N'Riesgo Muy Alto', 81, 100, 1, NEWID(),'2023-05-25','admin','2024-04-15','admin');

    ------------------------------------------------------------
    -- BUSINESS CALENDAR (1 por país)  -> necesario para Holiday
    -- Campos: PaisId, Nombre, Estado
    ------------------------------------------------------------
    INSERT INTO referencial.BusinessCalendar
        (PaisId, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT p.PaisId, CONCAT(N'Calendario ', p.Nombre), 1, NEWID(),
           '2022-07-10','admin','2023-11-20','admin'
    FROM referencial.Pais p;

    ------------------------------------------------------------
    -- HOLIDAY (depende de BusinessCalendar)
    -- Campos: BusinessCalendarId, HolidayFecha, Nombre, Estado
    ------------------------------------------------------------
    -- Ejemplos para Bolivia y España:
    INSERT INTO referencial.Holiday
        (BusinessCalendarId, HolidayFecha, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
      ((SELECT TOP 1 bc.BusinessCalendarId
          FROM referencial.BusinessCalendar bc
          JOIN referencial.Pais p ON p.PaisId = bc.PaisId
         WHERE p.Iso2='BO'),
       '2023-08-06', N'Día de la Independencia de Bolivia', 1, NEWID(), '2023-07-01','admin','2024-01-05','admin'),

      ((SELECT TOP 1 bc.BusinessCalendarId
          FROM referencial.BusinessCalendar bc
          JOIN referencial.Pais p ON p.PaisId = bc.PaisId
         WHERE p.Iso2='ES'),
       '2023-10-12', N'Fiesta Nacional de España', 1, NEWID(), '2023-09-01','admin','2024-01-10','admin');

    COMMIT;
    PRINT('=== ✅ CARGA COMPLETA DEL ESQUEMA REFERENCIAL ===');
END;
GO

-- Ejecutar
EXEC referencial.sp_poblar_referencial;
GO

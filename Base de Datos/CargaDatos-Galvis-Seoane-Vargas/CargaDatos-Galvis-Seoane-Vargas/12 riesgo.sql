USE BancoDB
GO

IF OBJECT_ID('riesgo.sp_poblar_riesgo') IS NOT NULL
    DROP PROCEDURE riesgo.sp_poblar_riesgo
GO

CREATE PROCEDURE riesgo.sp_poblar_riesgo
AS
BEGIN
    SET NOCOUNT ON
    SET XACT_ABORT ON

    PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA RIESGO ===')

    BEGIN TRANSACTION

    ------------------------------------------------------------
    -- LIMPIEZA PREVIA
    ------------------------------------------------------------
    DELETE FROM riesgo.UsoLimite
    DELETE FROM riesgo.PuntajeCredito
    DELETE FROM riesgo.CaracteristicaModeloRiesgo
    DELETE FROM riesgo.ModeloRiesgo
    DELETE FROM riesgo.Limite
    DELETE FROM riesgo.Exposicion
    DELETE FROM riesgo.EvaluacionRiesgo
    DELETE FROM riesgo.Alerta

    ------------------------------------------------------------
    -- 1️⃣ MODELOS DE RIESGO
    ------------------------------------------------------------
    INSERT INTO riesgo.ModeloRiesgo
        (Codigo, Nombre, Version, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('RM001','Modelo Crediticio Minorista','v1.2',1,NEWID(),'2021-03-18','analista_riesgo','2024-12-10','sistemaAML'),
        ('RM002','Modelo de Riesgo PyME','v2.1',1,NEWID(),'2022-06-05','jefe_riesgo','2025-03-12','control_interno'),
        ('RM003','Modelo de Liquidez Institucional','v3.0',1,NEWID(),'2023-02-24','analista_finanzas','2024-10-03','sistemaAML'),
        ('RM004','Modelo Integral ESG','v1.0',1,NEWID(),'2021-11-07','compliance','2025-01-19','supervisor')

    ------------------------------------------------------------
-- 2️⃣ CARACTERÍSTICAS DE LOS MODELOS (UNIQUE NAMES)
------------------------------------------------------------
INSERT INTO riesgo.CaracteristicaModeloRiesgo
    (RiskModelId, FeatureNombre, Weight, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
SELECT 
    rm.RiskModelId,
    'Indicador_' + CHAR(65 + (ROW_NUMBER() OVER(ORDER BY NEWID()) % 26)) 
        + '_' + CAST(rm.RiskModelId AS NVARCHAR(10)) 
        + '_' + CAST(ABS(CHECKSUM(NEWID())) % 100 AS NVARCHAR(3)),
    CAST(ROUND(RAND(CHECKSUM(NEWID())) * 0.7 + 0.1,2) AS DECIMAL(5,2)),
    1, NEWID(),
    DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1200,GETDATE()),
    CASE WHEN RAND()*10<5 THEN 'analista1' ELSE 'modelador' END,
    DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%300,GETDATE()),
    CASE WHEN RAND()*10<4 THEN 'sistemaAML' ELSE 'validador' END
FROM riesgo.ModeloRiesgo rm
CROSS JOIN (SELECT TOP 12 ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n FROM sys.objects) AS x

    ------------------------------------------------------------
    -- 3️⃣ LÍMITES DE CRÉDITO
    ------------------------------------------------------------
    INSERT INTO riesgo.Limite
        (ClienteId, LimiteType, MonedaId, Monto, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 1000
        c.ClienteId,
        CASE 
            WHEN c.ClienteId % 3 = 0 THEN 'CREDITO'
            WHEN c.ClienteId % 3 = 1 THEN 'INVERSION'
            ELSE 'GARANTIA'
        END,
        (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
        CAST((RAND(CHECKSUM(NEWID()))*400000+5000) AS DECIMAL(18,2)),
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1500,GETDATE()),
        CASE WHEN RAND()*10<4 THEN 'analista_credito' ELSE 'sistemaAML' END,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%400,GETDATE()),
        CASE WHEN RAND()*10<6 THEN 'revisor_interno' ELSE 'control_calidad' END
    FROM nucleo.Cliente c

    ------------------------------------------------------------
    -- 4️⃣ USO DE LÍMITES
    ------------------------------------------------------------
    INSERT INTO riesgo.UsoLimite
        (LimiteId, UsedMonto, AFecha, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        l.LimiteId,
        CAST(l.Monto * (RAND(CHECKSUM(NEWID()))*0.9) AS DECIMAL(18,2)),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1000,GETDATE()),
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1200,GETDATE()),
        CASE WHEN RAND()*10<5 THEN 'analista_riesgo' ELSE 'monitor_riesgo' END,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%400,GETDATE()),
        CASE WHEN RAND()*10<5 THEN 'validador' ELSE 'sistemaAML' END
    FROM riesgo.Limite l

    ------------------------------------------------------------
    -- 5️⃣ EXPOSICIÓN AL RIESGO
    ------------------------------------------------------------
    INSERT INTO riesgo.Exposicion
        (ClienteId, MonedaId, Monto, AFecha, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 1000
        c.ClienteId,
        (SELECT TOP 1 MonedaId FROM referencial.Moneda ORDER BY NEWID()),
        CAST((RAND(CHECKSUM(NEWID()))*250000+1000) AS DECIMAL(18,2)),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1100,GETDATE()),
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1200,GETDATE()),
        CASE WHEN RAND()*10<4 THEN 'risk_team' ELSE 'system_auto' END,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%400,GETDATE()),
        CASE WHEN RAND()*10<3 THEN 'review_auto' ELSE 'analista_expo' END
    FROM nucleo.Cliente c

    ------------------------------------------------------------
    -- 6️⃣ EVALUACIÓN DE RIESGO
    ------------------------------------------------------------
    INSERT INTO riesgo.EvaluacionRiesgo
        (ClienteId, AssessmentFecha, RiskGradeId, Notas, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 500
        c.ClienteId,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1300,GETDATE()),
        (SELECT TOP 1 RiskGradeId FROM referencial.GradoRiesgo ORDER BY NEWID()),
        CASE 
            WHEN RAND()*10<3 THEN 'Riesgo bajo, perfil sólido.'
            WHEN RAND()*10<6 THEN 'Riesgo medio, requiere monitoreo.'
            ELSE 'Riesgo alto, seguimiento mensual.'
        END,
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1200,GETDATE()),
        CASE WHEN RAND()*10<4 THEN 'jefe_riesgo' ELSE 'analista3' END,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%300,GETDATE()),
        CASE WHEN RAND()*10<5 THEN 'control_interno' ELSE 'auditor_riesgo' END
    FROM nucleo.Cliente c

    ------------------------------------------------------------
    -- 7️⃣ PUNTAJE DE CRÉDITO
    ------------------------------------------------------------
    INSERT INTO riesgo.PuntajeCredito
        (ClienteId, RiskModelId, CalificadoEn, Puntaje, Estado, IdExterno,
         CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 1000
        c.ClienteId,
        (SELECT TOP 1 RiskModelId FROM riesgo.ModeloRiesgo ORDER BY NEWID()),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%900,GETDATE()),
        100 + ABS(CHECKSUM(NEWID())) % 801,
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1000,GETDATE()),
        CASE WHEN RAND()*10<5 THEN 'score_bot' ELSE 'credit_analyst' END,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%200,GETDATE()),
        CASE WHEN RAND()*10<6 THEN 'system' ELSE 'control_interno' END
    FROM nucleo.Cliente c

    ------------------------------------------------------------
    -- 8️⃣ ALERTAS DE RIESGO
    ------------------------------------------------------------
    INSERT INTO riesgo.Alerta
        (ClienteId, Severidad, Categoria, LevantadaEn, ResueltaEn, Message,
         Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 200
        c.ClienteId,
        CASE ABS(CHECKSUM(NEWID())) % 3 WHEN 0 THEN 'ALTA' WHEN 1 THEN 'MEDIA' ELSE 'BAJA' END,
        CASE WHEN c.ClienteId % 2 = 0 THEN 'CRÉDITO' ELSE 'OPERACIONAL' END,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1000,GETDATE()),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%200,GETDATE()),
        CASE 
            WHEN RAND()*10<3 THEN 'Comportamiento irregular detectado en línea de crédito.'
            WHEN RAND()*10<7 THEN 'Aumento inusual de exposición en los últimos meses.'
            ELSE 'Revisión requerida por cambio de clasificación de riesgo.'
        END,
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%1200,GETDATE()),
        CASE WHEN RAND()*10<4 THEN 'alerta_bot' ELSE 'supervisor_riesgo' END,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%400,GETDATE()),
        CASE WHEN RAND()*10<5 THEN 'verificador' ELSE 'system_auto' END
    FROM nucleo.Cliente c

    COMMIT TRANSACTION
    PRINT('✅ CARGA REALISTA COMPLETA DEL ESQUEMA RIESGO FINALIZADA.')
END
GO

EXEC riesgo.sp_poblar_riesgo
GO

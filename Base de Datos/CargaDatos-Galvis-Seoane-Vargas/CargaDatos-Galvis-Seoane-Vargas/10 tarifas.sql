USE BancoDB
GO

IF OBJECT_ID('tarifas.sp_poblar_tarifas') IS NOT NULL
    DROP PROCEDURE tarifas.sp_poblar_tarifas
GO

CREATE PROCEDURE tarifas.sp_poblar_tarifas
AS
BEGIN
    SET NOCOUNT ON
    SET XACT_ABORT ON

    BEGIN TRAN

    -- LIMPIEZA PREVIA
    DELETE FROM tarifas.ExencionComision
    DELETE FROM tarifas.EvaluacionComision
    DELETE FROM tarifas.ReglaComision
    DELETE FROM tarifas.MatrizPrecios
    DELETE FROM tarifas.TipoComision

    -- 1) TIPOS DE COMISIONES
    INSERT INTO tarifas.TipoComision
        (Codigo, Nombre, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('FEE001','Comisión por Transferencia Local',1,NEWID(),'2022-03-01','admin','2024-02-15','system'),
        ('FEE002','Comisión por Transferencia Internacional',1,NEWID(),'2022-04-10','admin','2024-02-20','system'),
        ('FEE003','Comisión por Retiro ATM',1,NEWID(),'2023-01-05','admin','2024-03-01','system'),
        ('FEE004','Comisión por Mantenimiento de Cuenta',1,NEWID(),'2022-08-12','admin','2024-03-05','system'),
        ('FEE005','Comisión por Pago de Préstamo',1,NEWID(),'2023-05-20','admin','2024-04-02','system'),
        ('FEE006','Comisión por Cambio de Moneda',1,NEWID(),'2023-06-15','admin','2024-04-10','system'),
        ('FEE007','Comisión por Envío de Estado de Cuenta',1,NEWID(),'2023-07-10','admin','2024-04-18','system')

    -- 2) MATRICES DE PRECIOS
    INSERT INTO tarifas.MatrizPrecios
        (Nombre, DefinitionJson, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    VALUES
        ('Matriz Transferencias Locales',
         '{"rango":[{"min":0,"max":5000,"tarifa":5.00},{"min":5001,"max":20000,"tarifa":10.00},{"min":20001,"max":100000,"tarifa":20.00}]}',
         1,NEWID(),'2022-05-01','analista','2024-02-10','system'),
        ('Matriz Transferencias Internacionales',
         '{"rango":[{"min":0,"max":1000,"tarifa":15.00},{"min":1001,"max":5000,"tarifa":25.00},{"min":5001,"max":100000,"tarifa":50.00}]}',
         1,NEWID(),'2022-06-15','analista','2024-02-15','system'),
        ('Matriz Retiros ATM',
         '{"rango":[{"min":0,"max":1000,"tarifa":1.00},{"min":1001,"max":5000,"tarifa":2.00},{"min":5001,"max":10000,"tarifa":3.00}]}',
         1,NEWID(),'2023-02-10','analista','2024-03-05','system'),
        ('Matriz Mantenimiento de Cuenta',
         '{"fijo":10.00,"periodo":"mensual"}',
         1,NEWID(),'2023-04-22','analista','2024-03-12','system'),
        ('Matriz Pago Préstamo',
         '{"porcentaje":0.005,"minimo":2.00}',
         1,NEWID(),'2023-06-10','analista','2024-03-15','system')

    -- 3) REGLAS DE COMISIÓN
    INSERT INTO tarifas.ReglaComision
        (FeeTypeId, PricingMatrixId, AplicaA, RuleJson, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT 
        t.FeeTypeId,
        m.PricingMatrixId,
        CASE 
            WHEN t.Codigo LIKE '%TRANSFERENCIA%' THEN 'pagos.Transferencia'
            WHEN t.Codigo LIKE '%PRÉSTAMO%' THEN 'prestamos.Pago'
            WHEN t.Codigo LIKE '%CUENTA%' THEN 'nucleo.Cuenta'
            ELSE 'nucleo.Cliente'
        END,
        CONCAT('{"condicion":"automatica","descripcion":"Aplicable a ', t.Nombre, '"}'),
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%300,GETDATE()), 'admin',
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%90,GETDATE()), 'system'
    FROM tarifas.TipoComision t
    CROSS JOIN (SELECT TOP 3 * FROM tarifas.MatrizPrecios ORDER BY NEWID()) m

    -- 4) EVALUACIONES DE COMISIÓN
    INSERT INTO tarifas.EvaluacionComision
        (FeeRuleId, NombreEntidad, EntidadId, EvaluadoEn, Monto, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 100 
        r.FeeRuleId,
        r.AplicaA,
        ABS(CHECKSUM(NEWID()))%1000 + 1,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%180,GETDATE()),
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*50)+1,2) AS DECIMAL(10,2)),
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%200,GETDATE()), 'system',
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%30,GETDATE()), 'system'
    FROM tarifas.ReglaComision r
    CROSS JOIN (SELECT TOP 10 * FROM tarifas.TipoComision ORDER BY NEWID()) t2

    -- 5) EXENCIONES DE COMISIÓN
    INSERT INTO tarifas.ExencionComision
        (FeeAssessmentId, WaivedEn, Motivo, MontoExento, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
    SELECT TOP 20 
        e.FeeAssessmentId,
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%60,GETDATE()),
        CASE ABS(CHECKSUM(NEWID()))%4
            WHEN 0 THEN 'Cliente VIP'
            WHEN 1 THEN 'Promoción mensual'
            WHEN 2 THEN 'Error de sistema'
            ELSE 'Exento por política interna'
        END,
        CAST(ROUND((RAND(CHECKSUM(NEWID()))*20)+1,2) AS DECIMAL(10,2)),
        1, NEWID(),
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%100,GETDATE()), 'supervisor',
        DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%20,GETDATE()), 'system'
    FROM tarifas.EvaluacionComision e
    ORDER BY NEWID()

    COMMIT
END
GO

EXEC tarifas.sp_poblar_tarifas
GO

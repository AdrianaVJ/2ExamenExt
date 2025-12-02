USE BancoDB;
GO

IF OBJECT_ID('prestamos.sp_poblar_prestamos') IS NOT NULL
    DROP PROCEDURE prestamos.sp_poblar_prestamos;
GO

CREATE PROCEDURE prestamos.sp_poblar_prestamos
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        PRINT('=== INICIO DE CARGA REALISTA DEL ESQUEMA PRESTAMOS ===');
        BEGIN TRAN;

        ------------------------------------------------------------
        -- 🔹 LIMPIEZA PREVIA
        ------------------------------------------------------------
        DELETE FROM prestamos.CasoCobranza;
        DELETE FROM prestamos.Pago;
        DELETE FROM prestamos.Cronograma;
        DELETE FROM prestamos.Desembolso;
        DELETE FROM prestamos.Garantia;
        DELETE FROM prestamos.CuentaPrestamo;
        DELETE FROM prestamos.ProductoPrestamo;
        DELETE FROM prestamos.TramoMora;

        ------------------------------------------------------------
        -- 🔹 DECLARACIÓN GLOBAL DE VARIABLES
        ------------------------------------------------------------
        DECLARE 
            @ClienteId INT,
            @Prestamos INT,
            @Monto DECIMAL(18,2),
            @Tasa DECIMAL(5,2),
            @Desembolso DATE,
            @Plazo INT,
            @Vencimiento DATE,
            @CuentaDestinoId BIGINT,
            @LoanCuentaId BIGINT,
            @Cuota INT,
            @FechaCuota DATE,
            @Interes DECIMAL(18,2),
            @Capital DECIMAL(18,2),
            @Cargos DECIMAL(18,2),
            @Pagos INT,
            @i INT,
            @FechaPago DATE,
            @MontoPago DECIMAL(18,2);

        ------------------------------------------------------------
        -- 1️⃣ TRAMOS DE MORA
        ------------------------------------------------------------
        INSERT INTO prestamos.TramoMora (Codigo, MinDays, MaxDays, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
        VALUES
            ('A',0,30,1,NEWID(),GETDATE(),'admin',GETDATE(),'system'),
            ('B',31,60,1,NEWID(),GETDATE(),'admin',GETDATE(),'system'),
            ('C',61,90,1,NEWID(),GETDATE(),'admin',GETDATE(),'system'),
            ('D',91,180,1,NEWID(),GETDATE(),'admin',GETDATE(),'system'),
            ('E',181,9999,1,NEWID(),GETDATE(),'admin',GETDATE(),'system');

        ------------------------------------------------------------
        -- 2️⃣ PRODUCTOS DE PRÉSTAMO
        ------------------------------------------------------------
        INSERT INTO prestamos.ProductoPrestamo
            (ProductoId, TipoAmortizacion, BaseInteres, DiasGracia, Estado, IdExterno, CreadoEn, CreadoPor, ModificadoEn, ModificadoPor)
        SELECT 
            p.ProductoId,
            CASE WHEN p.Categoria='PLAZO_FIJO' THEN 'CUOTA_FIJA' ELSE 'CUOTA_VARIABLE' END,
            CASE WHEN p.Categoria='PLAZO_FIJO' THEN '360_DIAS' ELSE '365_DIAS' END,
            5 + ABS(CHECKSUM(NEWID())) % 10,
            1, NEWID(), GETDATE(),'admin',GETDATE(),'system'
        FROM nucleo.Producto p;

        ------------------------------------------------------------
        -- 3️⃣ GENERACIÓN DE PRÉSTAMOS
        ------------------------------------------------------------
        DECLARE cur CURSOR FOR SELECT ClienteId FROM nucleo.Cliente WHERE Estado=1;
        OPEN cur;
        FETCH NEXT FROM cur INTO @ClienteId;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @Prestamos = ABS(CHECKSUM(NEWID())) % 3; -- 0 a 2 préstamos

            WHILE @Prestamos > 0
            BEGIN
                --------------------------------------------------------
                -- 3.1: GENERAR DATOS BASE
                --------------------------------------------------------
                SET @Monto = ROUND((RAND(CHECKSUM(NEWID()))*90000)+10000,2);
                SET @Tasa = 4 + (RAND(CHECKSUM(NEWID()))*10);
                SET @Desembolso = DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%700,GETDATE());
                SET @Plazo = 6 + ABS(CHECKSUM(NEWID()))%24;
                SET @Vencimiento = DATEADD(MONTH,@Plazo,@Desembolso);

                SELECT TOP 1 @CuentaDestinoId = c.CuentaId
                FROM nucleo.Cuenta c
                WHERE NOT EXISTS (SELECT 1 FROM prestamos.CuentaPrestamo p WHERE p.CuentaId = c.CuentaId)
                ORDER BY NEWID();

                IF @CuentaDestinoId IS NULL
                    SET @CuentaDestinoId = (ABS(CHECKSUM(NEWID())) % 90000) + 1000;

                --------------------------------------------------------
                -- 3.2: CREAR CUENTA DE PRÉSTAMO
                --------------------------------------------------------
                INSERT INTO prestamos.CuentaPrestamo
                    (CuentaId,MontoPrincipal,FechaDesembolso,FechaVencimiento,TasaInteres,Estado,
                     IdExterno,CreadoEn,CreadoPor,ModificadoEn,ModificadoPor)
                VALUES(@CuentaDestinoId,@Monto,@Desembolso,@Vencimiento,@Tasa,
                       1,NEWID(),@Desembolso,'admin',@Vencimiento,'system');
                SET @LoanCuentaId = SCOPE_IDENTITY();

                --------------------------------------------------------
                -- 4️⃣ DESEMBOLSO
                --------------------------------------------------------
                INSERT INTO prestamos.Desembolso
                    (LoanCuentaId,DesembolsadoEn,Monto,CuentaDestinoId,Estado,
                     IdExterno,CreadoEn,CreadoPor,ModificadoEn,ModificadoPor)
                VALUES(@LoanCuentaId,@Desembolso,@Monto,@CuentaDestinoId,1,
                       NEWID(),@Desembolso,'admin',@Desembolso,'system');

                --------------------------------------------------------
                -- 5️⃣ CRONOGRAMA DE PAGOS
                --------------------------------------------------------
                SET @Cuota = 1;
                WHILE @Cuota <= @Plazo
                BEGIN
                    SET @FechaCuota = DATEADD(MONTH,@Cuota,@Desembolso);
                    SET @Interes = ROUND(@Monto*(@Tasa/100/12),2);
                    SET @Capital = ROUND(@Monto/@Plazo,2);
                    SET @Cargos = ROUND(@Interes*0.1,2);

                    INSERT INTO prestamos.Cronograma
                        (LoanCuentaId,NumeroCuota,FechaVencimientoCuota,CapitalVencido,InteresVencido,
                         CargosVencidos,MontoPagado,Estado,IdExterno,CreadoEn,CreadoPor,ModificadoEn,ModificadoPor)
                    VALUES(@LoanCuentaId,@Cuota,@FechaCuota,@Capital,@Interes,@Cargos,0,
                           1,NEWID(),@Desembolso,'admin',@Desembolso,'system');

                    SET @Cuota += 1;
                END;

                --------------------------------------------------------
                -- 6️⃣ PAGOS ALEATORIOS
                --------------------------------------------------------
                SET @Pagos = @Plazo/2;
                SET @i = 1;
                WHILE @i <= @Pagos
                BEGIN
                    SET @FechaPago = DATEADD(MONTH,@i,@Desembolso);
                    SET @MontoPago = ROUND((@Monto/@Plazo)*(RAND()+0.5),2);

                    INSERT INTO prestamos.Pago
                        (LoanCuentaId,PagadoEn,Monto,Method,Estado,IdExterno,CreadoEn,CreadoPor,ModificadoEn,ModificadoPor)
                    VALUES(@LoanCuentaId,@FechaPago,@MontoPago,'Transferencia',1,
                           NEWID(),@FechaPago,'admin',@FechaPago,'system');

                    SET @i += 1;
                END;

                --------------------------------------------------------
                -- 7️⃣ GARANTÍA
                --------------------------------------------------------
                INSERT INTO prestamos.Garantia
                    (ClienteId,Type,Descripcion,MontoAvaluo,FechaAvaluo,Estado,
                     IdExterno,CreadoEn,CreadoPor,ModificadoEn,ModificadoPor)
                VALUES(@ClienteId,
                       CASE WHEN RAND()<0.4 THEN 'Vehículo'
                            WHEN RAND()<0.8 THEN 'Inmueble'
                            ELSE 'Depósito' END,
                       CONCAT('Garantía préstamo Bs. ',@Monto),
                       ROUND(@Monto*(1+(RAND()*0.5)),2),
                       DATEADD(DAY,-ABS(CHECKSUM(NEWID()))%300,GETDATE()),
                       1,NEWID(),GETDATE(),'admin',GETDATE(),'system');

                --------------------------------------------------------
                -- 8️⃣ CASO DE COBRANZA (si vencido)
                --------------------------------------------------------
                IF @Vencimiento < GETDATE()
                BEGIN
                    INSERT INTO prestamos.CasoCobranza
                        (LoanCuentaId,AbiertoEn,CerradoEn,EstadoNote,Estado,
                         IdExterno,CreadoEn,CreadoPor,ModificadoEn,ModificadoPor)
                    VALUES(@LoanCuentaId,DATEADD(DAY,-30,GETDATE()),NULL,'Mora detectada',
                           1,NEWID(),GETDATE(),'system',GETDATE(),'system');
                END;

                SET @Prestamos -= 1;
            END;

            FETCH NEXT FROM cur INTO @ClienteId;
        END;

        CLOSE cur;
        DEALLOCATE cur;

        COMMIT;
        PRINT('✅ CARGA COMPLETA Y COHERENTE DEL ESQUEMA PRESTAMOS FINALIZADA.');
    END TRY
    BEGIN CATCH
        PRINT('❌ ERROR: ' + ERROR_MESSAGE());
        IF @@TRANCOUNT > 0 ROLLBACK;
    END CATCH;
END;
GO

-- Ejecutar
EXEC prestamos.sp_poblar_prestamos;
GO

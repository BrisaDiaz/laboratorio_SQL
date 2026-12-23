-- a. Crear un procedimiento almacenado que reciba el id de un departamento y 
-- devuelva la cantidad de empleados que trabajan en él.

CREATE OR ALTER PROCEDURE dbo.usp_cant_empleados_en_depto
	@id_depto INT,
	@cant_empleados INT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
	SELECT @cant_empleados = COUNT(*)
	FROM empleados E
	WHERE E.depto_id = @id_depto
END

-- b. Crear un procedimiento almacenado que reciba el id de un empleado y
-- un porcentaje de aumento, y actualice su salario aplicando dicho porcentaje.

CREATE OR ALTER PROCEDURE dbo.usp_actualizar_salario
    @id_empleado INT,
    @porc_aumento INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @porc_aumento < 0 OR @porc_aumento > 100
    BEGIN
        RAISERROR('ERROR: Porcentaje de aumento inválido.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM empleados WHERE id = @id_empleado)
    BEGIN
        RAISERROR('ERROR: Empleado inexistente.', 16, 1);
        RETURN;
    END

    UPDATE empleados
    SET salario = salario + (salario * (@porc_aumento / 100.0))
    WHERE id = @id_empleado;

    PRINT 'Salario actualizado correctamente.';
END;

-- c. Crear un procedimiento almacenado que reciba un rango de fechas (fecha_desde, fecha_hasta) 
-- y liste los pedidos realizados en ese período junto con el nombre del cliente y 
-- el total facturado, ordenados de forma cronológica inversa.

CREATE PROCEDURE resumen_pedidos_del_periodo
    @fecha_desde DATE,
    @fecha_hasta DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF @fecha_desde > @fecha_hasta
    BEGIN
        RAISERROR('ERROR: Rango de fechas inválido.', 16, 1);
        RETURN;
    END;

    SELECT P.id AS id_pedido, P.fecha_pedido, C.nombre AS cliente, P.total AS total_facturado
    FROM pedido P
    INNER JOIN clientes C ON (C.id = P.id_cliente)
    WHERE P.fecha_pedido BETWEEN @fecha_desde AND @fecha_hasta
    ORDER BY P.fecha_pedido DESC;
END;

-- d. Crear un procedimiento almacenado para registrar un pedido con su primer ítem 
-- (recibiendo id de cliente, vendedor, tipo de pago, id de producto, almacén, cantidad y precio), 
-- validando que el cliente exista, que haya stock suficiente en el almacén indicado y 
-- actualizando el inventario dentro de una transacción con control de errores 
-- y reversión (ROLLBACK) si algo falla.

CREATE OR ALTER PROCEDURE dbo.usp_registrar_pedido_con_item
    @id_cliente INT,
    @ventas_rep_id INT,
    @tipo_pago VARCHAR(50),
    @id_producto INT,
    @id_almacen INT,
    @cantidad INT,
    @precio DECIMAL(18,2),
    @id_pedido_generado INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @cantidad <= 0 OR @precio < 0
    BEGIN
        RAISERROR('ERROR: Cantidad o precio inválido.', 16, 1);
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM clientes WHERE id = @id_cliente)
    BEGIN
        RAISERROR('ERROR: El cliente indicado no existe.', 16, 1);
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM empleados WHERE id = @ventas_rep_id)
    BEGIN
        RAISERROR('ERROR: El vendedor indicado no existe.', 16, 1);
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM producto WHERE id = @id_producto)
    BEGIN
        RAISERROR('ERROR: El producto indicado no existe.', 16, 1);
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @stock_actual INT;

        SELECT @stock_actual = cant_en_stock
        FROM inventario
        WHERE Id_producto = @id_producto
        AND id_almacenes = @id_almacen;

        IF @stock_actual IS NULL OR @stock_actual < @cantidad
        BEGIN
            RAISERROR('ERROR: Stock insuficiente en el almacén indicado.', 16, 1);
        END;

        INSERT INTO pedido (id_cliente, fecha_pedido, fecha_enviado, Ventas_rep_id, total, tipo_pago, pedido_completo)
        VALUES (@id_cliente, GETDATE(), NULL, @ventas_rep_id, @cantidad * @precio, @tipo_pago, 0);

        SET @id_pedido_generado = SCOPE_IDENTITY();

        INSERT INTO item (ord_id, item_id, Id_producto, precio, cantidad, cantidad_enviada)
        VALUES (@id_pedido_generado, 1, @id_producto, @precio, @cantidad, 0);

        UPDATE inventario
        SET cant_en_stock = cant_en_stock - @cantidad
        WHERE Id_producto = @id_producto
        AND id_almacenes = @id_almacen;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @mensaje_error NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @severidad_error INT = ERROR_SEVERITY();
        DECLARE @estado_error INT = ERROR_STATE();

        RAISERROR(@mensaje_error, @severidad_error, @estado_error);
    END CATCH;
END;

-- e. Crear un procedimiento almacenado que, recibiendo el id de una región, 
-- un salario mínimo de referencia y un porcentaje de ajuste, 
-- revise los salarios de los empleados pertenecientes a los departamentos de esa región. 
-- A los empleados cuyo salario actual esté por debajo del umbral mínimo se les 
-- deberá aplicar el porcentaje de aumento indicado, omitiendo los que ya alcancen o 
-- superen ese monto (o no tengan salario definido). El proceso debe ejecutarse 
-- dentro de una transacción con puntos de guarda (SAVE TRANSACTION) para aislar 
-- fallos puntuales y devolver tanto los totales de registros afectados 
-- y omitidos (OUTPUT) como el detalle de cada empleado procesado.

CREATE OR ALTER PROCEDURE dbo.usp_recategorizar_salarios_region
    @id_region INT,
    @salario_minimo DECIMAL(18,2),
    @porc_ajuste DECIMAL(5,2),
    @registros_afectados INT OUTPUT,
    @registros_omitidos INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SET @registros_afectados = 0;
    SET @registros_omitidos = 0;

    DECLARE @resumen TABLE (
        id_empleado INT,
        nombre_completo VARCHAR(200),
        estado VARCHAR(20),
        motivo VARCHAR(200)
    );

    IF NOT EXISTS (SELECT 1 FROM region WHERE id = @id_region)
    BEGIN
        RAISERROR('ERROR: La región indicada no existe.', 16, 1);
        RETURN;
    END;

    IF @porc_ajuste <= 0 OR @porc_ajuste > 100 OR @salario_minimo < 0
    BEGIN
        RAISERROR('ERROR: Parámetros de umbral o porcentaje inválidos.', 16, 1);
        RETURN;
    END;

    DECLARE @id_emp INT;
    DECLARE @nombre_comp VARCHAR(200);
    DECLARE @salario_actual DECIMAL(18,2);

    DECLARE cur_empleados CURSOR LOCAL FAST_FORWARD FOR
        SELECT
            E.id,
            ISNULL(E.nombre, '') + ' ' + ISNULL(E.apellido, ''),
            E.salario
        FROM empleados E
        INNER JOIN depto D ON D.id = E.depto_id
        WHERE D.id_region = @id_region;

    BEGIN TRY
        BEGIN TRANSACTION;

        OPEN cur_empleados;
        FETCH NEXT FROM cur_empleados INTO @id_emp, @nombre_comp, @salario_actual;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SAVE TRANSACTION sp_item_empleado;

            BEGIN TRY
                IF @salario_actual IS NULL
                BEGIN
                    SET @registros_omitidos = @registros_omitidos + 1;
                    INSERT INTO @resumen
                    VALUES (@id_emp, @nombre_comp, 'OMITIDO', 'Salario no definido (NULL)');
                END
                ELSE IF @salario_actual >= @salario_minimo
                BEGIN
                    SET @registros_omitidos = @registros_omitidos + 1;
                    INSERT INTO @resumen
                    VALUES (@id_emp, @nombre_comp, 'OMITIDO', 'Salario igual o superior al umbral mínimo');
                END
                ELSE
                BEGIN
                    UPDATE empleados
                    SET salario = salario + (salario * (@porc_ajuste / 100.0))
                    WHERE id = @id_emp;

                    SET @registros_afectados = @registros_afectados + 1;
                    INSERT INTO @resumen
                    VALUES (@id_emp, @nombre_comp, 'AFECTADO', 'Salario actualizado correctamente');
                END;
            END TRY
            BEGIN CATCH
                ROLLBACK TRANSACTION sp_item_empleado;
                SET @registros_omitidos = @registros_omitidos + 1;
                INSERT INTO @resumen
                VALUES (@id_emp, @nombre_comp, 'OMITIDO', ERROR_MESSAGE());
            END CATCH;

            FETCH NEXT FROM cur_empleados INTO @id_emp, @nombre_comp, @salario_actual;
        END;

        CLOSE cur_empleados;
        DEALLOCATE cur_empleados;

        COMMIT TRANSACTION;

        SELECT
            id_empleado,
            nombre_completo,
            estado,
            motivo
        FROM @resumen
        ORDER BY estado, id_empleado;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur_empleados') >= 0
        BEGIN
            CLOSE cur_empleados;
            DEALLOCATE cur_empleados;
        END;

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @msg NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @sev INT = ERROR_SEVERITY();
        DECLARE @st INT = ERROR_STATE();

        RAISERROR(@msg, @sev, @st);
    END CATCH;
END;
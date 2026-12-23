-- a. Crear un disparador que, al incorporarse un nuevo/s ítem/s a un pedido, 
-- actualice el importe total del pedido sumando el valor correspondiente 
-- a ese ítem (cantidad por precio unitario).

CREATE OR ALTER TRIGGER dbo.trg_actualizar_importe_pedido
ON item
AFTER INSERT
AS
BEGIN
	SET NOCOUNT ON;

	IF NOT EXISTS (SELECT 1 FROM inserted)
		RETURN;
	
	UPDATE P
	SET P.total = ISNULL(P.total, 0) + Sub.subtotal
	FROM pedido P
	JOIN (SELECT I.ord_id, SUM(ISNULL(I.precio, 0) * ISNULL(I.cantidad, 0)) AS subtotal
		  FROM inserted I
		  GROUP BY I.ord_id
	) Sub ON (P.id = Sub.ord_id)
END

-- b. Crear un disparador que rechace el alta o la modificación 
-- de un empleado si el salario asignado es menor o igual a cero.

CREATE OR ALTER TRIGGER dbo.trg_rechazar_actualizacion_salarial
ON empleados
FOR INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE salario IS NULL OR salario <= 0
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'ERROR: El salario del empleado debe ser mayor que cero.', 1;
    END;
END;

-- c. Crear un disparador que, al registrarse un ítem en un pedido, 
-- descuente la cantidad solicitada de las existencias disponibles 
-- del producto en el almacén correspondiente y cancele la operación 
-- si no hay unidades suficientes.

CREATE OR ALTER TRIGGER dbo.trg_item_insert_stock
ON item
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN pedido p ON p.id = i.ord_id
        JOIN clientes c ON c.id = p.id_cliente
        LEFT JOIN almacenes a ON a.region_id = c.id_region
        LEFT JOIN inventario inv
            ON inv.Id_producto = i.Id_producto
           AND inv.id_almacenes = a.id
        WHERE inv.cant_en_stock IS NULL
           OR inv.cant_en_stock < COALESCE(i.cantidad, 0)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Stock insuficiente en el almacén correspondiente o inexistencia de inventario para el producto.', 1;
    END;

    UPDATE inv
    SET inv.cant_en_stock = inv.cant_en_stock - COALESCE(i.cantidad, 0)
    FROM inventario inv
    JOIN almacenes a ON a.id = inv.id_almacenes
    JOIN clientes c ON c.id_region = a.region_id
    JOIN pedido p ON p.id_cliente = c.id
    JOIN inserted i ON i.ord_id = p.id AND i.Id_producto = inv.Id_producto;
END;

-- d. Crear un disparador que registre en el historial de auditoría 
-- cada modificación del salario de un empleado (conservando el identificador 
-- del empleado, el salario anterior, el nuevo salario, la fecha del cambio y 
-- el usuario responsable), únicamente cuando el salario efectivamente cambie 
-- y rechazando cualquier incremento superior al 50 % en una misma operación.

CREATE TABLE auditoria_salarios (
    id_auditoria     INT IDENTITY(1,1) PRIMARY KEY,
    id_empleado      INT NOT NULL,
    salario_anterior DECIMAL(11,2) NULL,
    salario_nuevo    DECIMAL(11,2) NULL,
    fecha_cambio     DATETIME NOT NULL DEFAULT GETDATE(),
    usuario_cambio   VARCHAR(100) NOT NULL
);

CREATE OR ALTER TRIGGER dbo.trg_empleados_auditoria_salario
ON empleados
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Filtrar solo filas donde el salario efectivamente cambió
    IF NOT EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.id = i.id
        WHERE ISNULL(i.salario, -1) <> ISNULL(d.salario, -1)
    )
    BEGIN
        RETURN;
    END;

    -- Rechazar cualquier incremento superior al 50% en una misma operación
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.id = i.id
        WHERE d.salario IS NOT NULL
          AND d.salario > 0
          AND i.salario IS NOT NULL
          AND i.salario > d.salario * 1.50
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, 'Operación rechazada: el incremento salarial supera el 50% permitido.', 1;
    END;

    -- Registrar el historial de auditoría
    INSERT INTO auditoria_salarios (
        id_empleado,
        salario_anterior,
        salario_nuevo,
        fecha_cambio,
        usuario_cambio
    )
    SELECT
        i.id,
        d.salario,
        i.salario,
        GETDATE(),
        SYSTEM_USER
    FROM inserted i
    JOIN deleted d ON d.id = i.id
    WHERE ISNULL(i.salario, -1) <> ISNULL(d.salario, -1);
END;

-- e. Crear un disparador que, al registrar o modificar un pedido, 
-- verifique que el representante de ventas del pedido coincida con 
-- el vendedor asignado al cliente y rechace la operación si difieren; 
-- además, si el importe total del pedido supera el monto umbral establecido 
-- para pedidos de alto valor, deberá dejar constancia del evento en el 
-- registro correspondiente.

CREATE TABLE pedidos_alto_valor (
    id_registro    INT IDENTITY(1,1) PRIMARY KEY,
    id_pedido      INT NOT NULL,
    id_cliente     INT NOT NULL,
    ventas_rep_id  INT NULL,
    monto_pedido   DECIMAL(11,2) NOT NULL,
    umbral_aplicado DECIMAL(11,2) NOT NULL,
    fecha_registro DATETIME NOT NULL DEFAULT GETDATE()
);


CREATE OR ALTER TRIGGER dbo.trg_pedido_vendedor_y_alto_valor
ON pedido
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @umbral DECIMAL(11,2) = 10000.00;

    -- Verificar que el representante de ventas del pedido coincida con el vendedor asignado al cliente
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN clientes c ON c.id = i.id_cliente
        WHERE c.id_vendedor IS NOT NULL
          AND ISNULL(i.Ventas_rep_id, -1) <> c.id_vendedor
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50003, 'El representante de ventas del pedido no coincide con el vendedor asignado al cliente.', 1;
    END;

    -- Dejar constancia si el importe total supera el umbral de alto valor
    INSERT INTO pedidos_alto_valor (
        id_pedido,
        id_cliente,
        ventas_rep_id,
        monto_pedido,
        umbral_aplicado,
        fecha_registro
    )
    SELECT
        i.id,
        i.id_cliente,
        i.Ventas_rep_id,
        COALESCE(i.total, calc.subtotal, 0),
        @umbral,
        GETDATE()
    FROM inserted i
    OUTER APPLY (
        SELECT SUM(COALESCE(it.cantidad, 0) * COALESCE(it.precio, 0)) AS subtotal
        FROM item it
        WHERE it.ord_id = i.id
    ) calc
    WHERE COALESCE(i.total, calc.subtotal, 0) > @umbral;
END;
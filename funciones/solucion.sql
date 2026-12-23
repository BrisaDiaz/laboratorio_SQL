-- a. Crear una función que reciba cantidad y precio unitario (pudiendo venir nulos) 
-- y devuelva el subtotal resultante (cantidad * precio), tratando valores faltantes como cero.

CREATE OR ALTER FUNCTION dbo.fn_calcular_subtotal (
	@cantidad INT,
	@precio DECIMAL(18,2)
)
RETURNS DECIMAL(18,2)
AS
BEGIN
	RETURN CAST((ISNULL(@cantidad, 0) * ISNULL(@precio, 0)) AS DECIMAL(18,2))
END;

-- b. Crear una función que reciba el importe total de un pedido y devuelva su tramo como 'Chico' 
-- (menor a 5.000), 'Mediano' (entre 5.000 y 50.000, inclusive) o 'Grande' (mayor a 50.000), 
-- considerando valores nulos como cero.

CREATE OR ALTER FUNCTION dbo.fn_clasificar_pedido (
    @importe_total DECIMAL(18, 2)
)
RETURNS VARCHAR(10)
AS
BEGIN
    DECLARE @importe DECIMAL(18, 2) = ISNULL(@importe_total, 0);

    RETURN (
        CASE
            WHEN @importe < 5000 THEN 'Chico'
            WHEN @importe BETWEEN 5000 AND 50000 THEN 'Mediano'
            ELSE 'Grande'
        END
    );
END;

-- c. Crear una función que reciba la existencia actual y el punto de reposición de un inventario 
-- y devuelva 'Sin stock' si la existencia es cero, 'Crítico' si es menor o igual al punto de 
-- reposición, o 'Normal' en caso contrario, manejando nulos de forma defensiva.

CREATE OR ALTER FUNCTION dbo.fn_estado_cobertura_stock (
    @existencia INT,
    @punto_reposicion INT
)
RETURNS VARCHAR(15)
AS
BEGIN
    DECLARE @stock INT = ISNULL(@existencia, 0);
    DECLARE @reposicion INT = ISNULL(@punto_reposicion, 0);

    RETURN (
        CASE
            WHEN @stock = 0 THEN 'Sin stock'
            WHEN @stock <= @reposicion THEN 'Crítico'
            ELSE 'Normal'
        END
    );
END;

-- d. Crear una función que reciba un salario actual y un porcentaje de variación 
-- (por ejemplo, 10 para un 10 %) y devuelva el nuevo salario calculado, 
-- devolviendo NULL o tratando de forma segura si el salario base es nulo.

CREATE OR ALTER FUNCTION dbo.fn_ajuste_salarial (
    @salario_actual DECIMAL(18, 2),
    @variacion DECIMAL(5, 2)
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    DECLARE @salario DECIMAL(18, 2) = ISNULL(@salario_actual, 0);
    DECLARE @porcentaje DECIMAL(5, 2) = ISNULL(@variacion, 0);

    IF @salario = 0
        RETURN CAST(0 AS DECIMAL(18, 2));

    IF @porcentaje = 0
        RETURN @salario;

    RETURN CAST(@salario * (1 + (@porcentaje / 100.0)) AS DECIMAL(18, 2));
END;

-- e. Crear una función de tabla que reciba el identificador de un pedido y 
-- devuelva las filas de sus ítems con el nombre del producto, cantidad, 
-- precio, subtotal calculado y una marca indicando si el ítem supera 
-- un monto mínimo recibido por parámetro.

CREATE OR ALTER FUNCTION dbo.fn_obtener_detalle_pedido (
	@id_pedido INT,
	@monto_min DECIMAL(18,2)
)
RETURNS TABLE
AS
	RETURN (
	SELECT P.nombre, I.cantidad, I.precio, calc.subtotal, 
	(CASE
		WHEN calc.subtotal > ISNULL(@monto_min, 0) THEN 'SI'
		ELSE 'NO'
	END) AS supera_monto
	FROM item I
	JOIN producto P ON P.id = I.Id_producto	
	CROSS APPLY (
	SELECT CAST(ISNULL(I.cantidad, 0) * ISNULL(I.precio, 0) AS DECIMAL(18, 2)) AS subtotal
	) AS calc
	WHERE I.ord_id = @id_pedido
	);

-- f. Crear una función de tabla que reciba el identificador de un producto 
-- y devuelva la ciudad, dirección y país de cada almacén donde esté registrado, 
-- junto con su existencia actual, punto de reposición y diferencia frente al punto de reposición.

CREATE OR ALTER FUNCTION dbo.fn_obtener_disponibilidad_producto (
    @id_producto INT
)
RETURNS TABLE
AS
	RETURN (
		SELECT
			A.ciudad,
			A.direccion,
			A.pais,
			I.cant_en_stock,
			I.punto_repedido,
			ISNULL(I.cant_en_stock, 0) - ISNULL(I.punto_repedido, 0) AS diferencia
		FROM dbo.inventario AS I
		INNER JOIN dbo.almacenes AS A
			ON A.id = I.id_almacenes
		WHERE I.Id_producto = @id_producto
	);

-- g. Crear una función de tabla que reciba el identificador de un cliente, 
-- una fecha desde y una fecha hasta, y devuelva los pedidos realizados 
-- en ese período junto con su estado (completo o pendiente) y monto efectivo

CREATE OR ALTER FUNCTION dbo.fn_obtener_historial_pedidos_cliente(
	@id_cliente INT,
	@fecha_desde DATE,
	@fecha_hasta DATE
)
RETURNS TABLE
AS
	RETURN (
	SELECT P.id, P.fecha_pedido, P.fecha_enviado, 
	COALESCE(p.total, calc.subtotal, CAST(0 AS DECIMAL(18, 2))) AS monto_efectivo, 
	(CASE
		WHEN pedido_completo = 'S' THEN 'Completo'
		ELSE 'Pendiente'
	END) AS estado
	FROM pedido P
		CROSS APPLY (
	SELECT CAST(SUM(COALESCE(I.cantidad, 0) * COALESCE(I.precio, 0) ) AS DECIMAL(18, 2)) AS subtotal
	FROM item I
	WHERE I.ord_id = P.id
	) AS calc
	WHERE id_cliente = @id_cliente AND
	fecha_pedido >= @fecha_desde AND
	fecha_pedido < DATEADD(DAY, 1, @fecha_hasta)
	AND tipo_pago = 'EFECTIVO'
	);

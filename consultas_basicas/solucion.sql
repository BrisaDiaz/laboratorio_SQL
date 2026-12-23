-- Consultas basicas 

-- a) Mostrar los numeros de departamento, apellidos de los empleados y numeros de 
-- identificacion de los gerentes de todos los empleados.

SELECT apellido, depto_id, id_jefe
FROM empleados;

-- b) Muestre el apellido, sueldo anual y el porcentaje de comision de todos los empleados. 

SELECT apellido, (salario * 12) AS "sueldo anual", porcent_comision
FROM empleados;

-- c) Muestre el apellido, salario y compensacion anual de los empleados. Calcule la compensacion anual 
-- como el salario multiplicado por 12 mas un bono unico de 100 pesos. Luego, usando parentesis 
-- altere el orden de precedencia y advierta diferencias en el calculo. Finalmente titule la columna con 
-- "Compensacion Anual".

SELECT apellido, salario, ((salario * 12) + 100) AS "compensacion anual"
FROM empleados;

-- d) Muestre el apellido, salario, titulo y las comisiones calculadas de todos los empleados (sueldo*comision/100). 

SELECT apellido, salario, titulo , ((salario * porcent_comision)/100) AS "comision"
FROM empleados ;

-- d) Seleccione todos los nombres de los departamentos que contengan en el nombre una letra "O" 
-- (mayuscula). No mostrar filas duplicadas. 

SELECT DISTINCT nombre
FROM depto
WHERE nombre LIKE '%O%';

-- f) Escriba una consulta para mostrar el nombre, apellido y titulo del empleado cuyo nombre es Mage
SELECT nombre, apellido, titulo
FROM empleados 
WHERE nombre LIKE 'Magee';

-- g) Mostrar todos los datos de los items junto con el precio total (cantidad*precio) nombrando a esa 
-- columna como "Total", para solo el primer item de cada pedido. 

SELECT DISTINCT *, cantidad * precio AS "Total"
FROM item
WHERE ord_id = 1;

-- h) Mostrar los empleados cuyo nombre comience en "C" y que en su tercera letra sea una "r"

SELECT *
FROM empleados 
WHERE nombre LIKE 'C_r%';

-- i) Listar todos los pedidos realizados entre el 30 de agosto de 1992 y 5 de setiembre de 1992, solo
-- cuando el tipo de pago fue CREDITO, y que hayan sido enviadas dentro de los 15 dias (la 
-- diferencia entre fecha de pedido y enviado). Ordenar el resultado por fecha de pedido en forma 
-- cronologicamente inversa. 

SELECT *
FROM pedido
WHERE (fecha_pedido BETWEEN '30-08-1992' AND '30-09-1992') 
AND tipo_pago = 'CREDITO'
AND DATEDIFF(day, fecha_pedido, fecha_enviado) <= 15
ORDER BY fecha_pedido DESC;

-- j) Cual es el empleado que no tiene jefe? Muestre todos sus datos. 

SELECT *
FROM empleados 
WHERE id_jefe IS NULL;

-- k) Encontrar que clientes tienen vendedor asignado (no interesa saber quien es el vendedor, solo 
-- mostrar los clientes que se saben que tienen algun vendedor). 

SELECT *
FROM clientes
WHERE id_vendedor IS NOT NULL;

-- l) Mostrar el id, el nombre y la direccion de los clientes de USA y que tienen como vendedor al de id 11. 
-- Ordenar por nombre inversamente segun el alfabeto. 

SELECT id, nombre, direccion
FROM clientes
WHERE pais = 'USA' 
AND id_vendedor = 11
ORDER BY nombre DESC;

-- m) Mostrar id_producto, id_almacenes, punto_repedido y fecha_de_restock de los inventarios donde la fecha_de_restock 
-- sea conocida y el punto de repedido se encuentre entre 100 y 300 inclusive. Ordenar por id_almacenes de menor a mayor.

SELECT id_producto, id_almacenes, punto_repedido, fecha_de_restock
FROM inventario
WHERE fecha_de_restock IS NOT NULL
AND punto_repedido BETWEEN 100 AND 300
ORDER BY id_almacenes;


-- n) Obtener todos los datos de los pedidos del Cliente N 150, cuya fecha de pedido está entre 1ro de enero de 2020 y 
-- el 31 de mayo del 2020, que supere los $150.000 y la fecha de envío sea en Junio del 2020. 
-- Ordenar los resultados por la fecha de pedido ascendente y el total descendente.

SELECT *
FROM pedido
WHERE id_cliente = 150
AND fecha_pedido BETWEEN '01-01-2020' AND '31-05-2020'
AND total > 150000
AND MONTH(fecha_enviado) = 6 
AND YEAR(fecha_enviado) = 2020
ORDER BY fecha_pedido ASC, total DESC;

-- ñ) Obtener la fecha de pedido y el id_cliente de los pedidos atendidos por el representante de ventas con ID 5, 
-- en abril del ano pasado, y cuya fecha de envio sea desconocida. Ordena los resultados por ID de cliente 
-- en orden descendente.
 
 SELECT fecha_pedido, id_cliente
 FROM pedido
 WHERE Ventas_rep_id = 5
 AND MONTH(fecha_pedido) = 4
 AND YEAR(fecha_pedido) = (YEAR(GETDATE()) - 1)
 AND fecha_enviado IS NULL
 ORDER BY id_cliente DESC;

-- o) Obtener todos los datos de los pedidos del Cliente Nro. 150, cuya fecha de pedido esta entre 1ro de enero de 2020 y 
-- el 31 de mayo del 2020, que supere los $150.000 y la fecha de envio sea en Junio del 2020. 
-- Ordenar los resultados por la fecha de pedido ascendente y el total descendente.

SELECT *
FROM pedido
WHERE id_cliente = 150
AND fecha_pedido BETWEEN '01-01-2020' AND '31-05-2020'
AND total > 150000
AND MONTH(fecha_enviado) = 6 
AND YEAR(fecha_enviado) = 2020
ORDER BY fecha_pedido ASC, total DESC;

-- o) Obtener de cada empleado su número identificador, una clave formada por las 
-- tres primeras letras del apellido en mayúsculas pegadas al número del empleado, 
-- el nombre y apellido unidos en minúsculas, y cuántos caracteres tiene el apellido.

SELECT id, CONCAT(UPPER(SUBSTRING(apellido, 1, 3)), id) AS clave, 
LOWER(CONCAT(nombre, ' ', apellido)) AS nombre_completo, 
LEN(apellido)
AS longitud_apellido 
FROM empleados

-- p) Mostrar de cada cliente su nombre,la dirección quitando guiones o dobles espacios 
-- para dejarla prolija, y un teléfono que muestre un aviso por defecto cuando 
-- el dato falte o venga vacío.

SELECT COALESCE(NULLIF(TRIM(nombre), ''), 'Sin nombre') AS nombre, 
	COALESCE(NULLIF(TRIM(REPLACE(REPLACE(direccion, '-',''), '  ', ' ')), ''), 'Sin dirección') AS direccion, 
	COALESCE(NULLIF(TRIM(REPLACE(telefono,'-','')), ''), 'Sin teléfono') AS telefono
FROM clientes

-- q) Presentar de cada pedido su número, la fecha en que se realizó, 
-- una fecha estimada de entrega ubicada una semana después de la emisión, 
-- cuántos días pasaron desde que se emitió hasta hoy, 
-- y el importe total expresado con dos decimales y convertido a texto

SELECT
id,
fecha_pedido,
	DATEADD(WEEK, 1, fecha_pedido) AS fecha_entrega_estimada,
	DATEDIFF(DAY, fecha_pedido, GETDATE()) AS dias_desde_emision,
	CAST(CAST(ROUND(ISNULL(total, 0), 2) AS DECIMAL(18, 2)) AS VARCHAR(20)) AS total
FROM pedido;

-- r) Obtener el nombre de la región y el monto total de pedidos de las dos regiones con 
-- mayor facturación acumulada, ordenadas de mayor a menor importe.

SELECT TOP 2 R.id AS id_region, R.name AS region, SUM(P.total) AS total_acumulado
FROM region R 
JOIN clientes C ON C.id_region = R.id
JOIN pedido P ON P.id_cliente = C.id
GROUP BY R.id, R.name
ORDER BY total_acumulado

-- s) Obtener la ciudad y la dirección del almacén, el nombre del producto y 
-- la cantidad en existencia, omitiendo los primeros cuatro registros y 
-- mostrando los seis siguientes, con los registros sin existencia primero y 
-- el resto ordenado por nombre de producto.

SELECT A.ciudad AS ciudad_almacen, A.direccion AS direccion_almacen, 
P.nombre AS producto, ISNULL(I.cant_en_stock, 0) AS cant_existencias
FROM almacenes A
JOIN inventario I ON I.id_almacenes = A.id
JOIN producto P ON P.id = I.Id_producto
ORDER BY 
CASE
	WHEN I.cant_en_stock = 0 THEN 1
	ELSE 2
END, nombre
OFFSET 4 ROWS
FETCH NEXT 6 ROWS ONLY
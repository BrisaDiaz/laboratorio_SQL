-- a. Crear una vista que muestre el número, nombre y región de todos los departamentos.
CREATE VIEW departamentos (numero, nombre, region) AS
SELECT D.id, D.nombre, R.name
FROM depto D
JOIN region R ON (R.id = D.id_region);

-- b. Crear una vista que muestre el id, nombre y país de los clientes junto con el apellido 
-- de su vendedor asignado (incluir clientes sin vendedor asignado).

CREATE VIEW resumen_clientes (id, nombre, pais, vendedor) AS
SELECT C.id, C.nombre, C.pais, E.apellido
FROM clientes C
LEFT JOIN empleados E ON (E.id = C.id_vendedor);

-- c. Crear una vista llamada resumen_pedidos que muestre el número de pedido, 
-- la fecha en que fue realizado, el nombre del cliente y el importe acumulado 
-- de sus ítems (cantidad * precio), considerando únicamente los pedidos en estado
-- completo (pedido_completo = 'S') que tengan más de 2 ítems distintos.

CREATE VIEW resumen_pedidos (id, fecha_pedido, nombre_cliente, total_acumulado) AS
SELECT P.id, P.fecha_pedido, C.nombre, SUM(I.cantidad * I.precio) AS total_acumulado
FROM pedido P
JOIN clientes C ON (C.id = P.id_cliente)
JOIN item I ON (I.ord_id = P.id)
WHERE P.pedido_completo = 'S'
GROUP BY P.id, P.fecha_pedido, C.nombre
HAVING COUNT(DISTINCT I.Id_producto) > 2;

-- d. Crear una vista que liste los productos que tienen stock disponible en almacenes de Brasil o USA,
-- mostrando id del producto, nombre, país del almacén y cantidad en stock. Considerar solo registros 
-- donde haya stock mayor a cero.

CREATE VIEW productos_en_brasil_USA (id, nombre, pais_almacen, catidad_en_stock) AS
SELECT P.id, P.nombre, A.pais, I.cant_en_stock
FROM producto P
JOIN inventario I ON (I.Id_producto = P.id)
JOIN almacenes A ON (A.id = I.id_almacenes)
WHERE a.pais IN ('Brasil', 'USA')
AND I.cant_en_stock > 0;

-- e. Crear una vista que muestre, para cada región, el nombre de la región, 
-- la cantidad de empleados asignados a departamentos de esa región y el salario promedio de los mismos. 
-- Asegurarse de que la vista no permita inconsistencias si se intenta modificar 
-- datos a través de ella (o dejar explícita la restricción correspondiente).

CREATE VIEW resumen_regiones (nombre, cant_empleados, salario_promedio) AS
SELECT R.name, COUNT(E.id), AVG(E.salario)
FROM region R
JOIN depto D ON (D.id_region = R.id)
JOIN empleados E ON (E.depto_id = D.id)
GROUP BY R.name
WITH CHECK OPTION;


-- Subconsultas 

-- a) Mostrar el nombre, apellido y dia de ingreso de todos los empleados que estan en el mismo 
-- departamento del empleado que se apellida Magee. 

SELECT nombre, apellido, DAY(fecha_ingreso) AS dia_ingreso
FROM empleados
WHERE depto_id = (
					SELECT depto_id 
					FROM empleados 
					WHERE apellido = 'Magee'
					)

-- b) Mostrar el numero de empleado, nombre, apellido y nombre de usuario, para todos los empleados 
-- con salarios mayores que el salario promedio. 

SELECT id, nombre, apellido, id_usuario
FROM empleados
WHERE salario > (
					SELECT AVG(salario)
					FROM empleados
				)

-- c) Mostrar el apellido, numero de departamento y titulo para todos los empleados que esten 
-- asignados a la region 1 o 2. 

SELECT apellido, depto_id, titulo
FROM empleados
WHERE depto_id IN (
					SELECT id 
					FROM depto 
					WHERE id_region IN (1,2)
					)

-- d) Mostrar el nombre y salario de todos los empleados que estan a cargo de Ngao (apellido).

SELECT nombre, salario
FROM empleados
WHERE id_jefe = (
				SELECT id
				from empleados
				WHERE apellido LIKE 'Ngao'
				)

-- e) Mostrar el numero de empleado, nombre y apellido de todos los empleados con un salario mayor 
-- al salario promedio y que trabajen con cualquier empleado cuyo apellido contenga un "t".

SELECT id, nombre, apellido
FROM empleados
WHERE salario > (
					SELECT AVG(salario)
					FROM empleados
					)
AND depto_id IN (
					SELECT depto_id
					FROM empleados
					WHERE apellido LIKE '%t%'
					)

-- f) Mostrar para cada representante de ventas que se encuentre en la region 1 o 2 (es decir que es la 
-- region del empleado y no la del cliente), su apellido, los nombres de sus clientes y el total de 
-- ordenes de ventas de cada cliente.

SELECT E.apellido, C.nombre, COUNT(P.id_cliente) AS total_ordenes
FROM empleados E
JOIN pedido P ON (P.Ventas_rep_id = E.id)
JOIN clientes C ON (C.id = P.id_cliente)
WHERE E.depto_id IN (
						SELECT id
						FROM depto
						WHERE id_region IN (1,2)
					)
GROUP BY E.apellido, C.nombre

-- g) Listar el id y nombre de cada producto con el TOTAL de stock en todos los almacenes. Considerar 
-- solamente los productos que estan en al menos 5 almacenes diferentes y que existen en algun 
-- pedido del mes de agosto (no importa el ano) 

SELECT P.id, P.nombre, COUNT(I.cant_en_stock) AS stock_total
FROM producto P
JOIN inventario I ON (P.id = I.Id_producto)
WHERE 5 <= (
			SELECT COUNT(DISTINCT I2.id_almacenes)
			FROM inventario I2
			WHERE I2.Id_producto = P.id -- Referencia externa
			)
AND EXISTS (
			SELECT 1
			FROM pedido PE
			JOIN item IT ON (IT.ord_id = PE.id) AND (IT.Id_producto = P.id)  -- Referencia externa
			WHERE MONTH(PE.fecha_pedido) = 8
			)
GROUP BY P.id, P.nombre

-- h) Mostrar los nombres de los clientes y la cantidad de pedidos que realizaron, pero considerando 
-- solo los pedidos con mas de 6 items distintos. Ordenar por cantidad de pedidos.

SELECT C.nombre, COUNT(P.id_cliente) AS total_pedidos
FROM clientes C
JOIN pedido P ON (P.id_cliente = C.id)
WHERE 6 < (
			SELECT COUNT(I.ord_id)
			FROM item I
			WHERE I.ord_id = P.id  -- Referencia externa
			)
GROUP BY C.nombre
ORDER BY total_pedidos

-- i) Listar todas las regiones (id y nombre), y el nombre del cliente, pero solo del que mas pedidos 
-- realizo y dicha cantidad. Si hay 2 clientes o mas con la misma cantidad de pedidos para la misma 
-- region, se van a mostrar todos. Ordenar por codigo de region.

SELECT R.id, R.name, C.nombre, COUNT(P.id_cliente) AS total_pedidos
FROM region R
JOIN clientes C ON (C.id_region = R.id)
JOIN pedido P ON (P.id_cliente = C.id)
GROUP BY R.id, R.name, C.nombre
HAVING COUNT (P.id_cliente) >= ALL (
									SELECT COUNT(PE.id_cliente)
									FROM pedido PE
									JOIN clientes C2 ON (C2.id = PE.id_cliente) 
									AND (C2.id_region = R.id) -- Referencia externa
									GROUP BY PE.id_cliente
									)
ORDER BY R.id

-- j) Listar del almacen: id, ciudad, pais junto a la cantidad acumulada de cant_en_stock (tabla inventario),
-- solo para el almacen con mayor cantidad acumulada.

SELECT A.id, A.ciudad, A.pais, SUM(I.cant_en_stock) as cantidad_acumulada
FROM almacenes A
JOIN inventario I ON (A.id = I.id_almacenes)
GROUP BY A.id, A.ciudad, A.pais
HAVING SUM(I.cant_en_stock) >= ALL (
									SELECT SUM(I2.cant_en_stock)
									FROM almacenes A2
									JOIN inventario I2 ON (A2.id = I2.id_almacenes)
									GROUP BY A2.id
);

-- k) Mostrar el id, fecha y total del Pedido, id y nombre del Cliente, para los pedidos con totales entre 5000 
-- y 25000 de la region de Asia.

 SELECT P.id, P.fecha_pedido, P.id_cliente, C.nombre
 FROM pedido P
 JOIN clientes C ON (P.id_cliente = C.id)
 WHERE P.total BETWEEN 5000 AND 25000
 AND C.id_region = (
					SELECT id 
					FROM region
					WHERE nombre = 'Asia');
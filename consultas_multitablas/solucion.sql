-- Consultas multitablas 

-- a) Combinar las tablas de empleados y departamentos con el fin de visualizar el nombre del empleado, 
-- numero y nombre del departamento. 

SELECT E.nombre, E.depto_id, D.nombre
FROM empleados E
INNER JOIN depto D ON (E.depto_id = D.id);

-- b) Mostrar el numero de departamento, numero y nombre de region para todos los departamentos. 

SELECT D.nombre, D.id_region, R.name
FROM depto D
INNER JOIN region R ON (D.id_region = R.id);

-- c) Mostrar el apellido, nombre de la region y porcentaje de comision para todos los empleados que 
-- ganan una comision. 

SELECT E.apellido, R.name AS "region", E.porcent_comision AS "porcentaje comision"
FROM empleados E
INNER JOIN depto D ON (D.id = E.depto_id)
INNER JOIN region R ON (D.id_region = R.id)
WHERE E.porcent_comision IS NOT NULL;

-- d) Muestre el apellido, sueldo, numero y nombre de departamento de todos los empleados que trabajen 
-- en el departamento 44 que ademas ganen 1000 o mas, como asi tambien los empleados del departamento 42.

SELECT E.apellido, E.salario, E.depto_id, D.nombre
FROM empleados E
INNER JOIN depto D ON (E.depto_id = D.id)
WHERE (E.depto_id = 44 AND E.salario >= 1000)
OR E.depto_id = 42;

-- e) Mostrar el nombre y numero de empleado y el numero y nombre del jefe que le corresponde, a cada 
-- uno de los empleados. Incluir los empleados sin jefe. 

SELECT E.nombre AS "empleado", E.id AS "empleado_id", J.nombre AS "jefe", J.id AS "jefe_id"
FROM empleados E
LEFT JOIN empleados J ON (E.id_jefe = J.id);

-- f) Mostrar, sin repetir, los nombres y apellidos de los vendedores que han vendido articulos a clientes 
-- de USA o de Mexico en Setiembre de 1992. 

SELECT DISTINCT E.nombre, E.apellido
FROM empleados E
JOIN clientes C ON (C.id_vendedor = E.id)
JOIN pedido P ON (P.id_cliente = C.id)
WHERE C.pais IN ('Mexico', 'USA') 
AND YEAR(P.fecha_pedido) = 1992
AND MONTH(P.fecha_pedido) = 9;

-- g) Listar los items (todos los datos) cuya cantidad enviada mayor o igual a 500, junto con la fecha en la 
-- que fueron pedidos, y el nombre del vendedor. Ordenar por nro. de pedido, y nro. de item de pedido. 

SELECT I.*, P.fecha_pedido, E.nombre AS vendedor
FROM item I
JOIN pedido P ON (I.ord_id = P.id)
JOIN clientes C ON (C.id = P.id_cliente)
JOIN empleados E ON (C.id_vendedor = E.id)
WHERE I.cantidad_enviada >= 500
ORDER BY I.ord_id, I.item_id;

-- h) Mostrar todos los datos de los productos que se encuentran en un 90% o mas de su cantidad maxima 
-- en stock, en los almacenes de Brasil.

SELECT P.*
FROM producto P
JOIN inventario I ON (P.id = I.Id_producto)
JOIN almacenes A ON (I.id_almacenes = A.id)
WHERE A.pais = 'Brasil'
AND P.unidades >= (I.max_en_stock * 0.9);

-- i) Listar descrip_corta del producto, la ciudad del almacen y a cant_en_stock del inventario, 
-- para los productos cuyo nombre inicia con Pro y finaliza con Boot, y tambien, en el mismo resultado,
-- para los almacenes de la ciudad 'San Pablo', en donde el id_producto sea igual o superior a 50400.
-- Ordenar el resultado en forma descendente por cant_en_stock.

SELECT P.descripc_corta, A.pais,I.cant_en_stock
FROM producto P
JOIN inventario I ON (I.Id_producto = P.id)
JOIN almacenes A ON (I.id_almacenes = A.id)
WHERE (P.nombre LIKE 'Pro%'
AND P.nombre LIKE '%Boot')
OR (A.ciudad = 'San Pablo'
AND P.id >= 50400)
ORDER BY I.cant_en_stock DESC

-- j) Mostrar sin repetir el id, y apellido de los vendedores, junto al nombre del departamento en que trabaja,
-- de los vendedores asignados a clientes de las regiones 2, 4 o 6, cuyo estado sea desconocido.

SELECT DISTINCT C.id_vendedor, E.apellido, D.nombre
FROM clientes C
JOIN empleados E ON (C.id_vendedor = E.id)
JOIN depto D ON (E.depto_id = D.id)
WHERE C.id_region IN (2,4,6)
AND C.estado IS NULL;


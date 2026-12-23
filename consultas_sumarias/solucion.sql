-- Consultas sumarias

-- a) Muestre el numero de departamento y salario promedio, para aquellos departamentos que tienen 
-- un salario promedio de mas de $2000.

SELECT D.id, AVG(E.salario) AS salario_promedio
FROM depto D
JOIN empleados E ON (E.depto_id = D.id)
GROUP BY D.id
HAVING AVG(E.salario) > 2000;

-- b) Mostrar para cada pedido la cantidad de items que contiene y encabezar la columna con "Numero 
-- de Items". Ordenar el resultado por mayor cantidad de numero de items. 

SELECT P.id, COUNT(*) AS cantidad_items
FROM pedido P
JOIN item I ON (P.id = I.ord_id)
GROUP BY P.id
ORDER BY COUNT(*) DESC;

-- c) Mostrar el numero de gerente y salario del empleado a su cargo peor remunerado. Excluir
-- cualquier grupo donde el salario minimo sea inferior a $1000. Ordenar por salario. 

SELECT E.id_jefe, MIN(E.salario) AS salario_empleado
FROM empleados E
WHERE E.id_jefe IS NOT NULL
GROUP BY E.id_jefe
HAVING MIN(E.salario) >= 1000
ORDER BY MIN(E.salario)

-- d) Mostrar la diferencia entre el salario mas alto y el mas bajo.

SELECT MAX(E.salario) - MIN(E.salario)
FROM empleados E

-- e) Recuperar el numero y nombre de cada region y la cantidad de departamentos que existen dentro 
-- de cada una de ellas. 

SELECT R.id, R.name, COUNT(*) AS cantidad_departamentos
FROM region R
JOIN depto D ON (D.id_region = R.id)
GROUP BY R.id, R.name

-- f) Mostrar nombre de region, nombre de ciudad, nombre de producto y cantidad total en stock en todos
-- los almacenes solo si la cantidad en stock total se encuentra entre 180 y 200 unidades.

SELECT R.name AS region, A.ciudad, P.nombre AS producto, SUM(I.cant_en_stock) AS stock_total
FROM inventario I
JOIN almacenes A ON (I.id_almacenes = A.id)
JOIN producto P ON (I.Id_producto = P.id)
JOIN region R ON (A.region_id = R.id)
GROUP BY R.name, P.nombre, A.ciudad, P.nombre
HAVING SUM(I.cant_en_stock) BETWEEN 180 AND 200;

-- g) Obtener para cada franja salarial y departamento la cantidad de empleados 
-- y el salario promedio correspondiente, clasificando el salario como 'Inicial' 
-- cuando sea menor a 1000, 'Medio' cuando esté entre 1000 y 1450 (inclusive), 
-- y 'Superior' cuando supere los 1450 (considerando 'Sin salario' si no 
-- estuviera cargado)

WITH EmpleadosClasificados AS (
    SELECT
        D.nombre AS departamento,
        E.salario,
        E.id AS id_empleado,
        CASE
            WHEN E.salario IS NULL THEN 'Sin salario'
            WHEN E.salario < 1000 THEN 'Inicial'
            WHEN E.salario BETWEEN 1000 AND 1450 THEN 'Medio'
            WHEN E.salario > 1450 THEN 'Superior'
        END AS franja_salarial
    FROM depto D
    INNER JOIN empleados E ON E.depto_id = D.id
)
SELECT departamento, franja_salarial, COUNT(*) AS cant_empleados, AVG(salario) AS salario_promedio
FROM EmpleadosClasificados
GROUP BY departamento, franja_salarial

-- h) Obtener la cantidad de pedidos y el monto acumulado agrupados según si 
-- el pedido está completo o pendiente y según el tramo de su importe total: 
-- 'Chico' para importes menores a 5.000, 'Mediano' para importes entre 5.000 
-- y 50.000 (inclusive), y 'Grande' para importes superiores a 50.000.

WITH PedidosClasificados AS (
SELECT id AS id_pedido, 
ISNULL(total, 0) AS total, 
CASE 
	WHEN pedido_completo = 'S' THEN 'completo'
	ELSE 'pendiente'
END AS estado,
CASE 
	WHEN total < 5000 THEN 'Chico'
	WHEN total BETWEEN 5000 AND 50000 THEN 'Mediano'
	WHEN total > 50000 THEN 'Grande'
END AS tramo
FROM pedido)

SELECT estado, tramo, COUNT(*) AS cant_pedidos,SUM(total) AS monto_acum
FROM PedidosClasificados
GROUP BY estado, tramo
ORDER BY estado, tramo;


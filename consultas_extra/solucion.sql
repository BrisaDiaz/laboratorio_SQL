-- Ejercicios Extra

-- a. Listar nombre del departamento con mayor cantidad de empleados y dicha cantidad.

-- EL DEPARTAMENTO CON LA MAYOR CANTIDAD DE EMPLEADOS CONSIDERANDO QUE PERTENECEN A DIFERENTES REGIONES
SELECT D.nombre, COUNT(E.id) AS cantidad_empleados
FROM depto D
JOIN empleados E 
ON D.id = E.depto_id
GROUP BY D.id, D.nombre
HAVING COUNT(E.id) >= ALL (
                SELECT COUNT(E2.id)
                FROM empleados E2
                GROUP BY E2.depto_id
          );

-- EL DEPARTAMENTO CON LA MAYOR CANTIDAD DE EMPLEADOS SIN CONSIDERAR QUE PERTENECEN A DIFERENTES REGIONES
SELECT D.nombre, COUNT(E.depto_id) AS cantidad_empleados
FROM depto D
JOIN empleados E ON (D.id = E.depto_id)
GROUP BY D.nombre
HAVING COUNT(E.depto_id) >= ALL (
                                    SELECT COUNT(E2.depto_id)
                                    FROM empleados E2
                                    JOIN depto D2 ON (D2.id = E2.depto_id)
                                    GROUP BY D2.nombre
                                )

-- b. Mostrar la direccion (todos los datos) de cada almacen, y el nombre y apellido del jefe del mismo 
-- si es que lo tuviera. Ordenar inversamente por apellido.

SELECT A.*, E.nombre, E.apellido
FROM almacenes A
LEFT JOIN empleados E ON (A.id_jefe = E.id)
ORDER BY E.apellido DESC;

-- c. Listar codigo y nombre de cada region, solo si en sus almacenes hay mas de 2500 unidades en 
-- stock y tiene por lo menos 5 productos diferentes

SELECT R.id, R.name
FROM region R
WHERE 2500 < ALL (
                SELECT SUM(I.cant_en_stock)
                FROM inventario I
                JOIN almacenes A ON (I.id_almacenes = A.id) 
                AND (A.region_id = R.id) -- Referencia externa
                )
AND 5 <= (
            SELECT COUNT(DISTINCT I.Id_producto)
                FROM inventario I
                JOIN almacenes A ON (I.id_almacenes = A.id) 
                AND (A.region_id = R.id) -- Referencia externa
        )

-- d. Mostrar todos los productos y la cantidad total en todos sus almacenes. Considerar aquellos que 
-- tengan stock en al menos 2 almacenes distintos. Ordenar de mayor cantidad a menor.

SELECT P.id, P.nombre, SUM(I.cant_en_stock) AS stock_total
FROM producto P
INNER JOIN inventario I ON (I.Id_producto = P.id)
WHERE 2 <= (
                SELECT COUNT(DISTINCT I2.id_almacenes)
                FROM inventario I2
                WHERE I2.Id_producto = P.id
                )
GROUP BY P.id, P.nombre
ORDER BY stock_total DESC;


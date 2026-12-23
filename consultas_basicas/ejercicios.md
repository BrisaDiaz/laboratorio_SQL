# Consultas básicas

a. Mostrar los números de departamento, apellidos de los empleados y números de identificación de los gerentes de todos los empleados.

b. Muestre el apellido, sueldo anual y el porcentaje de comisión de todos los empleados.

c. Muestre el apellido, salario y compensación anual de los empleados. Calcule la compensación anual como el salario multiplicado por 12 más un bono único de 100 pesos. Luego, usando paréntesis altere el orden de precedencia y advierta diferencias en el cálculo. Finalmente titule la columna con “Compensación Anual”.

d. Muestre el apellido, salario, título y las comisiones calculadas de todos los empleados (`sueldo*comisión/100`).

e. Seleccione todos los nombres de los departamentos que contengan en el nombre una letra “O” (mayúscula). No mostrar filas duplicadas.

f. Escriba una consulta para mostrar el nombre, apellido y título del empleado cuyo nombre es Magee.

g. Mostrar todos los datos de los ítems junto con el precio total (`cantidad*precio`) nombrando a esa columna como "Total", para sólo el primer ítem de cada pedido.

h. Mostrar los empleados cuyo nombre comience en "C" y que en su tercera letra sea una "r".

i. Listar todos los pedidos realizados entre el 30 de agosto de 1992 y 5 de setiembre de 1992, sólo cuando el tipo de pago fue CREDITO, y que hayan sido enviadas dentro de los 15 días (la diferencia entre fecha de pedido y enviado). Ordenar el resultado por fecha de pedido en forma cronológicamente inversa.

j. ¿Cuál es el empleado que no tiene jefe? Muestre todos sus datos.

k. Encontrar qué clientes tienen vendedor asignado (no interesa saber quién es el vendedor, sólo mostrar los clientes que se saben que tienen algún vendedor).

l. Mostrar el id, el nombre y la dirección de los clientes de USA y que tienen como vendedor al de id 11. Ordenar por nombre inversamente según el alfabeto.

m. Mostrar id_producto, id_almacenes, punto_repedido y fecha_de_restock de los inventarios donde la fecha_de_restock sea conocida y el punto de repedido se encuentre entre 100 y 300 inclusive. Ordenar por id_almacenes de menor a mayor.

n. Obtener todos los datos de los pedidos del Cliente №150, cuya fecha de pedido está entre 1ro de enero de 2020 y el 31 de mayo del 2020, que supere los $150.000 y la fecha de envío sea en Junio del 2020. Ordenar los resultados por la fecha de pedido ascendente y el total descendente.

ñ. Obtener la fecha de pedido y el id_cliente de los pedidos atendidos por el representante de ventas con ID 5, en abril del año pasado, y cuya fecha de envío sea desconocida. Ordena los resultados por ID de cliente en orden descendente.

o. Obtener de cada empleado su número identificador, una clave formada por las tres primeras letras del apellido en mayúsculas pegadas al número del empleado, el nombre y apellido unidos en minúsculas, y cuántos caracteres tiene el apellido.

p. Limpieza de datos de contacto en clientes: Mostrar de cada cliente su nombre, la dirección quitando guiones o dobles espacios para dejarla prolija, y un teléfono que muestre un aviso por defecto cuando el dato falte o venga vacío.

q. Plazos y antigüedad de pedidos: Presentar de cada pedido su número, la fecha en que se realizó, una fecha estimada de entrega ubicada una semana después de la emisión, cuántos días pasaron desde que se emitió hasta hoy, y el importe total expresado con dos decimales y convertido a texto

r. Obtener el nombre de la región y el monto total de pedidos de las dos regiones con mayor facturación acumulada, ordenadas de mayor a menor importe.

s. Obtener la ciudad y la dirección del almacén, el nombre del producto y la cantidad en existencia, omitiendo los primeros cuatro registros y mostrando los seis siguientes, con los registros sin existencia primero y el resto ordenado por nombre de producto.
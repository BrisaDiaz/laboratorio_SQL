# Vistas

a. Crear una vista que muestre el número, nombre y región de todos los departamentos.

b. Crear una vista que muestre el id, nombre y país de los clientes junto con el apellido de su vendedor asignado (incluir clientes sin vendedor asignado).

c. Crear una vista llamada `resumen_pedidos` que muestre el número de pedido, la fecha en que fue realizado, el nombre del cliente y el importe acumulado de sus ítems `(cantidad * precio)`, considerando únicamente los pedidos en estado completo (pedido_completo = 'S') que tengan más de 2 ítems distintos.

d. Crear una vista que liste los productos que tienen stock disponible en almacenes de Brasil o USA, mostrando id del producto, nombre, país del almacén y cantidad en stock. Considerar solo registros donde haya stock mayor a cero.

e. Crear una vista que muestre, para cada región, el nombre de la región, la cantidad de empleados asignados a departamentos de esa región y el salario promedio de los mismos. Asegurarse de que la vista no permita inconsistencias si se intenta modificar datos a través de ella (o dejar explícita la restricción correspondiente).
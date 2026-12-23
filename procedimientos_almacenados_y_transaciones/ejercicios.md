# Procedimientos Almacenados

a. Crear un procedimiento almacenado que reciba el id de un departamento y devuelva la cantidad de empleados que trabajan en él.

b. Crear un procedimiento almacenado que reciba el id de un empleado y un porcentaje de aumento, y actualice su salario aplicando dicho porcentaje.

c. Crear un procedimiento almacenado que reciba un rango de fechas (`fecha_desde`, `fecha_hasta`) y liste los pedidos realizados en ese período junto con el nombre del cliente y el total facturado, ordenados de forma cronológica inversa.

d. Crear un procedimiento almacenado para registrar un pedido con su primer ítem (recibiendo id de cliente, vendedor, tipo de pago, id de producto, almacén, cantidad y precio), validando que el cliente exista, que haya stock suficiente en el almacén indicado y actualizando el inventario dentro de una transacción con control de errores y reversión (`ROLLBACK`) si algo falla.

e. Crear un procedimiento almacenado que, recibiendo el id de una región, un salario mínimo de referencia y un porcentaje de ajuste, revise los salarios de los empleados pertenecientes a los departamentos de esa región. A los empleados cuyo salario actual esté por debajo del umbral mínimo se les deberá aplicar el porcentaje de aumento indicado, omitiendo los que ya alcancen o superen ese monto (o no tengan salario definido). El proceso debe ejecutarse dentro de una transacción con puntos de guarda (`SAVE TRANSACTION`) para aislar fallos puntuales y devolver tanto los totales de registros afectados y omitidos (`OUTPUT`) como el detalle de cada empleado procesado.
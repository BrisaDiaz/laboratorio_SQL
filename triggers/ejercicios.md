# Triggers

a. Crear un disparador que, al incorporarse un nuevo ítem a un pedido, actualice el importe total del pedido sumando el valor correspondiente a ese ítem (cantidad por precio unitario).

b. Crear un disparador que rechace el alta o la modificación de un empleado si el salario asignado es menor o igual a cero.

c. Crear un disparador que, al registrarse un ítem en un pedido, descuente la cantidad solicitada de las existencias disponibles del producto en el almacén correspondiente y cancele la operación si no hay unidades suficientes.

d. Crear un disparador que registre en el historial de auditoría cada modificación del salario de un empleado (conservando el identificador del empleado, el salario anterior, el nuevo salario, la fecha del cambio y el usuario responsable), únicamente cuando el salario efectivamente cambie y rechazando cualquier incremento superior al 50 % en una misma operación.

e. Crear un disparador que, al registrar o modificar un pedido, verifique que el representante de ventas del pedido coincida con el vendedor asignado al cliente y rechace la operación si difieren; además, si el importe total del pedido supera el monto umbral establecido para pedidos de alto valor, deberá dejar constancia del evento en el registro correspondiente.
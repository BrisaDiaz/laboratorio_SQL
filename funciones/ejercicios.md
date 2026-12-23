# Funciones

a. Crear una función que reciba cantidad y precio unitario (pudiendo venir nulos) y devuelva el subtotal resultante (cantidad * precio), tratando valores faltantes como cero.

b. Crear una función que reciba el importe total de un pedido y devuelva su tramo como 'Chico' (menor a 5.000), 'Mediano' (entre 5.000 y 50.000, inclusive) o 'Grande' (mayor a 50.000), considerando valores nulos como cero.

c. Crear una función que reciba la existencia actual y el punto de reposición de un inventario y devuelva 'Sin stock' si la existencia es cero, 'Crítico' si es menor o igual al punto de reposición, o 'Normal' en caso contrario, manejando nulos de forma defensiva.

d. Crear una función que reciba un salario actual y un porcentaje de variación (por ejemplo, 10 para un 10 %) y devuelva el nuevo salario calculado, devolviendo NULL o tratando de forma segura si el salario base es nulo según la regla del enunciado.

e. Crear una función de tabla que reciba el identificador de un pedido y devuelva las filas de sus ítems con el nombre del producto, cantidad, precio, subtotal calculado y una marca indicando si el ítem supera un monto mínimo recibido por parámetro.

f. Crear una función de tabla que reciba el identificador de un producto y devuelva la ciudad, dirección y país de cada almacén donde esté registrado, junto con su existencia actual, punto de reposición y diferencia frente al punto de reposición.

g. Historial de pedidos de un cliente en un rango de fechas: Crear una función de tabla que reciba el identificador de un cliente, una fecha desde y una fecha hasta, y devuelva los pedidos realizados en ese período junto con su estado (completo o pendiente) y monto efectivo (usando el total registrado o el cálculo desde ítems si falta).
-- a. El área comercial necesita consultar los pedidos mostrando su número, 
-- fecha de pedido, fecha de envío, estado y monto total. Como no siempre tienen 
-- todos los datos a mano, el sistema debe permitir filtrar de forma opcional por cliente, 
-- por un rango de fechas (desde y hasta) o pedir únicamente los pedidos que ya estén 
-- completados. Si no se carga ningún filtro, tiene que devolver todos los pedidos.

CREATE OR ALTER PROCEDURE dbo.usp_buscar_pedidos_dinamico
    @id_cliente      INT  = NULL,
    @fecha_desde     DATE = NULL,
    @fecha_hasta     DATE = NULL,
    @completados     BIT  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @sql    NVARCHAR(MAX);
    DECLARE @params NVARCHAR(MAX) = N'
        @p_id_cliente  INT,
        @p_fecha_desde DATE,
        @p_fecha_hasta DATE,
        @p_completados BIT';

    SET @sql = N'
    SELECT
        P.id AS id_pedido,
        P.fecha_pedido,
        P.fecha_enviado,
        CASE
            WHEN P.pedido_completo = ''S'' THEN ''Completo''
            ELSE ''Pendiente''
        END AS estado,
        COALESCE(P.total, calc.subtotal, CAST(0 AS DECIMAL(18, 2))) AS monto_total
    FROM dbo.pedido AS P
    OUTER APPLY (
        SELECT
            CAST(SUM(COALESCE(I.cantidad, 0) * COALESCE(I.precio, 0)) AS DECIMAL(18, 2)) AS subtotal
        FROM dbo.item AS I
        WHERE I.ord_id = P.id
    ) AS calc
    WHERE 1 = 1';

    IF @id_cliente IS NOT NULL
        SET @sql += N' AND P.id_cliente = @p_id_cliente';

    IF @fecha_desde IS NOT NULL
        SET @sql += N' AND P.fecha_pedido >= @p_fecha_desde';

    IF @fecha_hasta IS NOT NULL
        SET @sql += N' AND P.fecha_pedido < DATEADD(DAY, 1, @p_fecha_hasta)';

    IF @completados = 1
        SET @sql += N' AND P.pedido_completo = ''S''';

    SET @sql += N' ORDER BY P.fecha_pedido DESC, P.id DESC;';

    EXEC sys.sp_executesql
        @stmt = @sql,
        @params = @params,
        @p_id_cliente = @id_cliente,
        @p_fecha_desde = @fecha_desde,
        @p_fecha_hasta = @fecha_hasta,
        @p_completados = @completados;
END;

-- b. Desde logística quieren ver un listado con la ciudad y el país del almacén, 
-- el nombre del producto, las unidades disponibles y el punto de reposición. 
-- Deben poder filtrar opcionalmente por un almacén y por un umbral máximo de revisión 
-- (mostrando las filas con stock igual o menor a ese valor), además de elegir si se incluyen 
-- o excluyen los registros con stock sin cargar. Si se eligen incluir los nulos, 
-- esas filas siguen apareciendo junto con el resultado del filtro.

CREATE OR ALTER PROCEDURE dbo.usp_controlar_stock_en_almacen
    @id_almacen         INT = NULL,
    @stock_min          INT = NULL,
    @incluir_stock_nulo BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @sql NVARCHAR(MAX);
    DECLARE @params NVARCHAR(MAX) = N'
        @p_id_almacen INT,
        @p_stock_min  INT';
    DECLARE @incluir_nulos BIT = COALESCE(@incluir_stock_nulo, 0);

    SET @sql = N'
    SELECT
        A.ciudad,
        A.pais,
        P.nombre,
        I.cant_en_stock,
        I.punto_repedido
    FROM dbo.inventario AS I
    INNER JOIN dbo.almacenes AS A
        ON I.id_almacenes = A.id
    INNER JOIN dbo.producto AS P
        ON I.Id_producto = P.id
    WHERE 1 = 1';

    IF @id_almacen IS NOT NULL
        SET @sql += N' AND A.id = @p_id_almacen';

    IF @stock_min IS NOT NULL
    BEGIN
        IF @incluir_nulos = 1
            SET @sql += N' AND (I.cant_en_stock <= @p_stock_min OR I.cant_en_stock IS NULL)';
        ELSE
            SET @sql += N' AND I.cant_en_stock <= @p_stock_min';
    END
    ELSE IF @incluir_nulos = 0
    BEGIN
        SET @sql += N' AND I.cant_en_stock IS NOT NULL';
    END;

    SET @sql += N' ORDER BY A.pais, A.ciudad, P.nombre;';

    EXEC sys.sp_executesql
        @stmt = @sql,
        @params = @params,
        @p_id_almacen = @id_almacen,
        @p_stock_min = @stock_min;
END;

-- c.Los vendedores necesitan buscar productos mostrando su nombre, descripción y precio sugerido.
-- Quieren poder escribir una parte del nombre para encontrar coincidencias y, opcionalmente, 
-- definir un precio mínimo y un precio máximo para acotar la lista.

CREATE OR ALTER PROCEDURE dbo.usp_consultar_catalogo_productos
    @parte_nombre NVARCHAR(100)  = NULL,
    @precio_min   DECIMAL(18, 2) = NULL,
    @precio_max   DECIMAL(18, 2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @parte_limpia NVARCHAR(100) = NULLIF(TRIM(@parte_nombre), N'');
    DECLARE @sql NVARCHAR(MAX);
    DECLARE @params NVARCHAR(MAX) = N'
        @p_parte_nombre NVARCHAR(100),
        @p_precio_min   DECIMAL(18, 2),
        @p_precio_max   DECIMAL(18, 2)';

    SET @sql = N'
    SELECT
        P.nombre,
        P.descripc_corta,
        COALESCE(P.precio_sugerido, CAST(0 AS DECIMAL(18, 2))) AS precio_sugerido
    FROM dbo.producto AS P
    WHERE 1 = 1';

    IF @parte_limpia IS NOT NULL
        SET @sql += N' AND P.nombre LIKE N''%'' + @p_parte_nombre + N''%''';

    IF @precio_min IS NOT NULL
        SET @sql += N' AND COALESCE(P.precio_sugerido, CAST(0 AS DECIMAL(18, 2))) >= @p_precio_min';

    IF @precio_max IS NOT NULL
        SET @sql += N' AND COALESCE(P.precio_sugerido, CAST(0 AS DECIMAL(18, 2))) <= @p_precio_max';

    SET @sql += N' ORDER BY P.nombre, P.descripc_corta, precio_sugerido, P.id;';

    EXEC sys.sp_executesql
        @stmt = @sql,
        @params = @params,
        @p_parte_nombre = @parte_limpia,
        @p_precio_min = @precio_min,
        @p_precio_max = @precio_max;
END;

-- d. Recursos Humanos pide ver la nómina de empleados (apellido, nombre, puesto, fecha de alta 
-- y salario) y poder decidir en el momento por cuál de esos datos ordenar la lista y 
-- si quieren verlo de menor a mayor o de mayor a menor. Si alguien pide ordenar por un dato 
-- no permitido o deja el campo vacío, no se debe ejecutar una consulta insegura ni romper  el reporte.

CREATE OR ALTER PROCEDURE dbo.usp_consultar_nomina_empleados
    @campo VARCHAR(40) = NULL, -- apellido / nombre / puesto / fecha_alta / salario
    @orden VARCHAR(4)  = NULL  -- ASC / DESC
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @campo_limpio VARCHAR(40) = NULLIF(LOWER(TRIM(@campo)), '');
    DECLARE @orden_limpio VARCHAR(4) = NULLIF(UPPER(TRIM(@orden)), '');

    -- Si viene un valor no permitido, cortar sin ejecutar SQL dinámico
    IF @campo_limpio IS NOT NULL
       AND @campo_limpio NOT IN ('apellido', 'nombre', 'puesto', 'fecha_alta', 'salario')
        RETURN;

    IF @orden_limpio IS NOT NULL
       AND @orden_limpio NOT IN ('ASC', 'DESC')
        RETURN;

    -- Mapeo seguro (whitelist) a columnas reales + QUOTENAME
    DECLARE @col_sql NVARCHAR(128) = CASE COALESCE(@campo_limpio, 'apellido')
        WHEN 'apellido'   THEN QUOTENAME(N'apellido')
        WHEN 'nombre'     THEN QUOTENAME(N'nombre')
        WHEN 'puesto'     THEN QUOTENAME(N'titulo')
        WHEN 'fecha_alta' THEN QUOTENAME(N'fecha_ingreso')
        WHEN 'salario'    THEN QUOTENAME(N'salario')
    END;

    DECLARE @dir_sql NVARCHAR(4) = COALESCE(@orden_limpio, N'ASC');

    DECLARE @sql NVARCHAR(MAX) = N'
    SELECT
        E.apellido,
        E.nombre,
        E.titulo        AS puesto,
        E.fecha_ingreso AS fecha_alta,
        E.salario
    FROM dbo.empleados AS E
    ORDER BY ' + N'E.' + @col_sql + N' ' + @dir_sql + N', E.id ASC;';

    EXEC sys.sp_executesql @stmt = @sql;
END;

-- e. El equipo administrativo necesita un reporte donde puedan elegir, mediante una lista 
-- de columnas permitidas, qué datos puntuales ver en pantalla: por ejemplo, en clientes 
-- nombre, ciudad y calificación crediticia, o en pedidos número, fecha y total. 
-- Solo se pueden mostrar las columnas habilitadas de ese conjunto; si alguien manda una 
-- columna inexistente o un dato interno/sensible, se rechaza o se ignora de forma segura 
-- sin ejecutar SQL dinámico con texto libre. Si la lista de columnas viene en NULL o vacía, 
-- se debe devolver el conjunto de columnas por defecto definido para ese reporte.

CREATE OR ALTER PROCEDURE dbo.usp_reporte_administrativo
    @entidad VARCHAR(40)  = NULL, -- cliente / pedido
    @campos  VARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @entidad_limpia VARCHAR(40)  = NULLIF(LOWER(TRIM(@entidad)), '');
    DECLARE @campos_limpio  VARCHAR(400) = NULLIF(LOWER(TRIM(@campos)), '');

    IF @entidad_limpia IS NULL
        SET @entidad_limpia = 'cliente';

    IF @entidad_limpia NOT IN ('cliente', 'pedido')
        RETURN;

    DECLARE @select_sql NVARCHAR(MAX) = N'';

    IF @campos_limpio IS NOT NULL
    BEGIN
        DECLARE cur_campos CURSOR FAST_FORWARD FOR
            SELECT DISTINCT LOWER(TRIM(value)) AS col
            FROM STRING_SPLIT(@campos_limpio, ',')
            WHERE TRIM(value) <> '';

        DECLARE @campo VARCHAR(50);
        DECLARE @expr_mapeada NVARCHAR(MAX);

        OPEN cur_campos;
        FETCH NEXT FROM cur_campos INTO @campo;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @expr_mapeada = NULL;

            IF @entidad_limpia = 'cliente'
                SET @expr_mapeada = CASE @campo
                    WHEN 'id'                      THEN N'C.' + QUOTENAME(N'id')
                    WHEN 'nombre'                  THEN N'C.' + QUOTENAME(N'nombre')
                    WHEN 'telefono'                THEN N'C.' + QUOTENAME(N'telefono')
                    WHEN 'direccion'               THEN N'C.' + QUOTENAME(N'direccion')
                    WHEN 'ciudad'                  THEN N'C.' + QUOTENAME(N'ciudad')
                    WHEN 'estado'                  THEN N'C.' + QUOTENAME(N'estado')
                    WHEN 'pais'                    THEN N'C.' + QUOTENAME(N'pais')
                    WHEN 'codigo_postal'           THEN N'C.' + QUOTENAME(N'cod_postal') + N' AS codigo_postal'
                    WHEN 'calificacion_crediticia' THEN N'C.' + QUOTENAME(N'calificacion_CREDITO') + N' AS calificacion_crediticia'
                    WHEN 'comentarios'             THEN N'C.' + QUOTENAME(N'comentarios')
                END;
            ELSE
                SET @expr_mapeada = CASE @campo
                    WHEN 'id'            THEN N'P.' + QUOTENAME(N'id')
                    WHEN 'fecha'         THEN N'P.' + QUOTENAME(N'fecha_pedido') + N' AS fecha'
                    WHEN 'fecha_enviado' THEN N'P.' + QUOTENAME(N'fecha_enviado')
                    WHEN 'total'         THEN N'P.' + QUOTENAME(N'total')
                    WHEN 'tipo_pago'     THEN N'P.' + QUOTENAME(N'tipo_pago')
                    WHEN 'estado_pedido' THEN N'CASE P.' + QUOTENAME(N'pedido_completo') + N' WHEN ''S'' THEN ''Completo'' ELSE ''Pendiente'' END AS estado_pedido'
                END;

            IF @expr_mapeada IS NOT NULL
            BEGIN
                IF @select_sql <> N''
                    SET @select_sql += N', ';

                SET @select_sql += @expr_mapeada;
            END;

            FETCH NEXT FROM cur_campos INTO @campo;
        END;

        CLOSE cur_campos;
        DEALLOCATE cur_campos;
    END;

    IF @select_sql = N''
    BEGIN
        IF @entidad_limpia = 'cliente'
            SET @select_sql = N'C.nombre, C.ciudad, C.calificacion_CREDITO AS calificacion_crediticia';
        ELSE
            SET @select_sql = N'P.id, P.fecha_pedido AS fecha, P.total';
    END;

    DECLARE @from_sql NVARCHAR(100) = CASE @entidad_limpia
        WHEN 'cliente' THEN N'dbo.clientes AS C'
        WHEN 'pedido'  THEN N'dbo.pedido AS P'
    END;

    DECLARE @order_sql NVARCHAR(100) = CASE @entidad_limpia
        WHEN 'cliente' THEN N' ORDER BY C.id;'
        WHEN 'pedido'  THEN N' ORDER BY P.id;'
    END;

    DECLARE @sql NVARCHAR(MAX) = N'SELECT ' + @select_sql + N' FROM ' + @from_sql + @order_sql;

    EXEC sys.sp_executesql @stmt = @sql;
END;

-- f. La gerencia de operaciones necesita un informe agrupado por almacén 
-- (mostrando ciudad y país) donde puedan elegir, en cada ejecución, qué cálculo 
-- ver sobre las unidades en stock: la suma total, el promedio por producto o 
-- la cantidad de artículos registrados. En los cálculos numéricos (suma y promedio),
-- los registros con stock sin cargar deben tratarse como 0. Si se pide un indicador 
-- no permitido o se deja vacío, el procedimiento no debe ejecutar SQL inseguro 
-- (debe aplicar un cálculo por defecto o rechazar la ejecución de forma controlada).

CREATE OR ALTER PROCEDURE dbo.usp_consultar_stock
    @calculo VARCHAR(10) = 'suma' -- suma / promedio / conteo
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @calculo_limpio VARCHAR(10) = COALESCE(NULLIF(LOWER(TRIM(@calculo)), ''), 'suma');

    IF @calculo_limpio NOT IN ('suma', 'promedio', 'conteo')
        RETURN;

    DECLARE @metrica NVARCHAR(MAX) = CASE @calculo_limpio
        WHEN 'suma'     THEN N'SUM(COALESCE(I.cant_en_stock, 0)) AS suma_total'
        WHEN 'promedio' THEN N'CAST(AVG(CAST(COALESCE(I.cant_en_stock, 0) AS DECIMAL(18, 2))) AS DECIMAL(18, 2)) AS promedio'
        WHEN 'conteo'   THEN N'COUNT(DISTINCT I.Id_producto) AS cant_articulos'
    END;

    DECLARE @sql NVARCHAR(MAX) = N'
    SELECT
        A.ciudad,
        A.pais,
        ' + @metrica + N'
    FROM dbo.almacenes AS A
    INNER JOIN dbo.inventario AS I
        ON I.id_almacenes = A.id
    GROUP BY A.id, A.ciudad, A.pais
    ORDER BY A.ciudad, A.pais, A.id;';

    EXEC sys.sp_executesql @stmt = @sql;
END;

-- g. El área de facturación necesita consultar los pedidos mostrando su número, 
-- fecha de pedido, fecha de envío, estado y monto total, pudiendo filtrar opcionalmente 
-- por cliente, rango de fechas (desde y hasta) o solo los pedidos completados; si no se 
-- carga ningún filtro, se devuelven todos. Además, el sistema debe informar aparte 
-- (como parámetro de salida o segundo resultado) cuántos pedidos en total cumplieron 
-- con esa búsqueda, asegurando que si no hay coincidencias devuelva 0.

CREATE OR ALTER PROCEDURE dbo.usp_buscar_pedidos_facturacion
    @id_cliente    INT          = NULL,
    @fecha_desde   DATE         = NULL,
    @fecha_hasta   DATE         = NULL,
    @completados   BIT          = NULL,
    @total_pedidos INT          = 0 OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    SET @total_pedidos = 0;

    DECLARE @where  NVARCHAR(MAX) = N' WHERE 1 = 1';
    DECLARE @sql    NVARCHAR(MAX);
    DECLARE @params NVARCHAR(MAX) = N'
        @p_id_cliente    INT,
        @p_fecha_desde   DATE,
        @p_fecha_hasta   DATE,
        @p_total_pedidos INT OUTPUT';

    IF @id_cliente IS NOT NULL
        SET @where += N' AND P.id_cliente = @p_id_cliente';

    IF @fecha_desde IS NOT NULL
        SET @where += N' AND P.fecha_pedido >= @p_fecha_desde';

    IF @fecha_hasta IS NOT NULL
        SET @where += N' AND P.fecha_pedido < DATEADD(DAY, 1, @p_fecha_hasta)';

    IF @completados = 1
        SET @where += N' AND P.pedido_completo = ''S''';
    ELSE IF @completados = 0
        SET @where += N' AND COALESCE(P.pedido_completo, '''') <> ''S''';

    SET @sql = N'
    SELECT
        P.id AS id_pedido,
        P.fecha_pedido,
        P.fecha_enviado,
        CASE
            WHEN P.pedido_completo = ''S'' THEN ''Completo''
            ELSE ''Pendiente''
        END AS estado,
        COALESCE(P.total, calc.subtotal, CAST(0 AS DECIMAL(18, 2))) AS monto_total
    FROM dbo.pedido AS P
    OUTER APPLY (
        SELECT
            CAST(SUM(COALESCE(I.cantidad, 0) * COALESCE(I.precio, 0)) AS DECIMAL(18, 2)) AS subtotal
        FROM dbo.item AS I
        WHERE I.ord_id = P.id
    ) AS calc' + @where + N'
    ORDER BY P.fecha_pedido DESC, P.id DESC;

    SELECT @p_total_pedidos = COUNT(*)
    FROM dbo.pedido AS P' + @where + N';';

    EXEC sys.sp_executesql
        @stmt            = @sql,
        @params          = @params,
        @p_id_cliente    = @id_cliente,
        @p_fecha_desde   = @fecha_desde,
        @p_fecha_hasta   = @fecha_hasta,
        @p_total_pedidos = @total_pedidos OUTPUT;
END;

-- h. La dirección comercial quiere ver un cuadro de doble entrada donde en las filas 
-- aparezcan las regiones o los clientes (a elección del usuario en cada ejecución, 
-- validando contra lista blanca) y en las columnas los años en los que hubo pedidos 
-- registrados, mostrando en cada cruce el monto total vendido. Como con el tiempo se 
-- suman años nuevos, las columnas deben armarse solas según los datos existentes en 
-- el sistema. Si en un cruce no hubo ventas, se debe mostrar 0 en lugar de NULL, 
-- y si no hay pedidos cargados, el reporte debe manejarlo sin romperse.

CREATE OR ALTER PROCEDURE dbo.usp_comparativa_ventas_pivot
    @agrupar_por VARCHAR(20) = 'cliente' -- 'cliente' | 'region'
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @modo VARCHAR(20) = COALESCE(NULLIF(LOWER(TRIM(@agrupar_por)), ''), 'cliente');
    IF @modo NOT IN ('cliente', 'region')
        RETURN;

    -- 1. Años existentes (si no hay pedidos, devolvemos estructura vacía)
    DECLARE @anios TABLE (anio INT PRIMARY KEY);
    INSERT INTO @anios (anio)
    SELECT DISTINCT YEAR(fecha_pedido)
    FROM dbo.pedido
    WHERE fecha_pedido IS NOT NULL;

    IF NOT EXISTS (SELECT 1 FROM @anios)
    BEGIN
        IF @modo = 'cliente'
            SELECT CAST(NULL AS INT) AS id_cliente, CAST(NULL AS VARCHAR(120)) AS cliente, CAST(0 AS DECIMAL(18,2)) AS total_general WHERE 1 = 0;
        ELSE
            SELECT CAST(NULL AS VARCHAR(80)) AS region, CAST(0 AS DECIMAL(18,2)) AS total_general WHERE 1 = 0;
        RETURN;
    END;

    -- 2. Columnas dinámicas para el PIVOT (una sola lista base)
    DECLARE @cols_pivot NVARCHAR(MAX) = N'';
    SELECT @cols_pivot += N',' + QUOTENAME(CAST(anio AS VARCHAR(4)))
    FROM @anios
    ORDER BY anio;
    SET @cols_pivot = STUFF(@cols_pivot, 1, 1, N'');

    -- 3. Definición de filas según lista blanca
    DECLARE @select_fila NVARCHAR(300) = CASE @modo
        WHEN 'cliente' THEN N'C.id AS id_cliente, C.nombre AS cliente'
        ELSE N'COALESCE(NULLIF(TRIM(C.estado), ''''), NULLIF(TRIM(C.pais), ''''), N''Sin región'') AS region'
    END;

    DECLARE @group_fila NVARCHAR(300) = CASE @modo
        WHEN 'cliente' THEN N'C.id, C.nombre'
        ELSE N'COALESCE(NULLIF(TRIM(C.estado), ''''), NULLIF(TRIM(C.pais), ''''), N''Sin región'')'
    END;

    -- 4. Consulta final (reutiliza el cálculo de monto con OUTER APPLY)
    DECLARE @sql NVARCHAR(MAX) = N'
    WITH ventas AS (
        SELECT
            ' + @select_fila + N',
            YEAR(P.fecha_pedido) AS anio,
            COALESCE(P.total, calc.subtotal, CAST(0 AS DECIMAL(18, 2))) AS monto
        FROM dbo.pedido AS P
        INNER JOIN dbo.clientes AS C ON P.id_cliente = C.id
        OUTER APPLY (
            SELECT CAST(SUM(COALESCE(I.cantidad, 0) * COALESCE(I.precio, 0)) AS DECIMAL(18, 2)) AS subtotal
            FROM dbo.item AS I
            WHERE I.ord_id = P.id
        ) AS calc
        WHERE P.fecha_pedido IS NOT NULL
    )
    SELECT *
    FROM ventas
    PIVOT (
        SUM(monto)
        FOR anio IN (' + @cols_pivot + N')
    ) AS PVT;';

    EXEC sys.sp_executesql @stmt = @sql;
END;
GO

-- i. El responsable de calidad de datos necesita revisar una o varias tablas permitidas 
-- del sistema para detectar cuántos registros tienen campos clave sin completar. 
-- Como el escaneo puede ser pesado, el procedimiento debe incluir una opción de 
-- vista previa (modo dry-run, activable o por defecto) que muestre en pantalla exactamente 
-- qué consulta se va a ejecutar sin correrla todavía; solo cuando se confirme la ejecución 
-- real se devuelven los conteos. Solo se pueden auditar tablas y columnas habilitadas 
-- en una lista blanca.

CREATE OR ALTER PROCEDURE dbo.usp_auditar_datos_faltantes
    @tablas       NVARCHAR(400) = NULL, -- ej: 'clientes,pedido' (NULL = todas las habilitadas)
    @solo_preview BIT           = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @preview BIT = COALESCE(@solo_preview, 1);

    -- Lista blanca explícita de tablas y columnas clave a auditar
    DECLARE @whitelist TABLE (
        tabla   SYSNAME NOT NULL,
        columna SYSNAME NOT NULL
    );

    INSERT INTO @whitelist (tabla, columna)
    VALUES
        (N'clientes',   N'nombre'),
        (N'clientes',   N'telefono'),
        (N'clientes',   N'direccion'),
        (N'clientes',   N'ciudad'),
        (N'pedido',     N'fecha_enviado'),
        (N'pedido',     N'total'),
        (N'producto',   N'descripc_corta'),
        (N'producto',   N'precio_sugerido'),
        (N'empleados',  N'titulo'),
        (N'empleados',  N'fecha_ingreso');

    DECLARE @filtros TABLE (tabla SYSNAME PRIMARY KEY);

    IF NULLIF(TRIM(@tablas), N'') IS NOT NULL
    BEGIN
        INSERT INTO @filtros (tabla)
        SELECT DISTINCT LOWER(TRIM(value))
        FROM STRING_SPLIT(@tablas, N',')
        WHERE TRIM(value) <> N'';
    END;

    -- Armar sentencias de auditoría solo sobre objetos validados
    DECLARE @auditorias TABLE (
        id        INT IDENTITY(1,1) PRIMARY KEY,
        tabla     SYSNAME NOT NULL,
        columna   SYSNAME NOT NULL,
        sql_query NVARCHAR(MAX) NOT NULL
    );

    INSERT INTO @auditorias (tabla, columna, sql_query)
    SELECT
        W.tabla,
        W.columna,
        N'SELECT '
            + QUOTENAME(W.tabla, N'''') + N' AS tabla, '
            + QUOTENAME(W.columna, N'''') + N' AS columna, '
            + N'COUNT(*) AS total_filas, '
            + N'SUM(CASE WHEN ' + QUOTENAME(W.columna) + N' IS NULL OR LTRIM(RTRIM(CAST(' + QUOTENAME(W.columna) + N' AS NVARCHAR(MAX)))) = N'''' THEN 1 ELSE 0 END) AS registros_faltantes '
            + N'FROM dbo.' + QUOTENAME(W.tabla) + N';'
    FROM @whitelist AS W
    WHERE NOT EXISTS (SELECT 1 FROM @filtros)
       OR EXISTS (
           SELECT 1
           FROM @filtros AS F
           WHERE LOWER(TRIM(F.tabla)) = LOWER(TRIM(W.tabla))
       )
    ORDER BY W.tabla, W.columna;

    IF @preview = 1
    BEGIN
        SELECT
            tabla,
            columna,
            sql_query AS consulta_preview
        FROM @auditorias
        ORDER BY id;
        RETURN;
    END;

    -- Ejecución real consolidada
    DECLARE @sql_union NVARCHAR(MAX) = N'';

    SELECT @sql_union +=
        CASE WHEN @sql_union = N'' THEN N'' ELSE N' UNION ALL ' END
        + N'(' + LEFT(sql_query, LEN(sql_query) - 1) + N')'
    FROM @auditorias
    ORDER BY id;

    IF @sql_union <> N''
    BEGIN
        SET @sql_union = N'
        SELECT tabla, columna, total_filas, registros_faltantes
        FROM (' + @sql_union + N') AS R
        ORDER BY tabla, columna;';

        EXEC sys.sp_executesql @stmt = @sql_union;
    END;
END;
GO

-- j. El área de compras necesita aplicar un porcentaje de aumento o descuento 
-- (positivo para aumento, negativo para descuento) a los productos cuyo precio sugerido 
-- esté dentro de un rango definido (desde y hasta, ambos inclusive), y al finalizar debe 
-- informar exactamente cuántos productos fueron modificados. El proceso debe validar que 
-- el rango sea coherente (desde <= hasta) y que el descuento no deje precios negativos o 
-- en cero si no corresponde. Toda la actualización debe ejecutarse de forma atómica: 
-- si ocurre cualquier error durante el proceso, no debe quedar ningún cambio aplicado a medias.

CREATE OR ALTER PROCEDURE dbo.usp_actualizar_precios_rango
    @precio_desde    DECIMAL(18, 2),
    @precio_hasta    DECIMAL(18, 2),
    @porcentaje      DECIMAL(9, 2), -- positivo = aumento, negativo = descuento
    @filas_afectadas INT = 0 OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @filas_afectadas = 0;

    -- Validaciones de negocio
    IF @precio_desde IS NULL OR @precio_hasta IS NULL OR @porcentaje IS NULL
        THROW 50001, 'Los parámetros @precio_desde, @precio_hasta y @porcentaje son obligatorios.', 1;

    IF @precio_desde < 0 OR @precio_hasta < 0 OR @precio_desde > @precio_hasta
        THROW 50002, 'Rango de precios inválido: verifique que sean >= 0 y que @precio_desde <= @precio_hasta.', 1;

    IF @porcentaje <= -100
        THROW 50003, 'El descuento no puede ser del 100% o mayor porque dejaría precios en cero o negativos.', 1;

    DECLARE @factor DECIMAL(18, 6) = 1.0 + (@porcentaje / 100.0);

    BEGIN TRY
        BEGIN TRANSACTION;

        EXEC sys.sp_executesql
            @stmt = N'
                UPDATE dbo.producto
                SET precio_sugerido = CAST(ROUND(precio_sugerido * @p_factor, 2) AS DECIMAL(18, 2))
                WHERE precio_sugerido IS NOT NULL
                  AND precio_sugerido >= @p_precio_desde
                  AND precio_sugerido <= @p_precio_hasta;',
            @params = N'
                @p_factor       DECIMAL(18, 6),
                @p_precio_desde DECIMAL(18, 2),
                @p_precio_hasta DECIMAL(18, 2)',
            @p_factor       = @factor,
            @p_precio_desde = @precio_desde,
            @p_precio_hasta = @precio_hasta;

        SET @filas_afectadas = @@ROWCOUNT;

        -- evitar precios <= 0 tras el ajuste
        IF EXISTS (
            SELECT 1
            FROM dbo.producto
            WHERE precio_sugerido IS NOT NULL
              AND precio_sugerido <= 0
              AND precio_sugerido >= @precio_desde * @factor - 0.01
              AND precio_sugerido <= @precio_hasta * @factor + 0.01
        )
            THROW 50004, 'La actualización generó precios no positivos; se revierte la transacción.', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SET @filas_afectadas = 0;
        THROW;
    END CATCH;
END;
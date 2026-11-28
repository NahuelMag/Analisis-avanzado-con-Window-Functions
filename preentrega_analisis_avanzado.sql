
-- ============================================================
-- PRE-ENTREGA: ANALISIS AVANZADO CON WINDOW FUNCTIONS
-- Motor de base de datos: PostgreSQL
--
-- OBJETIVO GENERAL:
-- Analizar la evolucion mensual de las ventas por categoria,
-- identificar las categorias con mayor facturacion y comparar
-- el rendimiento de cada mes contra el promedio historico.
--
-- FUNCIONES UTILIZADAS:
-- CTEs, DATE_TRUNC, SUM, RANK, AVG, OVER y CASE WHEN.
-- ============================================================


-- ============================================================
-- 1. PREPARACION DE LA ESTRUCTURA
--
-- La base original contiene las tablas clientes, producto
-- y ventas. Agregamos las categorias y fechas necesarias
-- para poder realizar el analisis temporal.
-- ============================================================


-- Crear la tabla categorias si todavia no existe.
-- SERIAL genera identificadores automaticamente.
-- PRIMARY KEY identifica cada categoria de forma unica.
-- UNIQUE evita nombres de categorias duplicados.
-- NOT NULL obliga a que cada categoria tenga un nombre.

CREATE TABLE IF NOT EXISTS categorias (
    categoria_id SERIAL PRIMARY KEY,
    nombre VARCHAR(50) UNIQUE NOT NULL
);


-- Agregar categoria_id a producto si la columna no existe.
-- Esta columna permite relacionar cada producto con su categoria.

ALTER TABLE producto
ADD COLUMN IF NOT EXISTS categoria_id INT;


-- Agregar fecha_venta a ventas si la columna no existe.
-- TIMESTAMP permite almacenar la fecha y hora de cada venta.

ALTER TABLE ventas
ADD COLUMN IF NOT EXISTS fecha_venta TIMESTAMP;


-- ============================================================
-- 2. PREPARACION DE DATOS DE EJEMPLO
-- ============================================================


-- Insertar tres categorias ilustrativas.
-- ON CONFLICT evita errores si los nombres ya existen.

INSERT INTO categorias (nombre) VALUES
    ('Categoria A'),
    ('Categoria B'),
    ('Categoria C')
ON CONFLICT (nombre) DO NOTHING;


-- Asignar categorias a los primeros cinco productos.
-- CASE permite asignar una categoria segun el ID del producto.
-- Las subconsultas obtienen el ID correspondiente a cada categoria.
-- WHERE evita modificar productos que ya tienen categoria.

UPDATE producto
SET categoria_id = CASE producto_id
    WHEN 1 THEN (
        SELECT categoria_id
        FROM categorias
        WHERE nombre = 'Categoria A'
    )
    WHEN 2 THEN (
        SELECT categoria_id
        FROM categorias
        WHERE nombre = 'Categoria B'
    )
    WHEN 3 THEN (
        SELECT categoria_id
        FROM categorias
        WHERE nombre = 'Categoria A'
    )
    WHEN 4 THEN (
        SELECT categoria_id
        FROM categorias
        WHERE nombre = 'Categoria C'
    )
    WHEN 5 THEN (
        SELECT categoria_id
        FROM categorias
        WHERE nombre = 'Categoria B'
    )
END
WHERE categoria_id IS NULL
AND producto_id BETWEEN 1 AND 5;


-- Crear la clave foranea entre producto y categorias
-- solamente si todavia no existe.
--
-- La clave foranea garantiza que cada categoria asignada
-- a un producto exista previamente en la tabla categorias.

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_producto_categoria'
          AND conrelid = 'producto'::regclass
    ) THEN

        ALTER TABLE producto
        ADD CONSTRAINT fk_producto_categoria
        FOREIGN KEY (categoria_id)
        REFERENCES categorias(categoria_id);

    END IF;
END $$;


-- Asignar fechas de ejemplo a las ventas que no tengan fecha.
--
-- CURRENT_TIMESTAMP obtiene la fecha y hora actuales.
-- INTERVAL permite restar una cantidad de tiempo.
-- Se generan fechas diferentes para distribuir las ventas.
--
-- IMPORTANTE:
-- Son fechas ficticias para practicar el analisis temporal.
-- Si existen fechas reales, deben conservarse.

UPDATE ventas
SET fecha_venta = CURRENT_TIMESTAMP - (
    ventas_id * INTERVAL '1 day'
)
WHERE fecha_venta IS NULL;


-- ============================================================
-- 3. ANALISIS AVANZADO DE VENTAS CON WINDOW FUNCTIONS
--
-- PROBLEMA DE NEGOCIO:
-- Analizar la evolucion mensual de las ventas por categoria,
-- identificar las categorias con mayor facturacion y comparar
-- cada periodo contra el promedio historico.
--
-- UTILIDAD:
-- Permite identificar categorias con buen rendimiento,
-- detectar caidas en las ventas y conocer la evolucion
-- acumulada de la facturacion a lo largo del tiempo.
-- ============================================================


-- WITH permite crear consultas temporales llamadas CTEs.
-- Dividimos el analisis en dos etapas para organizar
-- los calculos y facilitar la lectura de la consulta.


WITH ventas_mensuales AS (

    -- --------------------------------------------------------
    -- PRIMERA CTE: VENTAS MENSUALES
    --
    -- Agrupamos las ventas por mes y categoria.
    -- Calculamos la facturacion mensual de cada categoria.
    --
    -- DATE_TRUNC('month'):
    -- Normaliza las fechas al primer dia de cada mes.
    --
    -- SUM():
    -- Suma la facturacion de los productos vendidos
    -- pertenecientes a cada categoria durante ese mes.
    -- --------------------------------------------------------

    SELECT

        DATE_TRUNC('month', v.fecha_venta) AS mes,

        c.nombre AS categoria,

        -- Calcular la facturacion mensual.
        -- Se multiplica la cantidad vendida por el precio
        -- del producto y se suman todos los importes.

        SUM(
            v.cantidad * p.precio_producto
        ) AS monto

    FROM ventas v

    -- Relacionar cada venta con su producto para obtener
    -- el precio y la categoria correspondiente.

    INNER JOIN producto p
        ON v.producto_id = p.producto_id

    -- Obtener el nombre de la categoria de cada producto.

    INNER JOIN categorias c
        ON p.categoria_id = c.categoria_id

    -- Agrupar por mes y categoria.
    -- Cada fila representa las ventas de una categoria
    -- durante un determinado mes.

    GROUP BY
        DATE_TRUNC('month', v.fecha_venta),
        c.nombre
),


metricas_ventana AS (

    -- --------------------------------------------------------
    -- SEGUNDA CTE: METRICAS DE VENTANA
    --
    -- Utilizamos los resultados de ventas_mensuales para
    -- calcular el ranking y las ventas acumuladas.
    --
    -- RANK():
    -- Clasifica las categorias segun su facturacion mensual.
    --
    -- PARTITION BY mes:
    -- Reinicia el ranking para cada mes.
    --
    -- ORDER BY monto DESC:
    -- Ordena las categorias desde la mayor facturacion
    -- hasta la menor.
    --
    -- SUM() OVER():
    -- Calcula las ventas acumuladas de cada categoria.
    --
    -- PARTITION BY categoria:
    -- Mantiene un acumulado independiente por categoria.
    --
    -- ORDER BY mes:
    -- Establece el orden cronologico de las ventas.
    -- --------------------------------------------------------

    SELECT

        mes,
        categoria,
        monto,

        -- Ranking mensual de categorias.
        RANK() OVER (
            PARTITION BY mes
            ORDER BY monto DESC
        ) AS ranking,

        -- Acumulado historico de ventas por categoria.
        SUM(monto) OVER (
            PARTITION BY categoria
            ORDER BY mes
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS ventas_acumuladas

    FROM ventas_mensuales
)


-- ============================================================
-- 4. SELECT FINAL: REPORTE DE ANALISIS
--
-- Presentamos los identificadores, las metricas calculadas
-- y una comparativa contra el promedio historico.
-- ============================================================


SELECT

    -- IDENTIFICADORES:
    -- Mostrar el periodo en formato año-mes y su categoria.

    TO_CHAR(mes, 'YYYY-MM') AS mes,

    categoria,


    -- METRICA BASE:
    -- Facturacion total de la categoria durante ese mes.

    monto AS venta_mensual,


    -- RANKING:
    -- Posicion de la categoria segun sus ventas mensuales.

    ranking,


    -- ACUMULADO:
    -- Facturacion acumulada de la categoria a traves del tiempo.

    ventas_acumuladas,


    -- COMPARATIVA:
    -- AVG() OVER() calcula el promedio historico de ventas
    -- de cada categoria considerando todos sus meses.
    --
    -- PARTITION BY categoria:
    -- Calcula un promedio independiente para cada categoria.
    --
    -- CASE WHEN:
    -- Compara la venta mensual con el promedio historico.
    --
    -- Si la venta alcanza o supera el promedio:
    -- Devuelve 'Exitoso'.
    --
    -- Si la venta queda por debajo del promedio:
    -- Devuelve 'Bajo el promedio'.

    CASE

        WHEN monto >= AVG(monto) OVER (
            PARTITION BY categoria
        )

        THEN 'Exitoso'

        ELSE 'Bajo el promedio'

    END AS comparativa


FROM metricas_ventana


-- Ordenar los resultados cronologicamente.
-- Dentro de cada mes, mostrar primero las categorias
-- con mejor posicion en el ranking.

ORDER BY
    mes ASC,
    ranking ASC,
    categoria ASC;


-- ============================================================
-- FIN DEL SCRIPT
-- ============================================================

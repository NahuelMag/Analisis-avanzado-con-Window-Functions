# 📊 Análisis Avanzado de Ventas con Window Functions

## 📌 Descripción del proyecto

Este proyecto corresponde a la pre-entrega de análisis avanzado de datos con SQL, utilizando **PostgreSQL**.

El objetivo es desarrollar una consulta de análisis de ventas que permita estudiar la evolución mensual de la facturación por categoría, identificar las categorías con mejor rendimiento y comparar las ventas de cada período contra su promedio histórico.

Para resolver el escenario se utilizan **Common Table Expressions (CTEs), Window Functions y estructuras condicionales**, organizando los cálculos en diferentes etapas para obtener un reporte claro y útil para la toma de decisiones comerciales.

## 🎯 Objetivos

- Analizar la facturación mensual de cada categoría de productos.
- Identificar las categorías con mayores ventas en cada período.
- Calcular la evolución acumulada de las ventas por categoría.
- Comparar el rendimiento mensual contra el promedio histórico.
- Aplicar funciones de ventana para realizar análisis sin perder el nivel de detalle mensual.

## 🛠️ Tecnologías utilizadas

- **PostgreSQL:** motor de base de datos relacional.
- **SQL:** lenguaje utilizado para las consultas y transformaciones.
- **pgAdmin 4 / DBeaver:** herramientas para ejecutar y administrar los scripts SQL.
- **GitHub:** plataforma para almacenar y compartir el proyecto.

## 🗄️ Estructura de la base de datos

El análisis utiliza tres tablas principales:

| Tabla | Descripción |
|---|---|
| `ventas` | Registra las transacciones, cantidades vendidas, productos y fechas. |
| `producto` | Contiene los productos, sus precios y la categoría asociada. |
| `categorias` | Almacena los nombres e identificadores de las categorías. |

### Relaciones entre tablas

- `ventas.producto_id` → `producto.producto_id`
- `producto.categoria_id` → `categorias.categoria_id`

La relación entre estas tablas permite obtener la categoría correspondiente a cada venta y calcular la facturación mensual.

## 🧠 Desarrollo de la consulta

La consulta principal se organiza en dos CTEs y un SELECT final.

### 1. CTE: `ventas_mensuales`

Primera etapa del análisis.

Se agrupan las ventas por mes y categoría utilizando:

- `DATE_TRUNC('month', fecha_venta)`: normaliza las fechas para agrupar las transacciones mensualmente.
- `SUM()`: calcula la facturación total de cada categoría durante cada mes.

La facturación se obtiene multiplicando la cantidad vendida por el precio del producto:

`cantidad * precio_producto`

El resultado es una tabla temporal con una fila por cada combinación de mes y categoría.

### 2. CTE: `metricas_ventana`

Segunda etapa del análisis.

A partir de los resultados de `ventas_mensuales`, se incorporan dos métricas mediante funciones de ventana.

**Ranking mensual con `RANK()`**

Clasifica las categorías según su facturación dentro de cada mes.

- `PARTITION BY mes`: reinicia el ranking para cada período.
- `ORDER BY monto DESC`: ordena las categorías desde la mayor hasta la menor facturación.

**Ventas acumuladas con `SUM() OVER()`**

Calcula la evolución acumulada de la facturación de cada categoría a través de los meses.

- `PARTITION BY categoria`: mantiene un acumulado independiente para cada categoría.
- `ORDER BY mes`: establece el orden cronológico.
- `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW`: acumula los importes desde la primera fila hasta el período actual.

### 3. SELECT final: reporte de análisis

La consulta principal presenta los resultados e incorpora una comparación contra el promedio histórico mediante `AVG() OVER()` y `CASE WHEN`.

El promedio se calcula de manera independiente para cada categoría utilizando:

`PARTITION BY categoria`

La clasificación se realiza con la siguiente lógica:

| Condición | Resultado |
|---|---|
| Venta mensual igual o superior al promedio histórico | `Exitoso` |
| Venta mensual inferior al promedio histórico | `Bajo el promedio` |

De esta manera, se puede identificar qué categorías tienen un rendimiento superior o inferior a su comportamiento histórico.

## 📈 Resultado esperado

El reporte final contiene las siguientes columnas:

| Columna | Descripción |
|---|---|
| `mes` | Período de la venta en formato año-mes. |
| `categoria` | Nombre de la categoría del producto. |
| `venta_mensual` | Facturación total de la categoría durante el mes. |
| `ranking` | Posición de la categoría según sus ventas en ese período. |
| `ventas_acumuladas` | Facturación acumulada de la categoría a través del tiempo. |
| `comparativa` | Indicador del rendimiento mensual respecto al promedio histórico. |

## ▶️ Cómo ejecutar el proyecto

1. Clonar o descargar este repositorio.
2. Abrir pgAdmin 4 o DBeaver.
3. Conectarse a una base de datos PostgreSQL.
4. Abrir el archivo `preentrega_analisis_avanzado.sql`.
5. Ejecutar el script.
6. Consultar los resultados generados por la consulta final.

**Importante:** el script contempla la preparación de las tablas, categorías y fechas necesarias. Las fechas generadas automáticamente son datos ficticios utilizados con fines de práctica. Si se dispone de fechas reales de transacciones, deben utilizarse para obtener resultados representativos.

## 📚 Conceptos SQL aplicados

- Common Table Expressions (CTEs).
- Funciones de agregación: `SUM()` y `AVG()`.
- Funciones de ventana: `RANK()` y `SUM() OVER()`.
- Particionamiento de datos: `PARTITION BY`.
- Ordenamiento de ventanas: `ORDER BY`.
- Delimitación de ventanas: `ROWS BETWEEN`.
- Normalización de fechas: `DATE_TRUNC()`.
- Lógica condicional: `CASE WHEN`.
- Relaciones entre tablas mediante `INNER JOIN`.

## 💼 Aplicación al negocio

Este análisis permite transformar los registros de ventas en información útil para la toma de decisiones comerciales.

A través del ranking se pueden identificar las categorías líderes de cada período. El acumulado permite observar su evolución a lo largo del tiempo, mientras que la comparación contra el promedio histórico ayuda a detectar períodos de mejor o peor rendimiento.

La combinación de estas métricas facilita el seguimiento de resultados y contribuye a identificar oportunidades de mejora en la estrategia comercial.

---

**Proyecto académico – Análisis avanzado con SQL y PostgreSQL.**

-- ============================================================
-- FINPAY - PROYECTO FINAL DE BASES DE DATOS SQL (CODERHOUSE)
-- Archivo: analisis.sql
-- Base de datos: capstone_project | Esquema: public
-- ============================================================
-- PROBLEMA DE NEGOCIO
-- Comprender el uso de servicios de pagos digitales, identificar
-- los clientes que mas comisiones generan y analizar la evolucion
-- de la actividad para apoyar decisiones comerciales.
--
-- REQUISITOS PREVIOS
-- 1. Ejecutar estructura.sql en una base capstone_project vacia.
-- 2. Importar los cinco CSV de datos/ en el orden documentado.
-- 3. Ejecutar post_carga.sql para actualizar las secuencias SERIAL.
--
-- Este script es SOLO DE LECTURA: no modifica datos originales.
-- Las operaciones del dataset son ficticias y todos los importes
-- se interpretan en ARS. Ejecutar el archivo completo o cada
-- sentencia SELECT individualmente desde DBeaver.
-- ============================================================

-- ------------------------------------------------------------
-- 1. DIAGNOSTICO DE NULOS EN OPERACIONES
-- Problema: detectar valores ausentes antes de elaborar reportes;
-- una comision sin dato NO significa necesariamente comision cero.
-- ------------------------------------------------------------
SELECT
    COUNT(*) AS total_operaciones,
    COUNT(*) FILTER (WHERE fecha_operacion IS NULL) AS fechas_nulas,
    COUNT(*) FILTER (WHERE monto IS NULL) AS montos_nulos,
    COUNT(*) FILTER (WHERE comision IS NULL) AS comisiones_nulas,
    COUNT(*) FILTER (WHERE referencia IS NULL) AS referencias_nulas
FROM public.operaciones;

-- ------------------------------------------------------------
-- 2. DIAGNOSTICO DE CONTACTO
-- Problema: una cadena vacia o con espacios no es NULL en SQL.
-- NULLIF permite considerar ambos casos como dato no informado
-- en el reporte, sin modificar los telefonos guardados.
-- ------------------------------------------------------------
SELECT
    COUNT(*) AS total_clientes,
    COUNT(*) FILTER (WHERE telefono IS NULL) AS telefonos_nulos,
    COUNT(*) FILTER (
        WHERE NULLIF(BTRIM(telefono), '') IS NULL
    ) AS telefonos_no_informados
FROM public.clientes;

-- ------------------------------------------------------------
-- 3. DIAGNOSTICO DE COMISIONES POR ESTADO
-- Problema: determinar si los faltantes corresponden a operaciones
-- no concluidas o a movimientos completados que requieren estimacion.
-- ------------------------------------------------------------
SELECT
    estado,
    COUNT(*) AS total_operaciones,
    COUNT(*) FILTER (WHERE comision IS NULL) AS comisiones_nulas,
    COUNT(*) FILTER (WHERE comision IS NOT NULL) AS comisiones_registradas
FROM public.operaciones
GROUP BY estado
ORDER BY estado;

-- ------------------------------------------------------------
-- 4. CONTROL DE IMPORTES INVALIDOS
-- Problema: comprobar si existen importes no positivos o comisiones
-- negativas antes de incluirlos en las metricas de negocio.
-- ------------------------------------------------------------
SELECT
    COUNT(*) AS total_operaciones,
    COUNT(*) FILTER (WHERE monto <= 0) AS montos_invalidos,
    COUNT(*) FILTER (WHERE comision < 0) AS comisiones_negativas,
    COUNT(*) FILTER (
        WHERE estado = 'Completada' AND comision IS NULL
    ) AS comisiones_pendientes_de_estimacion
FROM public.operaciones;

-- ------------------------------------------------------------
-- 5. CONTROL DE COBERTURA TEMPORAL
-- Problema: saber que meses abarca el dataset, para interpretar
-- correctamente las tendencias y evitar periodos incompletos.
-- ------------------------------------------------------------
SELECT
    MIN(fecha_operacion)::DATE AS primera_operacion,
    MAX(fecha_operacion)::DATE AS ultima_operacion,
    COUNT(DISTINCT DATE_TRUNC('month', fecha_operacion)) AS meses_con_actividad
FROM public.operaciones;

-- ------------------------------------------------------------
-- 6. CONTROL DE REFERENCIAS DUPLICADAS
-- Problema: evitar contar varias veces una misma operacion.
-- Si la consulta no devuelve filas, no hay referencias repetidas.
-- ------------------------------------------------------------
SELECT
    referencia,
    COUNT(*) AS cantidad
FROM public.operaciones
WHERE referencia IS NOT NULL
GROUP BY referencia
HAVING COUNT(*) > 1;

-- ------------------------------------------------------------
-- 7. TRANSFORMACION DE COMISIONES PARA EL ANALISIS
-- Problema: las comisiones NULL de operaciones completadas
-- impiden medir adecuadamente los ingresos estimados.
-- Regla: usar la comision registrada; si falta en una operacion
-- completada, estimarla aplicando la tarifa del producto.
-- Pendientes/rechazadas: ingreso reconocido en el reporte = 0.
-- ADVERTENCIA: las comisiones calculadas son ESTIMACIONES basadas
-- en la tarifa del dataset, no comprobantes de cobro historicos.
-- ------------------------------------------------------------
SELECT
    o.id_operacion,
    p.nombre_producto,
    o.estado,
    o.monto,
    o.comision AS comision_original,
    CASE
        WHEN o.estado = 'Completada' THEN
            COALESCE(
                o.comision,
                ROUND(o.monto * p.comision_porcentaje / 100, 2)
            )
        ELSE 0
    END AS comision_para_analisis
FROM public.operaciones AS o
INNER JOIN public.productos_financieros AS p
    ON o.id_producto = p.id_producto
ORDER BY o.id_operacion;

-- ============================================================
-- ANALISIS DE NEGOCIO
-- ============================================================

-- ------------------------------------------------------------
-- 8. TOP 5 CLIENTES POR INGRESOS DE COMISIONES
-- Pregunta de negocio: ¿Que clientes generan mas ingresos para
-- FinPay y como se relaciona ese aporte con su volumen operado?
-- Se consideran solamente operaciones completadas.
-- Las comisiones faltantes se estiman a la tarifa del servicio.
-- ------------------------------------------------------------
SELECT
    c.id_cliente,
    c.nombre,
    c.apellido,
    COUNT(o.id_operacion) AS operaciones_completadas,
    SUM(o.monto) AS volumen_operado,
    SUM(
        COALESCE(
            o.comision,
            ROUND(o.monto * p.comision_porcentaje / 100, 2)
        )
    ) AS ingresos_comisiones
FROM public.clientes AS c
INNER JOIN public.cuentas AS cu
    ON c.id_cliente = cu.id_cliente
INNER JOIN public.operaciones AS o
    ON cu.id_cuenta = o.id_cuenta
INNER JOIN public.productos_financieros AS p
    ON o.id_producto = p.id_producto
WHERE o.estado = 'Completada'
GROUP BY c.id_cliente, c.nombre, c.apellido
ORDER BY ingresos_comisiones DESC, c.id_cliente
LIMIT 5;

-- ------------------------------------------------------------
-- 9. EVOLUCION MENSUAL DE ACTIVIDAD E INGRESOS
-- Pregunta de negocio: ¿Como cambia mensualmente la cantidad
-- de operaciones completadas, el volumen y las comisiones?
-- No se confunde el dinero procesado con ingresos de FinPay.
-- ------------------------------------------------------------
SELECT
    DATE_TRUNC('month', o.fecha_operacion)::DATE AS mes,
    COUNT(o.id_operacion) AS operaciones_completadas,
    SUM(o.monto) AS volumen_operado,
    SUM(
        COALESCE(
            o.comision,
            ROUND(o.monto * p.comision_porcentaje / 100, 2)
        )
    ) AS ingresos_comisiones
FROM public.operaciones AS o
INNER JOIN public.productos_financieros AS p
    ON o.id_producto = p.id_producto
WHERE o.estado = 'Completada'
GROUP BY DATE_TRUNC('month', o.fecha_operacion)
ORDER BY mes;

-- ------------------------------------------------------------
-- 10. TRES SERVICIOS FINANCIEROS MENOS UTILIZADOS
-- Pregunta de negocio: ¿Que servicios tienen menor actividad
-- y ameritan investigar posibles barreras de adopcion?
-- LEFT JOIN conserva servicios sin operaciones completadas;
-- COUNT ya devuelve cero en ese caso, COALESCE lo explicita.
-- ------------------------------------------------------------
SELECT
    p.id_producto,
    p.nombre_producto,
    c.nombre_categoria,
    COALESCE(COUNT(o.id_operacion), 0) AS operaciones_completadas
FROM public.productos_financieros AS p
INNER JOIN public.categorias AS c
    ON p.id_categoria = c.id_categoria
LEFT JOIN public.operaciones AS o
    ON p.id_producto = o.id_producto
    AND o.estado = 'Completada'
GROUP BY p.id_producto, p.nombre_producto, c.nombre_categoria
ORDER BY operaciones_completadas ASC, p.id_producto
LIMIT 3;

-- ------------------------------------------------------------
-- 11. RANKING DE SERVICIOS POR CATEGORIA (WINDOW FUNCTION)
-- Pregunta de negocio: ¿Cuales son los servicios lideres dentro
-- de cada categoria, medidos por operaciones completadas?
-- La CTE agrega por producto; RANK() asigna posiciones
-- reiniciando el ranking en cada categoria.
-- ------------------------------------------------------------
WITH operaciones_por_producto AS (
    SELECT
        c.nombre_categoria,
        p.id_producto,
        p.nombre_producto,
        COUNT(o.id_operacion) AS operaciones_completadas
    FROM public.productos_financieros AS p
    INNER JOIN public.categorias AS c
        ON p.id_categoria = c.id_categoria
    LEFT JOIN public.operaciones AS o
        ON p.id_producto = o.id_producto
        AND o.estado = 'Completada'
    GROUP BY c.nombre_categoria, p.id_producto, p.nombre_producto
)
SELECT
    nombre_categoria,
    nombre_producto,
    operaciones_completadas,
    RANK() OVER (
        PARTITION BY nombre_categoria
        ORDER BY operaciones_completadas DESC
    ) AS ranking_categoria
FROM operaciones_por_producto
ORDER BY nombre_categoria, ranking_categoria, id_producto;

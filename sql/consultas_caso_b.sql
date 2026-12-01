-- Proyecto final Big Data - Open Library
-- Caso B: Analisis de valoraciones
-- Snapshot: 2026-11-30

\timing on
\pset pager off

-- CONSULTA 1
-- Obras con valoracion perfecta y pocos votos

\echo === Q1. Valoraciones perfectas con pocos votos ===

SELECT
    o.titulo,
    COUNT(*) AS votos,
    ROUND(AVG(f.valor), 2) AS promedio
FROM estrella.fact_valoracion f
JOIN estrella.dim_obra o USING (obra_sk)
GROUP BY o.obra_sk, o.titulo
HAVING AVG(f.valor) = 5
    AND COUNT(*) < 30
ORDER BY votos DESC, o.titulo
LIMIT 10;


-- CONSULTA 2
-- Obras con mayor desacuerdo entre lectores

\echo === Q2. Obras con mayor dispersion de valoraciones ===

SELECT
    o.titulo,
    COUNT(*) AS votos,
    ROUND(AVG(f.valor), 2) AS promedio,
    ROUND(STDDEV(f.valor), 2) AS desviacion
FROM estrella.fact_valoracion f
JOIN estrella.dim_obra o USING (obra_sk)
GROUP BY o.obra_sk, o.titulo
HAVING COUNT(*) >= 30
ORDER BY desviacion DESC, votos DESC
LIMIT 10;


-- CONSULTA 3
-- Distribucion porcentual de las valoraciones

\echo === Q3. Distribucion de valoraciones ===

SELECT
    valor AS estrellas,
    COUNT(*) AS cantidad,
    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2
    ) AS porcentaje
FROM estrella.fact_valoracion
GROUP BY valor
ORDER BY valor;


-- CONSULTA 4
-- Ranking anual de obras mejor valoradas

\echo === Q4. Ranking anual de obras ===

WITH valoraciones_anuales AS (
    SELECT
        d.anio,
        o.obra_sk,
        o.titulo,
        COUNT(*) AS votos,
        AVG(f.valor) AS promedio
    FROM estrella.fact_valoracion f
    JOIN estrella.dim_obra o USING (obra_sk)
    JOIN estrella.dim_fecha d USING (fecha)
    GROUP BY d.anio, o.obra_sk, o.titulo
    HAVING COUNT(*) >= 30
),
ranking AS (
    SELECT *,
        DENSE_RANK() OVER (
            PARTITION BY anio
            ORDER BY promedio DESC
        ) AS posicion
    FROM valoraciones_anuales
)
SELECT
    anio,
    posicion,
    titulo,
    votos,
    ROUND(promedio, 2) AS promedio
FROM ranking
WHERE posicion <= 3
ORDER BY anio DESC, posicion, votos DESC;


-- CONSULTA 5
-- Obras con mayor porcentaje de votos positivos

\echo === Q5. Obras con mayor porcentaje de votos positivos ===

SELECT
    o.titulo,
    COUNT(*) AS votos,
    SUM(
        CASE WHEN f.valor >= 4
        THEN 1 ELSE 0 END
    ) AS votos_positivos,
    ROUND(
        SUM(
            CASE WHEN f.valor >= 4
            THEN 1 ELSE 0 END
        ) * 100.0 / COUNT(*), 2
    ) AS porcentaje_positivo
FROM estrella.fact_valoracion f
JOIN estrella.dim_obra o USING (obra_sk)
GROUP BY o.obra_sk, o.titulo
HAVING COUNT(*) >= 30
ORDER BY porcentaje_positivo DESC, votos DESC
LIMIT 10;

-- Proyecto final Big Data - Open Library
-- Caso B: Optimizacion de consultas

\timing on

-- Indice compuesto para Q4
CREATE INDEX IF NOT EXISTS idx_caso_b_fecha_obra
ON estrella.fact_valoracion (fecha, obra_sk)
INCLUDE (valor);

-- Indice compuesto para Q5
CREATE INDEX IF NOT EXISTS idx_caso_b_obra_valor
ON estrella.fact_valoracion (obra_sk, valor);

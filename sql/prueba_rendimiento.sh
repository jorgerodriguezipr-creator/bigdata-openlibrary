#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

for consulta in 4 5; do
    echo "===== CONSULTA Q$consulta ====="

    for intento in 1 2 3 4 5; do
        echo "Prueba $intento"

        {
            echo "EXPLAIN (ANALYZE, BUFFERS)"
            awk -v q="$consulta" '
                /^-- CONSULTA [0-9]+/ {
                    activo = ($3 == q)
                }
                activo && !/^--/ && !/^\\/ {
                    print
                }
            ' sql/consultas_caso_b.sql
        } | psql -X -v ON_ERROR_STOP=1 -P pager=off |
            grep -E "Planning Time|Execution Time"
    done

    echo ""
done

# Proyecto Final Big Data - Open Library

## Caso B: Análisis de valoraciones de libros

### 1. Descripción del proyecto

Este proyecto implementa una arquitectura Medallion para el
procesamiento y análisis de datos de Open Library mediante
Apache Spark, Hadoop HDFS y PostgreSQL.

El objetivo es analizar el comportamiento de las valoraciones
de los usuarios, identificar libros destacados y estudiar
la distribución y evolución de las calificaciones.

### 2. Tecnologías utilizadas

- Ubuntu 26.04
- Java 17
- Hadoop 3.5.0
- Python 3.14.4
- PySpark 4.3.0
- PostgreSQL 18
- Psycopg 3.3.8
- Git y GitHub

### 3. Arquitectura

Open Library CSV
    |
    v
Bronze: Datos originales
    |
    v
Silver: Limpieza y validación
    |
    v
Gold: Modelo estrella
    |
    +----> Hadoop HDFS
    |
    +----> PostgreSQL
               |
               v
          Análisis SQL

### 4. Configuración del entorno

Desde la raíz del repositorio:

```bash
source entorno.sh
ol_detectar_java
ol_detectar_hadoop
ol_detectar_venv "pyspark, psycopg"

export OL_FECHA=2026-11-30
export SPARK_LOCAL_IP=127.0.0.1
export SPARK_DRIVER_MEMORY=2g
export OL_PARTICIONES=8
```

Las rutas de Java, Hadoop y Python pueden variar
según la instalación de cada equipo.

### 5. Ejecución del pipeline Medallion

#### Bronze

```bash
python3 etl/01_bronze.py
```

Almacena los archivos CSV originales y genera un manifiesto
para verificar su integridad.

#### Silver

```bash
python3 etl/02_silver.py
```

Realiza la limpieza, transformación, validación y
separación de registros rechazados.

#### Gold

```bash
python3 etl/03_gold.py
```

Genera las dimensiones, tablas de hechos y resúmenes
utilizados para el análisis.

### 6. Validación personalizada

Se agregó una regla denominada fecha_posterior_snapshot
en la función limpiar_valoraciones.

Esta regla rechaza las valoraciones cuya fecha sea
posterior a la fecha del snapshot.

Para ejecutar la prueba:

```bash
python3 etl/prueba_validacion.py
```

Resultados de la prueba:

- Registros evaluados: 4
- Registros aceptados: 2
- Registros rechazados: 2

### 7. Publicación en Hadoop HDFS

Iniciar los servicios de Hadoop si no están activos:

```bash
start-dfs.sh
```

Verificar los servicios:

```bash
jps
hdfs dfs -ls /
```

Publicar los archivos Gold:

```bash
bash hdfs/cargar_gold.sh "$OL_FECHA"
```

Verificar los archivos y bloques:

```bash
hdfs dfs -ls /medallion/gold/fecha=$OL_FECHA/
hdfs fsck /medallion/gold/fecha=$OL_FECHA/ -files -blocks
```

Resultados:

- Archivos publicados: 5
- Bloques: 5
- Factor de replicación: 1
- Bloques corruptos: 0
- Estado: HEALTHY

### 8. Configuración de PostgreSQL

El proyecto utiliza PostgreSQL instalado directamente
en Ubuntu.

```bash
sudo systemctl start postgresql
pg_lsclusters

export PGHOST=localhost
export PGPORT=5432
export PGUSER=haddop
export PGDATABASE=openlibrary

read -s -p "Contraseña PostgreSQL: " PGPASSWORD
export PGPASSWORD
echo
```

La base de datos y el usuario deben existir previamente.
No se incluyen contraseñas en el repositorio.

### 9. Carga del modelo estrella

Advertencia: --reiniciar reconstruye las tablas del esquema.

```bash
python3 postgres/cargar_gold.py --reiniciar
```

Verificar la carga:

```bash
psql -v ON_ERROR_STOP=1 -f sql/verificar.sql
```

Registros cargados:

| Tabla | Registros |
|---|---:|
| dim_obra | 200 |
| dim_fecha | 3287 |
| fact_valoracion | 47443 |
| fact_lectura | 1160547 |
| resumen_valoraciones_anio | 9 |
| Total | 1211486 |

### 10. Consultas SQL del caso B

```bash
psql -v ON_ERROR_STOP=1 -f sql/consultas_caso_b.sql
```

Consultas desarrolladas:

1. Libros con valoración perfecta y menos de 30 votos.
2. Libros con mayor desviación estándar en valoraciones.
3. Distribución porcentual de las calificaciones.
4. Ranking anual de los tres mejores libros.
5. Libros con mayor porcentaje de valoraciones positivas.

### 11. Optimización SQL

Se evaluaron dos índices compuestos mediante
EXPLAIN ANALYZE BUFFERS.

```bash
psql -v ON_ERROR_STOP=1 -f sql/optimizacion_caso_b.sql
bash sql/prueba_rendimiento.sh
```

Resultados de cinco ejecuciones por escenario:

| Consulta | Sin índices nuevos | Con índices nuevos |
|---|---:|---:|
| Q4 - Mediana | 63.324 ms | 41.506 ms |
| Q5 - Mediana | 31.893 ms | 36.705 ms |

Los planes de ejecución analizados utilizaron Seq Scan.
Por lo tanto, las diferencias observadas no pueden
atribuirse directamente a los nuevos índices.

Se decidió conservar los índices originales.

Para eliminar los índices experimentales:

```bash
psql -v ON_ERROR_STOP=1 -c "
DROP INDEX IF EXISTS estrella.idx_caso_b_fecha_obra;
DROP INDEX IF EXISTS estrella.idx_caso_b_obra_valor;
"
```

Para repetir la medición sin los índices experimentales:

```bash
bash sql/prueba_rendimiento.sh
```

### 12. Limitaciones

- Procesamiento en una máquina virtual.
- HDFS configurado con un único DataNode.
- Factor de replicación igual a uno.
- Variaciones de rendimiento por memoria, caché y CPU.
- Conjunto de datos limitado al snapshot utilizado.

### 13. Seguridad

Las contraseñas se proporcionan mediante variables de
entorno y no se almacenan en el código fuente.

Los archivos generados dentro de data/ están excluidos
del control de versiones mediante .gitignore.

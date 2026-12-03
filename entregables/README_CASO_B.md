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

### 14. Prueba de reproducibilidad

Comando de ejecución completa:

```bash
bash ejecutar_todo_completo.sh
```

Resultados:

- Snapshot: 2026-11-30.
- Tiempo total: 4 minutos y 5.894 segundos.
- Código de salida: 0.
- Silver: 71 segundos.
- Gold: 46 segundos.
- Registros en PostgreSQL: 1211486.
- Inconsistencias referenciales: 0.
- Cinco consultas propias ejecutadas correctamente.

La prueba se realizó en Ubuntu con las dependencias
previamente instaladas.

### 15. Verificación final de HDFS

- Ruta: /medallion/gold/fecha=2026-11-30/
- Tamaño: 33068208 bytes.
- Archivos publicados: 5.
- SHA-256 correcto en los cinco archivos.
- Bloques validados: 5.
- Bloques corruptos: 0.
- Bloques perdidos: 0.
- Replicación: 1.
- Estado: HEALTHY.

### 16. Adaptaciones del entorno

- Corrección de la fecha del snapshot.
- Adaptación a PostgreSQL instalado en Ubuntu.
- Incorporación de las consultas propias.
- Corrección del retorno de ol_resumen_entorno.
- Solicitud interactiva de contraseña.

### 17. Instalación inicial de PostgreSQL

```bash
sudo apt update
sudo apt install postgresql postgresql-client
sudo systemctl enable --now postgresql
```

Crear el usuario y la base de datos únicamente
si todavía no existen:

```bash
sudo -u postgres createuser --pwprompt haddop
sudo -u postgres createdb -O haddop openlibrary
```

Las contraseñas no deben almacenarse en el repositorio.

### 18. Preparación inicial de las dependencias

Instalar las herramientas básicas de Ubuntu:

```bash
sudo apt update
sudo apt install git curl python3 python3-venv openssh-server
```

Desde la raíz del repositorio:

```bash
source entorno.sh
ol_detectar_java
ol_detectar_hadoop
ol_detectar_venv "pyspark, psycopg"
```

Estas funciones detectan las herramientas instaladas
e intentan instalar las dependencias faltantes.

Verificar la configuración de Hadoop:

- fs.defaultFS: hdfs://localhost:8020
- dfs.replication: 1
- NameNode: directorio hdfs/namenode del usuario.
- DataNode: directorio hdfs/datanode del usuario.

Consultar manual/manual.pdf para la configuración detallada.

Una vez preparado PostgreSQL según la sección 17,
ejecutar:

```bash
export OL_FECHA=2026-11-30
export PGHOST=localhost
export PGPORT=5432
export PGUSER=haddop
export PGDATABASE=openlibrary

bash ejecutar_todo_completo.sh
```

El script reconstruye las tablas del esquema estrella.
Debe ejecutarse sobre una base de datos dedicada al proyecto.

La reproducibilidad fue comprobada en la máquina virtual
configurada, no en una instalación nueva de Ubuntu.

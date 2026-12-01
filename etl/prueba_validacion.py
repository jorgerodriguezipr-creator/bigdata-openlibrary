
import importlib
from common import crear_sesion

silver = importlib.import_module("02_silver")

spark = crear_sesion("prueba-validacion-caso-B")

datos = [
    ("/works/OL1W", "/books/OL1M", "5", "2025-06-15"),
    ("/works/OL1W", "/books/OL1M", "4", "2026-11-30"),
    ("/works/OL1W", "/books/OL1M", "5", "2026-12-01"),
    ("/works/OL1W", "/books/OL1M", "3", "2030-01-01"),
]

columnas = [
    "obra_clave",
    "edicion_clave",
    "valoracion",
    "fecha"
]

df = spark.createDataFrame(datos, columnas)

# Utilizar datos de prueba en lugar de Bronze
silver.leer_csv = lambda *args: df

limpios, rechazados = silver.limpiar_valoraciones(spark)

print("=== VALORACIONES ACEPTADAS ===")
limpios.show(truncate=False)

print("=== VALORACIONES RECHAZADAS ===")
rechazados.show(truncate=False)

print("Total aceptadas:", limpios.count())
print("Total rechazadas:", rechazados.count())

assert limpios.count() == 2
assert rechazados.count() == 2

assert rechazados.filter(
    "motivo = 'fecha_posterior_snapshot'"
).count() == 2

print("PRUEBA SUPERADA CORRECTAMENTE")

spark.stop()

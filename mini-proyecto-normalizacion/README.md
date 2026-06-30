# Cómo probar el modelo normalizado (paso a paso)

## 1. Levantar PostgreSQL + pgAdmin con Docker

Pon `docker-compose.yml` en una carpeta vacía y desde ahí ejecuta:

```bash
docker compose up -d
```

Esto crea:
- PostgreSQL en `localhost:5432` (usuario `sena`, password `sena123`, base `ventas_normalizacion`)
- pgAdmin en `http://localhost:8080` (login `sena@sena.com` / `sena123`)

Verifica que ambos contenedores estén corriendo:
```bash
docker compose ps
```

## 2. Conectarte a la base

**Opción A — psql directo desde la terminal (más rápido):**
```bash
docker exec -it pg_normalizacion_ventas psql -U sena -d ventas_normalizacion
```

**Opción B — pgAdmin (interfaz gráfica):**
1. Abre `http://localhost:8080` y entra con `sena@sena.com` / `sena123`.
2. Click derecho en "Servers" → "Register" → "Server".
3. Pestaña *General* → Name: `normalizacion-ventas`.
4. Pestaña *Connection* → Host: `postgres` (nombre del servicio, no `localhost`) · Port: `5432` · Maintenance DB: `ventas_normalizacion` · Username: `sena` · Password: `sena123`.
5. Save. Ya puedes abrir el Query Tool sobre esa base.

## 3. Ejecutar los scripts en orden

Si usas psql, desde fuera del contenedor (en tu carpeta con los .sql):

```bash
docker exec -i pg_normalizacion_ventas psql -U sena -d ventas_normalizacion < 00_tabla_cruda.sql
docker exec -i pg_normalizacion_ventas psql -U sena -d ventas_normalizacion < 01_modelo.sql
docker exec -i pg_normalizacion_ventas psql -U sena -d ventas_normalizacion < 02_datos.sql
docker exec -i pg_normalizacion_ventas psql -U sena -d ventas_normalizacion < 03_consultas_validacion.sql
```

Si usas pgAdmin, abre cada archivo en el Query Tool (icono de carpeta) y ejecútalo con F5, en el mismo orden: `00 → 01 → 02 → 03`.

> El bloque G del script 03 (pruebas negativas) usa `BEGIN; ... ROLLBACK;`. Si lo corres completo de una vez en psql, cada bloque se revierte solo y no rompe nada. En pgAdmin, es mejor seleccionar y ejecutar cada prueba G1–G8 por separado para ver el mensaje de error individual antes del ROLLBACK.

## 4. Qué capturar como evidencia

Para cada bloque del script 03, toma captura de:
- **Bloques A, B, C, D, E, F**: el resultado de la consulta (la tabla de salida).
- **Bloque G (G1–G8)**: el mensaje de `ERROR:` que devuelve PostgreSQL al intentar el INSERT inválido.

Compara contra `evidencias_checklist_normalizacion.pdf`, que te dice qué resultado se espera en cada caso (normalmente "0 filas" para las auditorías, y un mensaje `ERROR` específico para cada prueba G).

## 5. Apagar el entorno cuando termines

```bash
docker compose down
```

Si quieres borrar también los datos guardados (volumen):
```bash
docker compose down -v
```

## Orden final de archivos de este entregable

```
docker-compose.yml
00_tabla_cruda.sql
01_modelo.sql
02_datos.sql
03_consultas_validacion.sql
evidencias_checklist_normalizacion.pdf
informe_normalizacion.pdf   (el que ya tenías)
```

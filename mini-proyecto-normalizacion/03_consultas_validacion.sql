-- =====================================================================
-- Script 03 - Consultas de validacion (version ampliada)
-- Mini proyecto Modulo 2: Normalizacion - Sistema de ventas
-- Incluye las consultas minimas de la guia (seccion 9) MAS las consultas
-- de auditoria requeridas por la lista de chequeo final del aprendiz.
-- =====================================================================

SET search_path TO normalizacion_ventas;

-- ============================================================
-- BLOQUE A. Consultas minimas de la guia (seccion 9)
-- ============================================================

-- A1. Total calculado por cada venta desde el detalle
SELECT venta_id,
       SUM(cantidad * precio_unitario - descuento) AS total_calculado
FROM detalle_venta
GROUP BY venta_id
ORDER BY venta_id;

-- A2. Productos mas vendidos por cantidad total
SELECT d.producto_codigo, p.nombre,
       SUM(d.cantidad) AS unidades_vendidas
FROM detalle_venta d
JOIN productos p ON p.producto_codigo = d.producto_codigo
GROUP BY d.producto_codigo, p.nombre
ORDER BY unidades_vendidas DESC;

-- A3. Ventas por vendedor
SELECT v.vendedor_id, vd.nombre,
       COUNT(DISTINCT v.venta_id) AS cantidad_ventas,
       SUM(d.cantidad * d.precio_unitario - d.descuento) AS valor_total
FROM ventas v
JOIN vendedores vd ON vd.vendedor_id = v.vendedor_id
JOIN detalle_venta d ON d.venta_id = v.venta_id
GROUP BY v.vendedor_id, vd.nombre;

-- A4. Historial de compras de un cliente especifico
SELECT c.cliente_doc, c.nombre, v.venta_id, v.fecha_venta,
       p.nombre AS producto, d.cantidad
FROM clientes c
JOIN ventas v ON v.cliente_doc = c.cliente_doc
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN productos p ON p.producto_codigo = d.producto_codigo
WHERE c.cliente_doc = 'CC101'
ORDER BY v.fecha_venta;

-- A5. Control de integridad: detalles sin venta o sin producto valido
-- Resultado esperado: 0 filas
SELECT *
FROM detalle_venta d
WHERE NOT EXISTS (SELECT 1 FROM ventas v WHERE v.venta_id = d.venta_id)
   OR NOT EXISTS (SELECT 1 FROM productos p WHERE p.producto_codigo = d.producto_codigo);


-- ============================================================
-- BLOQUE B. Auditoria de estructura (tablas y claves primarias)
-- ============================================================

-- B1. Se crearon todas las tablas del esquema
-- Resultado esperado: 6 filas (categorias, productos, clientes,
-- vendedores, ventas, detalle_venta)
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'normalizacion_ventas'
ORDER BY table_name;

-- B2. Todas las tablas tienen clave primaria
-- Resultado esperado: una fila por cada una de las 6 tablas, sin tablas
-- faltantes en el listado
SELECT tc.table_name, tc.constraint_name, kcu.column_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
WHERE tc.constraint_type = 'PRIMARY KEY'
  AND tc.table_schema = 'normalizacion_ventas'
ORDER BY tc.table_name;

-- B3. Listado de claves foraneas activas (para evidenciar que existen)
SELECT tc.table_name AS tabla_origen,
       kcu.column_name AS columna_fk,
       ccu.table_name AS tabla_referenciada,
       ccu.column_name AS columna_referenciada
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
JOIN information_schema.constraint_column_usage ccu
  ON tc.constraint_name = ccu.constraint_name
 AND tc.table_schema = ccu.table_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'normalizacion_ventas'
ORDER BY tc.table_name;


-- ============================================================
-- BLOQUE C. Duplicados (no debe haber)
-- ============================================================

-- C1. Clientes duplicados por documento
-- Resultado esperado: 0 filas
SELECT cliente_doc, COUNT(*) AS repeticiones
FROM clientes
GROUP BY cliente_doc
HAVING COUNT(*) > 1;

-- C2. Productos duplicados por codigo
-- Resultado esperado: 0 filas
SELECT producto_codigo, COUNT(*) AS repeticiones
FROM productos
GROUP BY producto_codigo
HAVING COUNT(*) > 1;

-- C2b. Verificacion adicional: clientes "duplicados" por datos
-- (mismo nombre+email pero distinto doc, para detectar inconsistencias
-- de captura, no solo PK repetida)
-- Resultado esperado: 0 filas
SELECT nombre, email, COUNT(*) AS repeticiones
FROM clientes
GROUP BY nombre, email
HAVING COUNT(*) > 1;


-- ============================================================
-- BLOQUE D. Integridad referencial con LEFT JOIN
-- ============================================================

-- D1. Ventas sin cliente valido
-- Resultado esperado: 0 filas
SELECT v.venta_id, v.cliente_doc
FROM ventas v
LEFT JOIN clientes c ON c.cliente_doc = v.cliente_doc
WHERE c.cliente_doc IS NULL;

-- D2. Ventas sin vendedor valido
-- Resultado esperado: 0 filas
SELECT v.venta_id, v.vendedor_id
FROM ventas v
LEFT JOIN vendedores vd ON vd.vendedor_id = v.vendedor_id
WHERE vd.vendedor_id IS NULL;

-- D3. Detalles de venta sin producto valido
-- Resultado esperado: 0 filas
SELECT d.venta_id, d.producto_codigo
FROM detalle_venta d
LEFT JOIN productos p ON p.producto_codigo = d.producto_codigo
WHERE p.producto_codigo IS NULL;

-- D4. Ventas que no tienen ningun producto en el detalle
-- Resultado esperado: 0 filas
SELECT v.venta_id
FROM ventas v
LEFT JOIN detalle_venta d ON d.venta_id = v.venta_id
WHERE d.venta_id IS NULL;

-- D5. Productos sin categoria valida (verificacion 3FN)
-- Resultado esperado: 0 filas
SELECT p.producto_codigo, p.categoria_id
FROM productos p
LEFT JOIN categorias c ON c.categoria_id = p.categoria_id
WHERE c.categoria_id IS NULL;


-- ============================================================
-- BLOQUE E. Valores fuera de rango (deben bloquearse por CHECK,
-- estas consultas son para verificar que ya no existan en los datos)
-- ============================================================

-- E1. Cantidades en cero o negativas
-- Resultado esperado: 0 filas
SELECT * FROM detalle_venta WHERE cantidad <= 0;

-- E2. Precios unitarios negativos
-- Resultado esperado: 0 filas
SELECT * FROM detalle_venta WHERE precio_unitario < 0;

-- E3. Descuentos negativos
-- Resultado esperado: 0 filas
SELECT * FROM detalle_venta WHERE descuento < 0;


-- ============================================================
-- BLOQUE F. Consulta de "venta completa" (varios JOIN)
-- ============================================================

-- F1. Detalle completo de cada venta: cliente, vendedor, productos,
-- cantidades y total por linea
SELECT v.venta_id,
       v.fecha_venta,
       c.nombre   AS cliente,
       vd.nombre  AS vendedor,
       p.nombre   AS producto,
       d.cantidad,
       d.precio_unitario,
       d.descuento,
       (d.cantidad * d.precio_unitario - d.descuento) AS subtotal_linea,
       v.metodo_pago,
       v.entidad_pago
FROM ventas v
JOIN clientes c    ON c.cliente_doc = v.cliente_doc
JOIN vendedores vd ON vd.vendedor_id = v.vendedor_id
JOIN detalle_venta d ON d.venta_id = v.venta_id
JOIN productos p    ON p.producto_codigo = d.producto_codigo
ORDER BY v.venta_id;


-- ============================================================
-- BLOQUE G. Pruebas negativas (deben fallar / ser bloqueadas)
-- Ejecutar cada INSERT por separado dentro de una transaccion que
-- luego se revierte (ROLLBACK), para no dejar la base en mal estado.
-- ============================================================

-- G1. Intentar insertar un detalle de venta con producto inexistente
-- Resultado esperado: ERROR por violacion de FOREIGN KEY
BEGIN;
INSERT INTO detalle_venta (venta_id, producto_codigo, cantidad, precio_unitario, descuento)
VALUES ('V1001', 'P999', 1, 10000, 0);
ROLLBACK;

-- G2. Intentar insertar un detalle de venta con venta inexistente
-- Resultado esperado: ERROR por violacion de FOREIGN KEY
BEGIN;
INSERT INTO detalle_venta (venta_id, producto_codigo, cantidad, precio_unitario, descuento)
VALUES ('V9999', 'P001', 1, 10000, 0);
ROLLBACK;

-- G3. Intentar insertar una cantidad menor o igual a cero
-- Resultado esperado: ERROR por violacion de CHECK (cantidad > 0)
BEGIN;
INSERT INTO detalle_venta (venta_id, producto_codigo, cantidad, precio_unitario, descuento)
VALUES ('V1001', 'P001', 0, 10000, 0);
ROLLBACK;

-- G4. Intentar insertar un precio unitario negativo
-- Resultado esperado: ERROR por violacion de CHECK (precio_unitario >= 0)
BEGIN;
INSERT INTO detalle_venta (venta_id, producto_codigo, cantidad, precio_unitario, descuento)
VALUES ('V1001', 'P001', 1, -5000, 0);
ROLLBACK;

-- G5. Intentar insertar un descuento negativo
-- Resultado esperado: ERROR por violacion de CHECK (descuento >= 0)
BEGIN;
INSERT INTO detalle_venta (venta_id, producto_codigo, cantidad, precio_unitario, descuento)
VALUES ('V1001', 'P001', 1, 10000, -1000);
ROLLBACK;

-- G6. Intentar insertar un cliente con documento duplicado (PK)
-- Resultado esperado: ERROR por violacion de PRIMARY KEY
BEGIN;
INSERT INTO clientes (cliente_doc, nombre, email, telefono, direccion, ciudad)
VALUES ('CC101', 'Cliente Falso', 'falso@mail.com', '3000000000', 'Calle Falsa 123', 'Bogota');
ROLLBACK;

-- G7. Intentar insertar un email de cliente duplicado (UNIQUE)
-- Resultado esperado: ERROR por violacion de UNIQUE
BEGIN;
INSERT INTO clientes (cliente_doc, nombre, email, telefono, direccion, ciudad)
VALUES ('CC104', 'Otro Cliente', 'maria.gomez@mail.com', '3000000001', 'Otra direccion', 'Cali');
ROLLBACK;

-- G8. Intentar insertar una venta con vendedor inexistente
-- Resultado esperado: ERROR por violacion de FOREIGN KEY
BEGIN;
INSERT INTO ventas (venta_id, fecha_venta, cliente_doc, vendedor_id, metodo_pago, entidad_pago)
VALUES ('V1005', '2026-04-05', 'CC101', 'VEN99', 'Efectivo', 'Caja principal');
ROLLBACK;

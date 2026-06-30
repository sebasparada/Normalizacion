DROP SCHEMA IF EXISTS normalizacion_ventas CASCADE;

CREATE SCHEMA normalizacion_ventas;

SET search_path TO normalizacion_ventas;

-- Schema
CREATE SCHEMA IF NOT EXISTS normalizacion_ventas;
SET search_path TO normalizacion_ventas;

CREATE TABLE categorias (
    categoria_id SERIAL PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE productos (
    producto_codigo VARCHAR(10) PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    categoria_id INT NOT NULL REFERENCES categorias(categoria_id)
);

CREATE TABLE clientes (
    cliente_doc VARCHAR(20) PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(120) UNIQUE,
    telefono VARCHAR(30),
    direccion VARCHAR(150),
    ciudad VARCHAR(80)
);

CREATE TABLE vendedores (
    vendedor_id VARCHAR(10) PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    zona VARCHAR(80)
);

CREATE TABLE ventas (
    venta_id VARCHAR(10) PRIMARY KEY,
    fecha_venta DATE NOT NULL,
    cliente_doc VARCHAR(20) NOT NULL REFERENCES clientes(cliente_doc),
    vendedor_id VARCHAR(10) NOT NULL REFERENCES vendedores(vendedor_id),
    metodo_pago VARCHAR(80),
    entidad_pago VARCHAR(80)
);

CREATE TABLE detalle_venta (
    venta_id VARCHAR(10) NOT NULL REFERENCES ventas(venta_id),
    producto_codigo VARCHAR(10) NOT NULL REFERENCES productos(producto_codigo),
    cantidad INT NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(12,2) NOT NULL CHECK (precio_unitario >= 0),
    descuento NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (descuento >= 0),
    PRIMARY KEY (venta_id, producto_codigo)
);

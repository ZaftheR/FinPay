-- ============================================================
-- FINPAY - PROYECTO FINAL DE BASES DE DATOS SQL (CODERHOUSE)
-- Archivo: estructura.sql
-- Base de datos: capstone_project | Esquema: public
-- ============================================================
-- Objetivo: crear el modelo relacional de una plataforma
-- ficticia de pagos digitales para su analisis de negocio.
--
-- ANTES DE EJECUTAR:
-- 1. Crear una base de datos vacia llamada capstone_project.
-- 2. Conectar el editor SQL a ESA base de datos.
-- 3. Ejecutar este script una unica vez en la base vacia.
-- 4. Importar los CSV de datos/ con el asistente de DBeaver,
--    en este orden: categorias, clientes, cuentas,
--    productos_financieros, operaciones.
--    Configuracion: UTF-8, separador coma, primera fila
--    encabezado, vacios como NULL e IDs incluidos.
-- 5. Ejecutar el ajuste de secuencias de post_carga.sql.
--
-- Este script NO elimina tablas ni sobrescribe datos.
-- ============================================================

-- 1. CLIENTES
-- Guarda la identidad comercial de cada usuario.
-- El telefono es opcional y puede ser NULL.
CREATE TABLE public.clientes (
    id_cliente SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    fecha_registro DATE NOT NULL,
    telefono VARCHAR(30)
);

-- 2. CUENTAS
-- Cada cuenta pertenece a un cliente; un cliente puede
-- disponer de varias cuentas digitales.
-- Se usa ARS como unica moneda del dataset para evitar
-- agregar importes de monedas distintas.
CREATE TABLE public.cuentas (
    id_cuenta SERIAL PRIMARY KEY,
    id_cliente INTEGER NOT NULL,
    tipo_cuenta VARCHAR(30) NOT NULL,
    fecha_apertura DATE NOT NULL,
    estado VARCHAR(20) NOT NULL,
    moneda VARCHAR(3) NOT NULL DEFAULT 'ARS',
    CONSTRAINT fk_cuentas_clientes
        FOREIGN KEY (id_cliente)
        REFERENCES public.clientes(id_cliente),
    CONSTRAINT chk_estado_cuenta
        CHECK (estado IN ('Activa', 'Suspendida', 'Cerrada')),
    CONSTRAINT chk_moneda
        CHECK (moneda = 'ARS')
);

-- 3. CATEGORIAS
-- Clasifica los productos y servicios financieros.
CREATE TABLE public.categorias (
    id_categoria SERIAL PRIMARY KEY,
    nombre_categoria VARCHAR(80) NOT NULL UNIQUE,
    descripcion VARCHAR(200)
);

-- 4. PRODUCTOS FINANCIEROS
-- Cada servicio pertenece a una categoria.
-- comision_porcentaje es una tarifa del dataset; la comision
-- registrada en la operacion se conserva por separado.
CREATE TABLE public.productos_financieros (
    id_producto SERIAL PRIMARY KEY,
    id_categoria INTEGER NOT NULL,
    nombre_producto VARCHAR(100) NOT NULL,
    comision_porcentaje NUMERIC(5,2) NOT NULL DEFAULT 0,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_productos_categorias
        FOREIGN KEY (id_categoria)
        REFERENCES public.categorias(id_categoria),
    CONSTRAINT chk_comision_porcentaje
        CHECK (comision_porcentaje >= 0 AND comision_porcentaje <= 100)
);

-- 5. OPERACIONES
-- Registra movimientos de las cuentas y el servicio utilizado.
-- monto es volumen operado, no ingreso de FinPay.
-- comision permite NULL para analizar faltantes de informacion.
CREATE TABLE public.operaciones (
    id_operacion SERIAL PRIMARY KEY,
    id_cuenta INTEGER NOT NULL,
    id_producto INTEGER NOT NULL,
    fecha_operacion TIMESTAMP NOT NULL,
    monto NUMERIC(12,2) NOT NULL,
    comision NUMERIC(12,2),
    estado VARCHAR(20) NOT NULL,
    referencia VARCHAR(50) UNIQUE,
    CONSTRAINT fk_operaciones_cuentas
        FOREIGN KEY (id_cuenta)
        REFERENCES public.cuentas(id_cuenta),
    CONSTRAINT fk_operaciones_productos
        FOREIGN KEY (id_producto)
        REFERENCES public.productos_financieros(id_producto),
    CONSTRAINT chk_monto
        CHECK (monto > 0),
    CONSTRAINT chk_comision
        CHECK (comision >= 0),
    CONSTRAINT chk_estado_operacion
        CHECK (estado IN ('Completada', 'Pendiente', 'Rechazada'))
);

-- Comprobacion de estructura (no requiere datos cargados).
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
  AND table_name IN (
      'clientes', 'cuentas', 'categorias',
      'productos_financieros', 'operaciones'
  )
ORDER BY table_name;

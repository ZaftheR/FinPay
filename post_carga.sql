-- FINPAY - Ajustes posteriores a la importacion de CSV
-- Ejecutar SOLO despues de importar los cinco archivos CSV
-- y comprobar que los IDs explicitos fueron cargados.
-- Los SERIAL no se actualizan automaticamente al importar IDs.

SELECT setval(pg_get_serial_sequence('public.clientes','id_cliente'),
              COALESCE((SELECT MAX(id_cliente) FROM public.clientes), 1),
              EXISTS (SELECT 1 FROM public.clientes));
SELECT setval(pg_get_serial_sequence('public.cuentas','id_cuenta'),
              COALESCE((SELECT MAX(id_cuenta) FROM public.cuentas), 1),
              EXISTS (SELECT 1 FROM public.cuentas));
SELECT setval(pg_get_serial_sequence('public.categorias','id_categoria'),
              COALESCE((SELECT MAX(id_categoria) FROM public.categorias), 1),
              EXISTS (SELECT 1 FROM public.categorias));
SELECT setval(pg_get_serial_sequence('public.productos_financieros','id_producto'),
              COALESCE((SELECT MAX(id_producto) FROM public.productos_financieros), 1),
              EXISTS (SELECT 1 FROM public.productos_financieros));
SELECT setval(pg_get_serial_sequence('public.operaciones','id_operacion'),
              COALESCE((SELECT MAX(id_operacion) FROM public.operaciones), 1),
              EXISTS (SELECT 1 FROM public.operaciones));

-- Verificacion de cantidad de registros del dataset entregado.
SELECT 'categorias' AS tabla, COUNT(*) AS registros FROM public.categorias
UNION ALL SELECT 'clientes', COUNT(*) FROM public.clientes
UNION ALL SELECT 'cuentas', COUNT(*) FROM public.cuentas
UNION ALL SELECT 'productos_financieros', COUNT(*) FROM public.productos_financieros
UNION ALL SELECT 'operaciones', COUNT(*) FROM public.operaciones;

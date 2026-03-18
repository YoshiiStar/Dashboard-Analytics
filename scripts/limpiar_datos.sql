/* =====================================================================
   LIMPIAR_DATOS.SQL
   Script de limpieza para la base de datos PetroperuBI
   Motor: SQL Server (T-SQL)

   Ejecutar DESPUES de cargar data/petroperu_datos.sql
   Uso:
       sqlcmd -S <servidor> -d PetroperuBI -i scripts/limpiar_datos.sql
   ===================================================================== */

USE PetroperuBI;
GO

/* ---------------------------------------------------------------------
   1. ELIMINAR DUPLICADOS EXACTOS
   --------------------------------------------------------------------- */
WITH cte_dup_ventas AS (
    SELECT id_venta,
           ROW_NUMBER() OVER (
               PARTITION BY fecha_venta, id_planta, id_producto, id_cliente,
                            id_vendedor, canal_venta, cantidad, precio_unitario_pen
               ORDER BY id_venta
           ) AS rn
    FROM fact_ventas
)
DELETE FROM fact_ventas
WHERE id_venta IN (SELECT id_venta FROM cte_dup_ventas WHERE rn > 1);
GO

WITH cte_dup_prod AS (
    SELECT id_produccion,
           ROW_NUMBER() OVER (
               PARTITION BY fecha, id_planta, id_producto, barriles_producidos
               ORDER BY id_produccion
           ) AS rn
    FROM fact_produccion
)
DELETE FROM fact_produccion
WHERE id_produccion IN (SELECT id_produccion FROM cte_dup_prod WHERE rn > 1);
GO

/* ---------------------------------------------------------------------
   2. NORMALIZAR TEXTO (trim + capitalizacion consistente)
   --------------------------------------------------------------------- */
UPDATE dim_clientes
SET nombre_cliente = LTRIM(RTRIM(nombre_cliente)),
    tipo_cliente    = LTRIM(RTRIM(tipo_cliente)),
    region          = LTRIM(RTRIM(region));
GO

UPDATE dim_vendedores
SET nombre_vendedor = LTRIM(RTRIM(nombre_vendedor)),
    zona_venta       = LTRIM(RTRIM(zona_venta)),
    region_base      = LTRIM(RTRIM(region_base));
GO

UPDATE dim_plantas
SET nombre_planta    = LTRIM(RTRIM(nombre_planta)),
    ciudad           = LTRIM(RTRIM(ciudad)),
    region           = LTRIM(RTRIM(region)),
    tipo_instalacion = LTRIM(RTRIM(tipo_instalacion));
GO

UPDATE dim_productos
SET nombre_producto = LTRIM(RTRIM(nombre_producto)),
    categoria        = LTRIM(RTRIM(categoria)),
    unidad_medida    = LTRIM(RTRIM(unidad_medida));
GO

/* ---------------------------------------------------------------------
   3. ELIMINAR FILAS HUERFANAS (llaves foraneas sin match en la dimension)
   --------------------------------------------------------------------- */
DELETE fv
FROM fact_ventas fv
WHERE NOT EXISTS (SELECT 1 FROM dim_plantas    dp WHERE dp.id_planta   = fv.id_planta)
   OR NOT EXISTS (SELECT 1 FROM dim_productos  dpr WHERE dpr.id_producto = fv.id_producto)
   OR NOT EXISTS (SELECT 1 FROM dim_clientes   dc WHERE dc.id_cliente  = fv.id_cliente)
   OR NOT EXISTS (SELECT 1 FROM dim_vendedores dv WHERE dv.id_vendedor = fv.id_vendedor)
   OR NOT EXISTS (SELECT 1 FROM dim_tiempo     dt WHERE dt.fecha      = fv.fecha_venta);
GO

DELETE fp
FROM fact_produccion fp
WHERE NOT EXISTS (SELECT 1 FROM dim_plantas   dp  WHERE dp.id_planta   = fp.id_planta)
   OR NOT EXISTS (SELECT 1 FROM dim_productos dpr WHERE dpr.id_producto = fp.id_producto)
   OR NOT EXISTS (SELECT 1 FROM dim_tiempo    dt  WHERE dt.fecha       = fp.fecha);
GO

/* ---------------------------------------------------------------------
   4. DESCARTAR REGISTROS IMPOSIBLES (cantidades/porcentajes fuera de rango)
   --------------------------------------------------------------------- */
DELETE FROM fact_ventas
WHERE cantidad <= 0
   OR precio_unitario_pen <= 0
   OR descuento_pct < 0 OR descuento_pct > 100;
GO

DELETE FROM fact_produccion
WHERE barriles_producidos < 0
   OR eficiencia_pct < 0 OR eficiencia_pct > 100
   OR paradas_mantenimiento_horas < 0;
GO

/* ---------------------------------------------------------------------
   5. RECALCULAR CAMPOS DERIVADOS PARA GARANTIZAR CONSISTENCIA
   --------------------------------------------------------------------- */
UPDATE fact_ventas
SET monto_total_pen = ROUND(cantidad * precio_unitario_pen, 2);
GO

UPDATE fact_ventas
SET monto_neto_pen = ROUND(monto_total_pen * (1 - descuento_pct / 100.0), 2);
GO

/* ---------------------------------------------------------------------
   6. VERIFICACION FINAL (conteo de filas por tabla)
   --------------------------------------------------------------------- */
SELECT 'dim_plantas'      AS tabla, COUNT(*) AS filas FROM dim_plantas
UNION ALL SELECT 'dim_productos',   COUNT(*) FROM dim_productos
UNION ALL SELECT 'dim_clientes',    COUNT(*) FROM dim_clientes
UNION ALL SELECT 'dim_vendedores',  COUNT(*) FROM dim_vendedores
UNION ALL SELECT 'dim_tiempo',      COUNT(*) FROM dim_tiempo
UNION ALL SELECT 'fact_ventas',     COUNT(*) FROM fact_ventas
UNION ALL SELECT 'fact_produccion', COUNT(*) FROM fact_produccion;
GO

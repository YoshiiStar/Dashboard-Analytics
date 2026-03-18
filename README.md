# Dashboard-Analytics — PetroPerú BI

Proyecto de Business Intelligence sobre operaciones de PetroPerú (producción, ventas, abastecimiento) construido en Power BI, con una base de datos relacional en modelo estrella (SQL Server) y un tablero de control balanceado (Balanced Scorecard) por perspectiva.

## Contenido del repositorio

```
Dashboard-Analytics/
├── PetroPeruF.pbix          Proyecto de Power BI (modelo + reportes)
├── data/
│   └── petroperu_datos.sql  Script de creación de la base de datos y carga de datos (SQL Server)
├── scripts/
│   └── limpiar_datos.sql    Script de limpieza de datos (T-SQL), a ejecutar después de cargar la BD
└── imgs/
    ├── procesoVentas1.png          Balanced Scorecard — proceso de Ventas
    ├── procesoProduccion.png       Balanced Scorecard — proceso de Producción
    ├── ProcesoAbastecimiento.png   Balanced Scorecard — proceso de Abastecimiento
    └── RegrecionLineal.png         Regresión lineal — predicción de ventas futuras
```

## Modelo de datos

Base de datos `PetroperuBI`, modelo estrella:

- **Dimensiones**: `dim_plantas`, `dim_productos`, `dim_clientes`, `dim_vendedores`, `dim_tiempo`
- **Hechos**: `fact_ventas`, `fact_produccion`

## Procedimiento (de la BD a los dashboards)

1. **Crear y cargar la base de datos**
   Ejecutar `data/petroperu_datos.sql` en SQL Server. Esto crea la base `PetroperuBI`, las tablas dimensionales y de hechos, y las carga con los datos históricos (2024 – abril 2026).

2. **Limpiar los datos**
   Ejecutar `scripts/limpiar_datos.sql` sobre la misma base. El script:
   - Elimina duplicados exactos en `fact_ventas` y `fact_produccion`.
   - Normaliza texto (quita espacios sobrantes en nombres, ciudades, regiones, etc.).
   - Elimina filas huérfanas (llaves foráneas sin correspondencia en las dimensiones).
   - Descarta registros con valores imposibles (cantidades o porcentajes fuera de rango).
   - Recalcula `monto_total_pen` y `monto_neto_pen` a partir de cantidad, precio y descuento, para garantizar consistencia.
   - Termina con un conteo de filas por tabla a modo de verificación.

3. **Conectar Power BI a la base de datos**
   Abrir `PetroPeruF.pbix`, actualizar el origen de datos (Power Query) para apuntar a la instancia local de `PetroperuBI` ya limpia, y refrescar el modelo.

4. **Analizar los reportes**
   El archivo `.pbix` contiene un tablero balanceado (Balanced Scorecard) con 4 perspectivas — Financiera, Cliente, Procesos Internos y Aprendizaje/Crecimiento — replicado para cada proceso clave (Ventas, Producción, Abastecimiento), más una página de **Regresión Lineal** que proyecta ventas futuras a partir de la tendencia histórica. Las imágenes en `imgs/` son capturas de referencia de cada uno de estos procesos.

## Hallazgos principales (resumen)

- Fuerte correlación negativa (-0.99) entre el ratio de precio referencial y la eficiencia de refinación durante el shock de precios de 2026.
- Lima y La Libertad concentran ~38% de las ventas netas totales.
- La regresión lineal sobre ventas mensuales proyecta una tendencia creciente, con una predicción dinámica configurable (parámetro "Meses a Futuro").

## Requisitos

- Power BI Desktop
- SQL Server (o SQL Server Express / LocalDB) para alojar `PetroperuBI`

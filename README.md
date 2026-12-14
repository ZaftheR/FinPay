# FinPay — Análisis de operaciones y servicios financieros

**Proyecto final de Bases de Datos SQL · Coderhouse**  
**Tecnologías:** PostgreSQL, SQL, DBeaver, Git y GitHub  
**Base de datos:** `capstone_project` · **Esquema:** `public`

> **Aviso:** FinPay es una plataforma ficticia. Todos los clientes, cuentas, servicios, operaciones y resultados son simulados con fines educativos. Los valores monetarios se expresan en pesos argentinos (ARS).

## 1. Contexto y problema de negocio

FinPay es una plataforma ficticia de pagos digitales que ofrece transferencias, pagos, recargas y otros servicios financieros. Su equipo de análisis necesita entender cómo se utilizan esos servicios y qué operaciones contribuyen a los ingresos por comisiones.

**Problema de negocio:** ¿Cómo puede FinPay identificar sus servicios con mayor y menor utilización, conocer a los clientes que más ingresos generan y evaluar la evolución mensual de su actividad para orientar decisiones comerciales?

El proyecto transforma ese problema en cuatro preguntas analíticas:

1. ¿Cuáles son los cinco clientes que más ingresos por comisiones generan?
2. ¿Cómo evolucionan las operaciones completadas, el volumen procesado y las comisiones mes a mes?
3. ¿Cuáles son los tres servicios financieros menos utilizados?
4. ¿Qué servicios lideran por cantidad de operaciones completadas dentro de cada categoría?

**Distinción clave:** el *volumen operado* es el dinero procesado a través de la plataforma; **no equivale** a los ingresos de FinPay. Los ingresos analizados corresponden a comisiones registradas o, cuando faltan datos, estimadas.

## 2. Modelo de datos

El modelo relacional utiliza cinco tablas:

| Tabla | Propósito | Relaciones |
| --- | --- | --- |
| `clientes` | Identidad y registro de los usuarios | Un cliente tiene muchas cuentas |
| `cuentas` | Cuentas digitales asociadas a clientes | `id_cliente` → `clientes` |
| `categorias` | Clasificación de los servicios | Una categoría tiene muchos productos |
| `productos_financieros` | Servicios y porcentaje de comisión | `id_categoria` → `categorias` |
| `operaciones` | Movimientos, importes, fechas, estados y comisiones | `id_cuenta` → `cuentas`; `id_producto` → `productos_financieros` |

Todas las relaciones señaladas son **1:N**. Las cinco tablas tienen clave primaria y las dependencias se implementan con claves foráneas. También se utilizan restricciones como `NOT NULL`, `UNIQUE` y `CHECK`, y tipos `DATE`, `TIMESTAMP` y `NUMERIC` para fechas e importes.

El modelo entidad-relación se encuentra disponible en el archivo [`diagrama_er.png`](diagrama_er.png), donde se visualizan las cinco tablas, sus atributos, claves primarias, claves foráneas y relaciones con cardinalidad 1:N.

## 3. Dataset

El conjunto de datos fue generado específicamente para esta práctica. Es ficticio, no procede de información bancaria real.

| Tabla | Registros |
| --- | ---: |
| `categorias` | 4 |
| `productos_financieros` | 10 |
| `clientes` | 30 |
| `cuentas` | 40 |
| `operaciones` | 300 |
| **Total** | **384** |

Las operaciones abarcan **12 meses de actividad**, desde diciembre de 2025 hasta noviembre de 2026. Se distribuyen así:

- **258** completadas;
- **22** pendientes;
- **20** rechazadas.

Los archivos originales se conservan en `datos/` para que otra persona pueda repetir la carga y obtener los mismos resultados.

## 4. Preparación, validación y limpieza

Antes de los análisis se revisaron valores ausentes, importes inválidos, fechas, referencias duplicadas y estados de operación.

**Hallazgos de calidad:**

- De las 300 operaciones, **48** tienen `comision` en `NULL`: 22 pendientes, 20 rechazadas y 6 completadas.
- Los seis casos completados sin comisión registrada corresponden a productos cuya tarifa es positiva.
- Los campos de fecha y monto de las operaciones no presentan valores `NULL`.
- No se detectaron referencias de operación repetidas.
- En `clientes`, el teléfono no presenta valores `NULL` literales, pero **cinco teléfonos están en blanco**; por eso se comprueban también con `NULLIF(BTRIM(telefono), '')`.

**Regla de transformación (sin alterar la tabla original):**

- Para una operación **completada**, se usa su comisión registrada.
- Si una operación completada no tiene comisión, se **estima** mediante `ROUND(monto * comision_porcentaje / 100, 2)`.
- Para operaciones **pendientes o rechazadas**, se utiliza **0 como ingreso reconocido en el reporte**, sin afirmar que el dato original de comisión sea cero.

Esta lógica se aplica con `CASE WHEN` y `COALESCE` en `analisis.sql`. Las seis comisiones recuperadas suman **ARS 2.198,40 estimados**. Estas estimaciones suponen que la tarifa guardada para cada producto corresponde a la operación; no son cobros históricos verificados.

## 5. Análisis y principales hallazgos

Los resultados siguientes se calcularon con el dataset ficticio incluido y considerando solamente **operaciones completadas** en las métricas de actividad e ingresos.

### 5.1 Top 5 de clientes por comisiones

| Cliente | Operaciones completadas | Volumen operado (ARS) | Comisiones (ARS) |
| --- | ---: | ---: | ---: |
| Nicolás Sánchez | 22 | 1.375.000,00 | 10.257,70 |
| Milagros Rojas | 7 | 675.800,00 | 5.642,60 |
| Mateo Rodríguez | 20 | 1.345.200,00 | 4.686,80 |
| Florencia Vega | 8 | 609.100,00 | 4.544,40 |
| Lucas Arias | 8 | 913.600,00 | 4.326,30 |

**Interpretación:** Nicolás Sánchez lidera los ingresos por comisiones. Milagros Rojas ocupa el segundo puesto con solo siete operaciones, frente a veinte de Mateo Rodríguez. La cantidad de operaciones, por sí sola, no explica la contribución económica: también intervienen los montos y el tipo de servicio utilizado.

### 5.2 Evolución mensual

- **Mayor cantidad de operaciones completadas:** noviembre de 2026, con **32**.
- **Mayor volumen operado:** septiembre de 2026, con **ARS 1.841.600,00**.
- **Mayor ingreso por comisiones:** agosto de 2026, con **ARS 11.484,30**.
- La cantidad mensual de operaciones completadas pasó de **13** en diciembre de 2025 a **32** en noviembre de 2026 (aproximadamente **146 % más** entre ambos meses).

En todo el período se registraron **258 operaciones completadas**, con **ARS 15.551.600,00** de volumen procesado y **ARS 89.422,70** de comisiones registradas o estimadas.

**Interpretación:** los meses de mayor actividad, volumen e ingresos no coinciden. Conviene analizar la mezcla de servicios y las tarifas, además del número de transacciones. El aumento observado describe este dataset simulado; no prueba un crecimiento real de mercado.

### 5.3 Tres servicios menos utilizados

| Servicio | Categoría | Operaciones completadas |
| --- | --- | ---: |
| Servicio de gestión financiera | Servicios financieros | 9 |
| Pago de tarjeta de crédito | Servicios financieros | 15 |
| Recarga de transporte | Recargas | 17 |

**Interpretación:** dos de los tres servicios con menor utilización pertenecen a la categoría Servicios financieros. Esto justifica investigar posibles barreras de adopción, pero los conteos no permiten identificar por sí solos la causa.

### 5.4 Ranking por categoría

La consulta usa `RANK() OVER (PARTITION BY nombre_categoria ORDER BY operaciones_completadas DESC)` para comparar los servicios dentro de cada categoría.

| Categoría | Servicio líder | Operaciones completadas |
| --- | --- | ---: |
| Transferencias | Transferencia entre usuarios FinPay | 49 |
| Pagos | Pago con código QR | 48 |
| Recargas | Recarga de celular | 19 |
| Servicios financieros | Pago de tarjeta de crédito | 15 |

**Interpretación:** transferencias entre usuarios y pagos QR son los servicios con mayor frecuencia de uso. La categoría Servicios financieros concentra una actividad menor y podría requerir un análisis específico de adopción.

## 6. Recomendaciones de negocio

1. **Profundizar el análisis de clientes:** investigar qué productos e importes explican las diferencias de ingresos por comisiones, en vez de segmentar únicamente por cantidad de operaciones.
2. **Examinar la mezcla de servicios por mes:** distinguir crecimiento de operaciones, volumen y comisiones; los máximos de estas métricas se producen en meses diferentes.
3. **Evaluar servicios de baja utilización:** realizar análisis adicionales antes de proponer campañas o cambios de producto, especialmente en Servicios financieros.
4. **Mejorar la calidad de los datos:** controlar los campos de comisión y los teléfonos no informados. Las estimaciones de comisiones deben identificarse explícitamente en cualquier reporte.

Estas recomendaciones son hipótesis de trabajo basadas en un ejercicio simulado; no equivalen a decisiones validadas sobre una empresa real.

## 7. Estructura del repositorio

```text
FinPay/
├── README.md
├── estructura.sql
├── post_carga.sql
├── analisis.sql
├── diagrama_er.png          # Diagrama visual complementario
└── datos/
    ├── categorias.csv
    ├── clientes.csv
    ├── cuentas.csv
    ├── productos_financieros.csv
    └── operaciones.csv
```

Los archivos obligatorios para la evaluación son **`estructura.sql`**, **`analisis.sql`** y **`README.md`**. Los CSV, el ajuste de secuencias y el diagrama sirven para facilitar la reproducción y presentación del proyecto.

## 8. Cómo ejecutar el proyecto desde cero

**Requisitos:** PostgreSQL y DBeaver (o un cliente compatible con PostgreSQL), con permisos para crear bases y tablas.

1. **Crear una base de datos vacía** llamada `capstone_project`, por ejemplo, desde un editor conectado a `postgres`:
   ```sql
   CREATE DATABASE capstone_project;
   ```
   Esta instrucción solo se debe ejecutar si la base todavía no existe.

2. **Conectar un editor SQL a `capstone_project`.** Comprobarlo con:
   ```sql
   SELECT current_database();
   ```

3. **Ejecutar `estructura.sql` una sola vez** en la base vacía. Se crearán las cinco tablas en el esquema `public`.

4. **Importar los CSV** con DBeaver mediante clic derecho sobre la tabla → **Import Data** → **CSV**, en este orden:
   1. `datos/categorias.csv`
   2. `datos/clientes.csv`
   3. `datos/cuentas.csv`
   4. `datos/productos_financieros.csv`
   5. `datos/operaciones.csv`

   Utilizar **UTF-8**, separador **coma**, primera fila como **encabezado** y valores vacíos como **NULL**. Importar también las columnas `id_*` incluidas en los CSV. Comprobar que el mapeo de columnas y los tipos de datos sean correctos.

5. **Ejecutar `post_carga.sql`**, que actualiza las secuencias `SERIAL` después de importar IDs explícitos y muestra el número de filas de cada tabla.

6. **Ejecutar `analisis.sql`** desde DBeaver, completo o consulta por consulta. Contiene 11 bloques: controles de calidad, transformación de comisiones y cuatro análisis de negocio.

7. **Comparar los resultados** con las cantidades y principales hallazgos documentados en este README.

**Nota de reproducibilidad:** no reimportar los CSV en una base ya cargada, porque las claves primarias o únicas provocarán conflictos. Para repetir el proceso, utilizar una **base vacía**. No es necesario borrar la base de trabajo actual.

## 9. Alcance y limitaciones

- El proyecto es un **EDA académico**: analiza una simulación, no implementa un sistema bancario productivo.
- Las operaciones se registran como movimientos asociados a una cuenta; no se modelan saldos contables ni una transferencia de doble entrada entre cuentas.
- Todas las cifras están en ARS, sin conversión de divisas.
- Las comisiones faltantes de operaciones completadas se estiman con la tarifa del producto, sin disponer de un historial de cambios de tarifas.
- Los resultados representan únicamente el dataset incluido. No deben extrapolarse a clientes reales ni usarse para evaluar riesgo crediticio.

## 10. Conclusión

FinPay demuestra un flujo completo de análisis con PostgreSQL: **modelado relacional, carga reproducible de CSV, diagnóstico y tratamiento de datos faltantes, consultas con múltiples JOIN, agregaciones, funciones de fecha y Window Functions**.

El hallazgo principal es que **actividad, volumen operado e ingresos por comisiones son indicadores distintos**. Analizarlos conjuntamente permite describir mejor el desempeño simulado de la plataforma y formular preguntas de negocio para investigaciones posteriores.

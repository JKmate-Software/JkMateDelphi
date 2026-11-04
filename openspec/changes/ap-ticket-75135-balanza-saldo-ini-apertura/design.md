# Design

## Context

Ver proposal.md - Why. Cadena de llamadas (misma para Delphi y JK3 web):

```
TQRBalanzaComprobacion (Delphi)         webservice PROC_BALANCE_COMPROBACION_JK3 (JK3 web)
        |                                          |
PROC_BALANZA_COMPROBACION  ------------->  PROC_BALANCE_COMPROBACION_JK3
                                                   |  INSERT INTO SEMI_BALANZA_COMPROBACION
                                                   |  y suma por cuenta (hojas) o por hijos (padres)
                                                   v
                                         PROC_BALANZA_COMPROBACION4
                                           bloque 1: movimientos del rango (sin apertura si
                                                     FECHA_DESDE = inicio)
                                           bloque 2: cuentas sin movimientos en el rango
                                           bloque 3: SOLO si FECHA_DESDE = inicio: apertura
                                                     -> hoy en DEBE/HABER  (error)
```

En la versión optimizada que se aplica (Decisión 4), si `FECHA_DESDE` es posterior al inicio, antes
del bloque 1 se cargan los saldos iniciales netos por cuenta en `SEMI_BALANZA_COMPROBACION`
(`COD_FILTRO = FILTRO_SALDOS`), y el bloque 2 marca en `TABLA_TEMPORAL_FILTRO`
(`FILTRO = FILTRO_CUENTAS_2`) las cuentas con movimientos en el rango para saltearlas.

`PROC_BALANCE_COMPROBACION_JK3` suma las filas de cada cuenta, así que la fila de apertura del bloque
3 y la de movimientos del bloque 1 se combinan en una sola fila del reporte. Para los totales y las
cuentas padre calcula el saldo como `SALDO_INI_DEBE - SALDO_INI_HABER + DEBE - HABER`.

Verificado en la base `jardin-paz-col` (copia del 05/10/2026): firma y tipos de
`PROC_BALANZA_COMPROBACION4`, su código, el de `PROC_BALANZA_COMPROBACIONNIF` y los ejercicios 17-19
(cada uno con un asiento `DE_APERTURA = 1` fechado en `PRIMERA_FECHA_EJERCICIO`).

## Goals / Non-Goals

**Goals:**
- Que el bloque 3 de `PROC_BALANZA_COMPROBACION4` haga lo mismo que el de `PROC_BALANZA_COMPROBACIONNIF`.
- Aprovechar el cambio para llevar el SP a su versión optimizada (Decisión 4).

**Non-Goals:**
- Unificar los SPs de balanza fiscal y NIF, ni optimizar la versión NIF.
- Limpiar en el SP las filas que deja en `SEMI_BALANZA_COMPROBACION` y `TABLA_TEMPORAL_FILTRO`.
- Netear la apertura dentro del saldo inicial.
- Tocar `PROC_BALANCE_COMPROBACION_JK3`, `PROC_BALANZA_COMPROBACION`, `PROC_BALANZA_COMPROBACION2` o el
  reporte Delphi.

## Decisions

**1. Corregir en `PROC_BALANZA_COMPROBACION4` y no en un consumidor.** El dato sale mal del SP base;
corregirlo ahí arregla a la vez el reporte Delphi, el webservice JK3 y `PROC_BALANZA_COMPROBACION2`.
Alternativa descartada: reubicar la apertura en `PROC_BALANCE_COMPROBACION_JK3`, que no sabe qué
filas vienen de la apertura.

**2. Copiar el criterio de la versión NIF, sin netear (decisión del desarrollador).** El bloque 3 hace
`INTO ..., :SALDO_INI_DEBE, :SALDO_INI_HABER` con `DEBE = 0; HABER = 0;`, y calcula
`SALDO_DEBE`/`SALDO_HABER` como el neto de la apertura. Así fiscal y NIF dan lo mismo.
Alternativa descartada: netear la apertura en el saldo inicial (`CASE WHEN SUM(DEBE) > SUM(HABER)`),
como el bloque 1 cuando la fecha desde es posterior; daría S Ini de un solo lado, pero distinto de
NIF. En la práctica, cada cuenta suele tener la apertura de un solo lado.

**3. `CREATE OR ALTER PROCEDURE` con la firma de la versión optimizada (decisión del desarrollador).**
Mismos parámetros en el mismo orden y mismos campos de salida, pero el último parámetro queda
`INCLUIR_AJUSTE SMALLINT` (hoy `INCLUIRAJUSTE INTEGER`). Los consumidores lo pasan por posición con
valores 0/1, así que no cambian; después del ALTER se verifica que sigan válidos
(`RDB$VALID_BLR = 1`) y, si alguno quedara inválido, se recompila con su propio `CREATE OR ALTER` sin
cambios. Alternativa descartada: conservar `INCLUIRAJUSTE INTEGER` (no alteraba la firma, pero se
prefirió aplicar la versión optimizada tal cual).

**4. Usar como fuente la versión optimizada del SP (decisión del desarrollador).** Ya trae el bloque 3
corregido (igual que NIF) y reemplaza los `SELECT` por cuenta del saldo inicial y el recorrido de
`CUENTAS` con `EXISTS` correlacionados por una carga única en `SEMI_BALANZA_COMPROBACION` y una marca
en `TABLA_TEMPORAL_FILTRO`. Se aplica tal cual, más el comentario de encabezado con la fecha y el
ticket. Alternativa descartada: corregir solo el bloque 3 del SP actual (cambio mínimo, sin la mejora
de rendimiento).

**5. No borrar las filas auxiliares en el SP.** Las filas que el SP deja en `SEMI_BALANZA_COMPROBACION`
(`FILTRO_SALDOS`) y `TABLA_TEMPORAL_FILTRO` (`FILTRO_CUENTAS_2`) las limpia el mantenimiento diario
nocturno de las tablas `SEMI_`. Los códigos salen de `GEN_TABLA_FILTRO`, el mismo generador de los
filtros de cuentas, así que no chocan con el `FILTRO_CUENTA` de otra emisión.

**6. Comparar contra una copia del SP anterior en la base del change (decisión del desarrollador).**
Antes de reemplazarlo, el SP actual se copia como `PROC_BALANZA_COMPROBACION4_ANT` (mismo cuerpo que
el respaldo de `rollback/`) para medir tiempos y comparar resultados cuenta por cuenta contra la
versión optimizada sobre los mismos datos. La copia vive solo en `jardin-paz-col`, no va a clientes y
se borra al archivar. Alternativa descartada: comparar contra emisiones del reporte tomadas antes de
aplicar (manual, sin tiempos del SP aislado ni comparación por cuenta).

## Risks / Trade-offs

- [El SP de otros clientes puede no ser igual al de `jardin-paz-col`] -> antes de llevarlo a otro
  cliente, comparar su `PROC_BALANZA_COMPROBACION4` con el respaldo de `rollback/`. Si difiere,
  revisar a mano antes de aplicar.
- [Cambia lo que muestran el Delphi y el JK3 web para rangos desde el 01/01: la apertura se mueve de
  Debe/Haber a S Ini] -> es la corrección buscada; el saldo final y los totales de saldo no cambian.
  Avisar a los clientes que comparen contra listados viejos.
- [Una cuenta con apertura de los dos lados muestra S Ini D y S Ini H a la vez] -> se acepta, igual
  que en NIF (Decisión 2).
- [La reescritura cambia también los bloques 1 y 2] -> para un rango que empieza después del inicio
  del ejercicio el resultado tiene que ser idéntico al actual, cuenta por cuenta: se compara contra
  la copia `PROC_BALANZA_COMPROBACION4_ANT` en la base del change (Decisión 6, task 1.4).
- [Sin filtro de empresa entran los asientos con `COD_EMPRESA` NULL, que antes quedaban afuera] -> en
  `jardin-paz-col` no hay; antes de llevarlo a otro cliente, contar
  `ASIENTOS WHERE COD_EMPRESA IS NULL` y, si hay, revisarlo con el desarrollador.
- [`INCLUIR_AJUSTE` en NULL no devuelve nada] -> ningún consumidor actual lo pasa en NULL; un
  consumidor nuevo tiene que pasar 0 o 1.
- [Un dependiente queda inválido por el cambio de tipo del parámetro] -> se verifica
  `RDB$VALID_BLR` de los tres consumidores después del ALTER (Decisión 3).
- [El respaldo por `describe-procedure` no es byte-exacto] -> extraerlo con `isql -x` (está instalado
  Firebird 3.0 en `C:\Program Files\Firebird\Firebird_3_0\isql.exe`).

## Migration Plan

1. Respaldo del DDL actual del SP en `rollback/20261103-02-proc-balanza-comprobacion4-rollback.sql` (ya
   extraído; se verifica que siga igual antes de aplicar).
2. Aplicar en `jardin-paz-col` (con confirmación) `pendientes/01-proc-balanza-comprobacion4-ant.sql`
   (copia del SP actual como `PROC_BALANZA_COMPROBACION4_ANT`) y `pendientes/02-proc-balanza-comprobacion4.sql`
   (versión optimizada), y verificar que los consumidores siguen válidos.
3. Comparar resultados y tiempos de los dos SPs con `datos-prueba/comparar-sp-anterior-vs-optimizado.sql`
   (con confirmación, porque escribe en tablas auxiliares).
4. Verificar los escenarios de la spec con consultas y desde el reporte.
5. Al archivar, borrar `PROC_BALANZA_COMPROBACION4_ANT` (`pendientes/03-drop-...`, creado en ese
   momento).
6. Llevar a los clientes con el actualizador solo `02-proc-balanza-comprobacion4` (todos, porque el SP
   es común). Volver atrás = correr el script de `rollback/`.

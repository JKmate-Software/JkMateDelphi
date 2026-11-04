**Tarea JKmate:** #6612 -- Analizar por qué la Balanza de Comprobación no muestra saldos iniciales si el rango incluye el 01/01 (Jardines de Paz)
**Ticket JKmate:** #75135 -- ERROR INVENTARIO Y BALANCE
**Base:** jardin-paz-col -- E:\Bases\COLOMBIAF3-202610050300.FDB

# Proposal

## Why

La Balanza de Comprobación fiscal (para JARDINES DE PAZ S.A., "INVENTARIO Y BALANCES") no muestra el
saldo inicial cuando la fecha desde es el primer día del ejercicio: el asiento de apertura se suma en
las columnas Debe/Haber del período en vez de en S Ini D/H. El saldo final queda bien, pero los
movimientos del período quedan inflados y el saldo anterior en cero, que es lo que reporta el ticket.

Causa: el bloque de apertura de `PROC_BALANZA_COMPROBACION4` (cuando `FECHA_DESDE` es la primera fecha
del ejercicio) carga `SUM(DEBE)`/`SUM(HABER)` del asiento de apertura en `DEBE`/`HABER` con
`SALDO_INI_* = 0`. La versión NIF (`PROC_BALANZA_COMPROBACIONNIF`) hace lo correcto: los carga en
`SALDO_INI_DEBE`/`SALDO_INI_HABER` con `DEBE = HABER = 0`.

Evidencia (copia del cliente del 05/10/2026, ejercicio 2026, cuenta 110505 CAJA GENERAL, rango
01/01/2026 - 31/01/2026): movimientos Debe 297.416.933,83 + apertura 165.980.255,85 = 463.397.189,68 en
la columna Debe; Haber 403.700.213,00; saldo 59.696.976,68, igual al Saldo D de la captura del
cliente. S Ini D/H vacíos.

## What Changes

- `PROC_BALANZA_COMPROBACION4` se reemplaza por su **versión optimizada** (hecha antes por
  rendimiento, aportada por el desarrollador), que ya trae la corrección: en el bloque de apertura
  (`FECHA_DESDE = FECHA_INICIO_EJERCICIO`) el asiento de apertura va a `SALDO_INI_DEBE`/`SALDO_INI_HABER`
  (sumas brutas de debe y haber, sin netear, igual que la versión NIF) y `DEBE`/`HABER` quedan en 0.
  `SALDO_DEBE`/`SALDO_HABER` no cambian.
- La versión optimizada calcula los saldos iniciales una sola vez (en `SEMI_BALANZA_COMPROBACION`) en
  vez de un `SELECT` por cuenta, y arma las cuentas sin movimientos en el rango con
  `TABLA_TEMPORAL_FILTRO` en vez de recorrer `CUENTAS` con `EXISTS` correlacionados. No las borra: las
  limpia el mantenimiento diario nocturno de las tablas `SEMI_`.
- Firma: mismos parámetros en el mismo orden y mismos campos de salida, pero el último parámetro pasa
  de `INCLUIRAJUSTE INTEGER` a `INCLUIR_AJUSTE SMALLINT`. Los consumidores lo pasan por posición.
- Cambios de comportamiento colaterales, aceptados:
  - Sin filtro de empresa (`COD_EMPRESA` NULL) entran también los asientos sin `COD_EMPRESA`; antes
    quedaban afuera siempre. En `jardin-paz-col` no hay asientos así.
  - `INCLUIR_AJUSTE` en NULL no trae ningún asiento (antes traía todos). Ningún consumidor lo pasa
    en NULL: `PROC_BALANCE_COMPROBACION_JK3` hace `COALESCE(..., 0)` y `PROC_BALANZA_COMPROBACION2`
    pasa `0`.
  - Las filas salen sin `ORDER BY`; los dos consumidores reordenan por `CODIGO_JERARQUICO`.
- No hay cambios en código Delphi.

## Capabilities

### New Capabilities
- `balanza-comprobacion`: cómo la Balanza de Comprobación fiscal reparte saldo inicial, movimientos
  del período y saldo final, en particular el asiento de apertura del ejercicio.

### Modified Capabilities
(ninguna)

## Impact

**Módulos / unidades Delphi:** ninguna unidad se modifica. El reporte que lo muestra es
`VCSN/modulocontabilidad/ReportBalanzaComprobacion.pas` (`TQRBalanzaComprobacion`), lanzado desde
`VCSN/modulocontabilidad/UConfiguracionListadosBalanzaComprobacion.pas`, módulo `contabilidad`. No toca
el core.

**Variante:** todos los clientes (el SP es común). El título "INVENTARIO Y BALANCES" es solo de
`{$IFDEF PRJ_COL_JDPAZ}`, pero el comportamiento corregido aplica a todos.

**Objetos de BD modificados:** `PROC_BALANZA_COMPROBACION4` (reescritura del cuerpo; último parámetro
renombrado y de `INTEGER` a `SMALLINT`, misma posición). Pasa a escribir en `SEMI_BALANZA_COMPROBACION`
y `TABLA_TEMPORAL_FILTRO` con códigos de `GEN_TABLA_FILTRO`.

**Consumidores** (reescritura con firma compatible por posición: riesgo MEDIO; hay que verificar que
sigan válidos después del ALTER. En todos el saldo final no cambia, solo pasa el importe de la apertura
de Debe/Haber a S Ini cuando la fecha desde es el inicio del ejercicio; para rangos que empiezan
después, el resultado debe ser idéntico al actual):

- `PROC_BALANCE_COMPROBACION_JK3` (SP, riesgo MEDIO): consume `PROC_BALANZA_COMPROBACION4`; sus totales
  `TOTAL_SALDO_*` (= saldo ini + debe - haber) no cambian.
  - `PROC_BALANZA_COMPROBACION` (SP, riesgo MEDIO) -> `TQRBalanzaComprobacion` y
    `TConfiguracionListadosBalanzaComprobacion` en `modulocontabilidad` (riesgo MEDIO): es el caso
    del ticket.
  - JK3 web (riesgo MEDIO): webservice `PROC_BALANCE_COMPROBACION_JK3`, usado por el proceso
    `abm/mayor_contabilidad` y el reporte `reporteBalanceComprobacion`. Ganan la misma corrección.
- `PROC_BALANZA_COMPROBACION2` (SP, riesgo MEDIO): también consume `PROC_BALANZA_COMPROBACION4`; sin
  consumidores Delphi encontrados (grep en `VCSN/`).
- `VCSN/modulocontabilidad/ReportBalanceConSaldos.pas` menciona `PROC_BALANZA_COMPROBACION` solo en un
  comentario.

Fuentes: grep en `VCSN/`, `RDB$DEPENDENCIES` y `JKMT_DONDE_SE_USA` en la base `jardin-paz-col` (no hay
base de desarrollo en el registro; `tepic` no tiene `JKMT_DONDE_SE_USA`).

**Fuera de alcance:** la variante NIF (ya funciona bien); el "Listado Mayor y Balance Mensual"
(`LIST_MAYOR_Y_BALANCE_MES_CUENTA`, ya trata la apertura como saldo anterior); exportar
transferencias de fondos (pedido aparte del ticket, ya respondido).

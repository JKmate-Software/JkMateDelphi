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

`PROC_BALANCE_COMPROBACION_JK3` suma las filas de cada cuenta, así que la fila de apertura del bloque
3 y la de movimientos del bloque 1 se combinan en una sola fila del reporte. Para los totales y las
cuentas padre calcula el saldo como `SALDO_INI_DEBE - SALDO_INI_HABER + DEBE - HABER`.

Verificado en la base `jardin-paz-col` (copia del 05/10/2026): firma y tipos de
`PROC_BALANZA_COMPROBACION4`, su código, el de `PROC_BALANZA_COMPROBACIONNIF` y los ejercicios 17-19
(cada uno con un asiento `DE_APERTURA = 1` fechado en `PRIMERA_FECHA_EJERCICIO`).

## Goals / Non-Goals

**Goals:**
- Que el bloque 3 de `PROC_BALANZA_COMPROBACION4` haga lo mismo que el de `PROC_BALANZA_COMPROBACIONNIF`.

**Non-Goals:**
- Reescribir o unificar los SPs de balanza (fiscal y NIF), ni ordenar los bloques 1 y 2.
- Netear la apertura dentro del saldo inicial.
- Tocar `PROC_BALANCE_COMPROBACION_JK3`, `PROC_BALANZA_COMPROBACION`, `PROC_BALANZA_COMPROBACION2` o el
  reporte Delphi.

## Decisions

**1. Corregir en `PROC_BALANZA_COMPROBACION4` y no en un consumidor.** El dato sale mal del SP base;
corregirlo ahí arregla a la vez el reporte Delphi, el webservice JK3 y `PROC_BALANZA_COMPROBACION2`.
Alternativa descartada: reubicar la apertura en `PROC_BALANCE_COMPROBACION_JK3`, que no sabe qué
filas vienen de la apertura.

**2. Copiar el criterio de la versión NIF, sin netear (decisión del desarrollador).** El bloque 3 hace
`INTO ..., :SALDO_INI_DEBE, :SALDO_INI_HABER, :SALDO_DEBE, :SALDO_HABER` y `DEBE = 0; HABER = 0;`.
`SALDO_DEBE`/`SALDO_HABER` siguen siendo el neto de la apertura. Así fiscal y NIF dan lo mismo.
Alternativa descartada: netear la apertura en el saldo inicial (`CASE WHEN SUM(DEBE) > SUM(HABER)`),
como el bloque 1 cuando la fecha desde es posterior; daría S Ini de un solo lado, pero distinto de
NIF. En la práctica, cada cuenta suele tener la apertura de un solo lado.

**3. `CREATE OR ALTER PROCEDURE` con la firma idéntica.** Mismos parámetros, tipos y orden de salida
(sacados de `RDB$PROCEDURE_PARAMETERS`): ningún consumidor tiene que recompilarse ni cambiar. El
resto del cuerpo se copia tal cual; solo cambia el bloque 3, más un comentario de encabezado con la
fecha y el ticket.

## Risks / Trade-offs

- [El SP de otros clientes puede no ser igual al de `jardin-paz-col`] -> antes de llevarlo a otro
  cliente, comparar su `PROC_BALANZA_COMPROBACION4` con el respaldo de `rollback/`. Si difiere,
  revisar a mano antes de aplicar.
- [Cambia lo que muestran el Delphi y el JK3 web para rangos desde el 01/01: la apertura se mueve de
  Debe/Haber a S Ini] -> es la corrección buscada; el saldo final y los totales de saldo no cambian.
  Avisar a los clientes que comparen contra listados viejos.
- [Una cuenta con apertura de los dos lados muestra S Ini D y S Ini H a la vez] -> se acepta, igual
  que en NIF (Decisión 2).
- [El respaldo por `describe-procedure` no es byte-exacto] -> extraerlo con `isql -x` (está instalado
  Firebird 3.0 en `C:\Program Files\Firebird\Firebird_3_0\isql.exe`).

## Migration Plan

1. Respaldar el DDL actual del SP en `rollback/01-proc-balanza-comprobacion4-rollback.sql`.
2. Aplicar `pendientes/01-proc-balanza-comprobacion4.sql` en `jardin-paz-col` (con confirmación).
3. Verificar los escenarios de la spec con consultas y desde el reporte.
4. Llevarlo a los clientes con el actualizador (todos, porque el SP es común). Volver atrás = correr
   el script de `rollback/`.

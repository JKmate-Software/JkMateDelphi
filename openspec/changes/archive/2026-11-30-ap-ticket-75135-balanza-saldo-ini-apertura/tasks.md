# Tasks

## 1. Base de datos (base jardin-paz-col)

- [x] 1.1 Verificar que el respaldo `db-scripts/ap-ticket-75135-balanza-saldo-ini-apertura/rollback/20261103-02-proc-balanza-comprobacion4-rollback.sql` (ya extraído con `isql -x -ch ISO8859_1` de `jardin-paz-col` el 2026-11-03, firma original `INCLUIRAJUSTE INTEGER`) sigue coincidiendo con `RDB$PROCEDURE_SOURCE` de `PROC_BALANZA_COMPROBACION4` en la base. Si difiere, volver a extraerlo y regenerar también `pendientes/01-proc-balanza-comprobacion4-ant.sql` (mismo cuerpo, otro nombre) antes de pedir el ok.
- [x] 1.2 Aplicar, en este orden y en la base `jardin-paz-col`, `db-scripts/ap-ticket-75135-balanza-saldo-ini-apertura/pendientes/01-proc-balanza-comprobacion4-ant.sql` (copia del SP actual como `PROC_BALANZA_COMPROBACION4_ANT`, para la comparación; se borra al archivar, 5.1) y `db-scripts/ap-ticket-75135-balanza-saldo-ini-apertura/pendientes/02-proc-balanza-comprobacion4.sql` (`CREATE OR ALTER PROCEDURE PROC_BALANZA_COMPROBACION4`, versión optimizada, último parámetro `INCLUIR_AJUSTE SMALLINT`).
- [x] 1.3 Verificar con `describe-procedure` que el bloque `IF (:FECHA_DESDE = :FECHA_INICIO_EJERCICIO)` de `PROC_BALANZA_COMPROBACION4` carga `:SALDO_INI_DEBE, :SALDO_INI_HABER` con `DEBE = 0; HABER = 0;`, que `PROC_BALANZA_COMPROBACION4_ANT` es igual al respaldo, y que `PROC_BALANCE_COMPROBACION_JK3`, `PROC_BALANZA_COMPROBACION` y `PROC_BALANZA_COMPROBACION2` siguen válidos (`RDB$VALID_BLR = 1`); si alguno quedó inválido, avisar al desarrollador y recompilarlo con su propio `CREATE OR ALTER` sin cambios (script nuevo en `pendientes/`, con confirmación).
- [x] 1.4 (hecha en el cliente, por el cliente; confirmado 2026-11-30) Comparar `PROC_BALANZA_COMPROBACION4_ANT` contra `PROC_BALANZA_COMPROBACION4` con `db-scripts/ap-ticket-75135-balanza-saldo-ini-apertura/datos-prueba/comparar-sp-anterior-vs-optimizado.sql`, en `jardin-paz-col`. Escribe en la base (filtro de cuentas `-75135` y las tablas auxiliares de la versión optimizada): mostrar el script y los casos al desarrollador y ejecutarlo solo con su ok. Filtro: todas las cuentas de movimiento (971 en la copia del 05/10/2026). Casos, cada uno con `INCLUIR_AJUSTE` 0 y 1 y empresa NULL, más uno con el `COD_EMPRESA` de los asientos:
  - Ejercicio 19 (2026), 01/01/2026 - 31/01/2026: consulta 2b, 0 filas.
  - Ejercicio 18 (2025), 01/01/2025 - 31/12/2025: consulta 2b, 0 filas.
  - Ejercicio 19, 01/02/2026 - 28/02/2026: consulta 2a, 0 filas.
  - Ejercicio 19, 01/09/2026 - 30/09/2026: consulta 2a, 0 filas (saldo inicial con muchos meses).
  - Ejercicio 18, 01/12/2025 - 31/12/2025: consulta 2a, 0 filas.
  - Tiempos (paso 3 del script, `analyze-query-performance`, 3 iteraciones, alternando el orden): los casos de septiembre 2026, diciembre 2025 y año 2025 completo.
  Dejar en esta task una tabla con caso, filas con diferencias y tiempo promedio de cada SP. Si algún caso da diferencias, parar y revisarlo con el desarrollador antes de seguir (volver atrás = `rollback/20261103-02-proc-balanza-comprobacion4-rollback.sql`). Al final, correr el `DELETE` del paso 4.
- [x] 1.5 Verificar por consulta los valores esperados para la cuenta 110505, ejercicio 2026 (`COD_DATO_EJERCICIO = 19`), rango 01/01/2026 - 31/01/2026: sumar `DET_ASIENTOS` separando `DE_APERTURA = 1` (S Ini esperado) de `DE_APERTURA = 0` (Debe/Haber esperados), excluyendo `DE_CIERRE = 1`. En la copia del 05/10/2026: apertura Debe 165.980.255,85; movimientos Debe 297.416.933,83 y Haber 403.700.213,00; saldo 59.696.976,68. Anotar los valores para contrastarlos en la verificación manual (4.1).

## 2. Delphi

Sin cambios: `ReportBalanzaComprobacion.pas` y `UConfiguracionListadosBalanzaComprobacion.pas` leen los mismos campos del SP. No hay compilación.

## 3. JK3 web

- [ ] 3.1 (fuera del repo) En JK3 web, abrir el balance de comprobación (`abm/mayor_contabilidad` / `reporteBalanceComprobacion`, webservice `PROC_BALANCE_COMPROBACION_JK3`) con el mismo rango 01/01/2026 - 31/01/2026, en un entorno con el SP actualizado, y verificar que la apertura sale en el saldo inicial y que el saldo final no cambió.

## 4. Verificación funcional manual (desarrollador)

- [x] 4.1 (hecha en el cliente, por el cliente, que dio el OK; confirmado 2026-11-30) En el módulo Contabilidad compilado para Jardines de Paz, contra `jardin-paz-col`, emitir Listados > Balanza de Comprobación ("INVENTARIO Y BALANCES") y verificar los escenarios de `specs/balanza-comprobacion/spec.md`:
  - Ejercicio 2026, 01/01/2026 - 31/01/2026, cuenta 110505: S Ini D 165.980.255,85; Debe 297.416.933,83; Haber 403.700.213,00; Saldo D 59.696.976,68 (los valores de 1.5).
  - Mismo rango: cuenta con apertura y sin movimientos en enero: importe en S Ini, Debe y Haber en cero.
  - Ejercicio 2026, 01/02/2026 - 28/02/2026: S Ini = apertura + enero (neto), Debe/Haber solo febrero.
  - Ejercicio 2025, 01/01/2025 - 31/01/2025: igual que el primer caso (pasa en cualquier ejercicio).
  - Totales de saldo del reporte iguales a los de antes del cambio para el mismo rango (lo garantiza la comparación de 1.4; acá se confirma en el reporte).
  - Tiempo de emisión del reporte acorde a lo medido en 1.4.
  - Con y sin "solo cuentas de movimiento" e "incluir ajustes".

## 5. Limpieza (al archivar, con `jkmate-archive`)

- [ ] 5.1 Borrar la copia de comparación: crear `db-scripts/ap-ticket-75135-balanza-saldo-ini-apertura/pendientes/03-drop-proc-balanza-comprobacion4-ant.sql` con `DROP PROCEDURE PROC_BALANZA_COMPROBACION4_ANT;` (antes, verificar en `RDB$DEPENDENCIES` que nada depende de él) y aplicarlo en `jardin-paz-col` con confirmación. Se crea recién al archivar para que no entre en el grupo de 1.2.

## Workflow follow-up

- Llevar a los demás clientes solo `02-proc-balanza-comprobacion4` (no `01-...-ant` ni `03-drop-...`, que son de la comparación en la base del change) con el actualizador (el SP es común a todos), comparando antes su `PROC_BALANZA_COMPROBACION4` con el respaldo de `rollback/` y contando sus asientos con `COD_EMPRESA` NULL (con la versión optimizada entran en la balanza sin filtro de empresa; si hay, revisarlo antes).
- Avisarle a la cliente qué probar (caso 4.1) y archivar con `jkmate-archive` cuando confirme.

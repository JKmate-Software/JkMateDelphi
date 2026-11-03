# Tasks

## 1. Base de datos (base jardin-paz-col)

- [ ] 1.1 Antes de aplicar, respaldar el DDL actual de `PROC_BALANZA_COMPROBACION4` en `db-scripts/ap-ticket-75135-balanza-saldo-ini-apertura/rollback/01-proc-balanza-comprobacion4-rollback.sql`, extraído con `isql -x -ch ISO8859_1` (byte-exacto) como `SET TERM ^ ;` + `CREATE OR ALTER PROCEDURE ...` + `SET TERM ; ^`, con el encabezado mínimo de `db-scripts/README.md`. Verificar que el cuerpo del respaldo coincide con `RDB$PROCEDURE_SOURCE` de la base y que solo difiere del pendiente en el bloque de apertura y los comentarios.
- [ ] 1.2 Aplicar `db-scripts/ap-ticket-75135-balanza-saldo-ini-apertura/pendientes/01-proc-balanza-comprobacion4.sql` (`CREATE OR ALTER PROCEDURE PROC_BALANZA_COMPROBACION4`, misma firma) en la base `jardin-paz-col`. Verificar con `describe-procedure` que el bloque `IF (:FECHA_DESDE = :FECHA_INICIO_EJERCICIO)` carga `:SALDO_INI_DEBE, :SALDO_INI_HABER` y pone `DEBE= 0; HABER= 0;`, y que `PROC_BALANCE_COMPROBACION_JK3`, `PROC_BALANZA_COMPROBACION` y `PROC_BALANZA_COMPROBACION2` siguen válidos (`RDB$VALID_BLR = 1`).
- [ ] 1.3 Verificar por consulta los valores esperados para la cuenta 110505, ejercicio 2026 (`COD_DATO_EJERCICIO = 19`), rango 01/01/2026 - 31/01/2026: sumar `DET_ASIENTOS` separando `DE_APERTURA = 1` (S Ini esperado) de `DE_APERTURA = 0` (Debe/Haber esperados), excluyendo `DE_CIERRE = 1`. En la copia del 05/10/2026: apertura Debe 165.980.255,85; movimientos Debe 297.416.933,83 y Haber 403.700.213,00; saldo 59.696.976,68. Anotar los valores para contrastarlos en la verificación manual (4.1).

## 2. Delphi

Sin cambios: `ReportBalanzaComprobacion.pas` y `UConfiguracionListadosBalanzaComprobacion.pas` leen los mismos campos del SP. No hay compilación.

## 3. JK3 web

- [ ] 3.1 (fuera del repo) En JK3 web, abrir el balance de comprobación (`abm/mayor_contabilidad` / `reporteBalanceComprobacion`, webservice `PROC_BALANCE_COMPROBACION_JK3`) con el mismo rango 01/01/2026 - 31/01/2026, en un entorno con el SP actualizado, y verificar que la apertura sale en el saldo inicial y que el saldo final no cambió.

## 4. Verificación funcional manual (desarrollador)

- [ ] 4.1 En el módulo Contabilidad compilado para Jardines de Paz, contra `jardin-paz-col`, emitir Listados > Balanza de Comprobación ("INVENTARIO Y BALANCES") y verificar los escenarios de `specs/balanza-comprobacion/spec.md`:
  - Ejercicio 2026, 01/01/2026 - 31/01/2026, cuenta 110505: S Ini D 165.980.255,85; Debe 297.416.933,83; Haber 403.700.213,00; Saldo D 59.696.976,68 (los valores de 1.3).
  - Mismo rango: cuenta con apertura y sin movimientos en enero: importe en S Ini, Debe y Haber en cero.
  - Ejercicio 2026, 01/02/2026 - 28/02/2026: S Ini = apertura + enero (neto), Debe/Haber solo febrero.
  - Ejercicio 2025, 01/01/2025 - 31/01/2025: igual que el primer caso (pasa en cualquier ejercicio).
  - Totales de saldo del reporte iguales a los de antes del cambio para el mismo rango (tomar una captura del reporte antes de aplicar 1.2).
  - Con y sin "solo cuentas de movimiento" e "incluir ajustes".

## Workflow follow-up

- Llevar el script a los demás clientes con el actualizador (el SP es común a todos), comparando antes su `PROC_BALANZA_COMPROBACION4` con el respaldo de `rollback/`.
- Avisarle a la cliente qué probar (caso 4.1) y archivar con `jkmate-archive` cuando confirme.

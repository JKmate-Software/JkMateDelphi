# Tasks

## 1. Base de datos (base `descanso`; después, cada base de cliente vía actualizador)

- [x] 1.1 Extraer la definición actual de `CONSULTA_ESTADOS_PARCELAS` de la base del change a `db-scripts/carog-ticket-75369-cubo-estados-parcelas/rollback/20261207-01-consulta-estados-parcelas-rollback.sql` (`CREATE OR ALTER` completo con sus 24 columnas). Compararla con la fuente que usa el script 01: si difiere en algo más que lo corregido, frenar y revisar.
- [x] 1.2 Reemplazar `CONSULTA_ESTADOS_PARCELAS` con `db-scripts/carog-ticket-75369-cubo-estados-parcelas/aplicados/20261207-01-consulta-estados-parcelas.sql`. Verificar con `SELECT` sobre el procedimiento:
  - misma cantidad de filas que antes (una por parcela)
  - una parcela sin propuesta: `MONTO_DEUDA` y `DEUDA_CREDITO` en 0, `TELEFONO`, `DOMICILIO`, `TELEFONO_MOVIL`, `DNI`, `COBRADOR` vacíos
  - una propuesta con más de un crédito: `DEUDA_CREDITO` = `SUM(IMPORTE)` de `RECLAMOS_CREDITOS(<propuesta>, CURRENT_DATE, '01/01/1900', NULL, NULL, 1)` y `CANT_CUOTAS_ADEU_CREDITO` = cantidad de filas
  - una propuesta con más de una configuración de cuota periódica: `MONTO_DEUDA` y `CANT_CUOTAS_ADEU_CUO_PER` suman las de todas
  - tiempo de ejecución comparado con la versión anterior
- [x] 1.3 Dar de alta las dimensiones con `db-scripts/carog-ticket-75369-cubo-estados-parcelas/aplicados/20261207-02-dimensiones-cubo-estados-parcelas.sql`. Verificar 6 filas en `DIMENSIONES_CUBO` para el proceso `TFormCuboEstadosParcelas` y que correrlo de nuevo no agrega filas.
- [x] 1.4 Respaldar la versión del script 01 (vigente en descanso y Unidos) en `db-scripts/carog-ticket-75369-cubo-estados-parcelas/rollback/20261207-03-consulta-estados-parcelas-rendimiento-rollback.sql`.
- [x] 1.5 Bajar el tiempo de `CONSULTA_ESTADOS_PARCELAS` con `db-scripts/carog-ticket-75369-cubo-estados-parcelas/aplicados/20261207-03-consulta-estados-parcelas-rendimiento.sql` (filtro de cuotas periódicas con `+ 0` y días vencidos en la misma consulta). Verificar en Unidos:
  - tiempo de las primeras 1.000 parcelas (antes: 72 s)
  - mismos totales de `MONTO_DEUDA`, `CANT_CUOTAS_ADEU_CUO_PER` y `CANT_DIAS_VENCIDOS` que antes del cambio en esas 1.000 parcelas

## 2. Delphi

Sin cambios: `VCSN/moduloparque/UCuboEstadosParcelas.pas` / `.dfm` no se modifican ni se recompilan (las dimensiones nuevas las carga `TFormCubo.CargarDimensionesBase` desde la base).

## 3. Verificación funcional (desarrollador)

- [x] 3.1 Abrir Parque > Cubo Estados Parcelas con el ejecutable actual contra la base del change:
  - aparecen todas las parcelas, con y sin propuesta
  - las dimensiones Telefono Movil, DNI, Estado Deuda Credito, Cuotas Adeudadas Cuo Per, Cuotas Adeudadas Credito y Cobrador están disponibles y se pueden arrastrar a filas
  - una parcela sin deuda muestra 0 aunque la anterior en la grilla tenga deuda
  - los importes de deuda de una propuesta con varios créditos coinciden con su estado de cuenta

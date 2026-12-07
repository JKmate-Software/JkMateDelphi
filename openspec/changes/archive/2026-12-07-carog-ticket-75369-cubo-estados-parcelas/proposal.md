**Ticket JKmate:** #75369 -- cubo/listado
**Base:** descanso -- D:\bases\3\descanso\DESCANSO20251001.fdb (solo lectura en el registro: los scripts los corre el desarrollador)

# Proposal

## Why

UNIDOS SA pidió que el Cubo Estados Parcelas (módulo Parque) muestre todas las parcelas con teléfono
celular, DNI, estado de deuda y cantidad de cuotas adeudadas (cuotas periódicas y créditos) y el
cobrador, y reportó que los importes de deuda salen mal. El procedimiento que alimenta el cubo,
`CONSULTA_ESTADOS_PARCELAS`, arrastra valores de una parcela a la siguiente (una parcela al día o sin
propuesta aparece con la deuda, el teléfono o el domicilio de otra) y suma la deuda de un solo
crédito y de una sola configuración de cuota periódica.

## What Changes

- Corregir `CONSULTA_ESTADOS_PARCELAS` para todos los clientes:
  - cada parcela arranca con sus columnas limpias (deuda, teléfono, domicilio, categoría, tipo de
    contrato, vencimiento de la propuesta);
  - `DEUDA_CREDITO` = suma de la deuda de todos los créditos de la propuesta, sigue saliendo de
    `RECLAMOS_CREDITOS` (sin cambios en ese cálculo);
  - `MONTO_DEUDA` = suma de la deuda de todas las configuraciones de cuota periódica de la propuesta.
- Agregar al final de la salida, para todos: `TELEFONO_MOVIL`, `DNI`, `ESTADO_DEUDA_CREDITO`,
  `CANT_CUOTAS_ADEU_CUO_PER`, `CANT_CUOTAS_ADEU_CREDITO` y `COBRADOR` (cobrador asignado al medio de
  cobro del crédito o, si no tiene, el de la zona de cobranza del medio de cobro).
- Dar de alta esas columnas como dimensiones del cubo en `DIMENSIONES_CUBO` (datos), que el cubo carga
  solo con `TFormCubo.CargarDimensionesBase`.
- **Sin cambios en Delphi**: `VCSN/moduloparque/UCuboEstadosParcelas.pas` / `.dfm`
  (`TFormCuboEstadosParcelas`) no se tocan ni se recompilan.

## Capabilities

### New Capabilities
- `cubo-estados-parcelas`: contenido y deuda que muestra el Cubo Estados Parcelas por parcela.

### Modified Capabilities
(ninguna)

## Impact

- **Módulos**: `VCSN/moduloparque` (cubo `TFormCuboEstadosParcelas`, menú Parque). No toca el core ni
  unidades Delphi.
- **Variante**: todos los clientes (el procedimiento y el cubo no tienen `{$IFDEF}` propios).
- **BD**:
  - `CONSULTA_ESTADOS_PARCELAS` (procedimiento existente, se reemplaza): mismas columnas en el mismo
    orden y tipo, más 6 al final.
  - `DIMENSIONES_CUBO`: 6 filas nuevas para el proceso `TFormCuboEstadosParcelas`.
- **Consumidores de `CONSULTA_ESTADOS_PARCELAS`**:
  - `TFormCuboEstadosParcelas` (`VCSN/moduloparque/UCuboEstadosParcelas.pas`), riesgo BAJO: hace
    `SELECT *` y crea dimensiones por nombre de campo; las columnas nuevas van al final.
  - Otros SPs / JK3 web: el catálogo no registra dependencias. La búsqueda en `VCSN/` se hizo en
    `moduloparque` y `moduloestadisticas`; la de todo `VCSN/` no terminó (tiempo).
- **Riesgo por cliente**: el script reemplaza la versión de cada base por la de descanso corregida. Si
  un cliente tiene una versión propia del procedimiento, la pierde: extraer el respaldo de cada base
  antes de aplicar y compararlo. UNIDOS no está en el registro de mcpFirebird.
- **Datos**: cambian los valores mostrados (deuda de parcelas que antes heredaban la de otra parcela,
  deuda de propuestas con varios créditos o configuraciones); es la corrección pedida.

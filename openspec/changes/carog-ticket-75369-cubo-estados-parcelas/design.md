## Context

El cubo `TFormCuboEstadosParcelas` (`VCSN/moduloparque/UCuboEstadosParcelas.pas`) hace
`SELECT * FROM CONSULTA_ESTADOS_PARCELAS` y crea sus dimensiones fijas en `CargarDimensiones`. La clase
base `TFormCubo` (`VCSN/UFormCubo.pas`, constructor) llama después a `CargarDimensionesBase`, que
agrega las dimensiones de `DIMENSIONES_CUBO` del `COD_PROCESO_SISTEMA` cuyo `PROCESO` es el
`ClassName` del cubo (ABM "Dimensiones Cubos Personalizados" en Estadísticas). En descanso no hay filas
para este cubo; las existentes de otros cubos usan `POSICION = 'Barra'`.

Fuente del procedimiento leída de la base `descanso`. Errores encontrados:

1. Variables de salida no reiniciadas por parcela: un `SELECT ... INTO` sin filas no pisa el valor,
   así que `MONTO_DEUDA`, `DEUDA_CREDITO`, `TELEFONO`, `DOMICILIO`, `CAT_CONFIG_CUOTA_PERIODICAS`,
   `TIPO_CONTRATO` y `F_VENC_PROPUESTA` quedaban con los de la parcela anterior.
2. `SELECT FIRST 1 SUM(IMPORTE) ... GROUP BY COD_CREDITO, DESCRIPCION`: solo el primer crédito.
3. Deuda de cuota periódica solo de `MAX(COD_CONFIGURACION)`.

## Goals / Non-Goals

**Goals:** corregir la deuda y el arrastre de valores; agregar celular, DNI, estado de deuda de
créditos, cuotas adeudadas (cuota periódica y crédito) y cobrador; que el ejecutable actual las muestre.

**Non-Goals:** tocar `UCuboEstadosParcelas.pas`/`.dfm` (incluidas las dimensiones
`CANT_NIVEL_*` que se crean dos veces); cambiar `RECLAMOS_CREDITOS` ni cómo calcula la deuda de
crédito (incluye punitorios con los parámetros actuales, el desarrollador confirmó que está bien);
cambiar el criterio de `ESTADO_CUOTA_PERIODICA`, `CANT_DIAS_VENCIDOS` y `CAT_CONFIG_CUOTA_PERIODICAS`
(siguen saliendo de la configuración de mayor código).

## Decisions

1. **`CREATE OR ALTER` de `CONSULTA_ESTADOS_PARCELAS`**, mismas 24 columnas en el mismo orden y tipo
   (tomados de `RDB$PROCEDURE_PARAMETERS` en descanso) y 6 nuevas al final. Sin parámetros de
   entrada, como hoy. Es un procedimiento de consulta usado solo por el cubo: no se le agrega el
   contrato `RESULTADO`/`MENSAJE_ERROR` ni se cambia el nombre (es existente).
2. **Reinicio por parcela** al principio del `FOR`: todas las columnas dependientes de la propuesta.
   Importes y conteos en 0 (antes `NULL` cuando no había deuda); textos en `''`.
3. **Deuda de crédito**: `SELECT COALESCE(SUM(IMPORTE),0), COUNT(*) FROM RECLAMOS_CREDITOS(<mismos
   parámetros que hoy>)`, sin `GROUP BY` ni `FIRST`: suma todos los créditos activos y cuenta sus
   cuotas vencidas sin pagar (cada fila de `RECLAMOS_CREDITOS` es una cuota).
4. **Deuda de cuota periódica**: mismo filtro que hoy (no anulada, vencida a hoy, sin pago ni
   rendición, posterior a `SUSPENDIDO_HASTA`), pero por `CO.COD_PROPUESTA` en lugar de una
   configuración, con `COUNT(*)` para las cuotas adeudadas.
5. **Estado de deuda de crédito y cobrador**: `LIST(DISTINCT ..., ', ')` sobre los créditos no
   anulados de la propuesta (`CREDITOS.COD_ESTADO_DEUDA` → `ESTADOS_DEUDAS.ESTADO`;
   `CREDITOS.COD_MEDIO_COBRO` → `MEDIOS_COBROS`; cobrador = `COALESCE(MEDIOS_COBROS.COD_COBRADOR_ASIGNADO, ZONA_COBRANZA.COD_COBRADOR)` (LEFT JOIN a la zona del medio de cobro) → `COBRADORES.NOMBRE`), cortado a
   250 caracteres. Para el estado se toman todos los créditos no anulados (no solo los de estado
   activo), para que se vea también un crédito cancelado o en otro estado.
6. **Celular y DNI** del primer titular (`PRIMER_TITULAR_PROPUESTA`, como `CLIENTE`):
   `CARACTERISTICA_MOVIL || ' ' || TELEFONO_MOVIL` y `NRO_DOCUMENTO`.
7. **`ZONA`**: si no hay zona queda `'SIN DESIGNAR'` (antes el reinicio a `''` hacía que el control de
   `NULL` nunca se cumpliera y quedaba vacía).
8. **Dimensiones en `DIMENSIONES_CUBO`** (script 02): un `INSERT ... SELECT` por campo, con
   `COD_DIMENSION_CUBO = MAX + 1` (la tabla no tiene generador ni trigger) y `NOT EXISTS` para que sea
   idempotente; si el proceso todavía no está en `PROCESOS_SISTEMAS` no inserta nada.

## Risks / Trade-offs

- **Versiones distintas por cliente**: el script pisa la versión de cada base. Mitigación: respaldo por
  base en `rollback/` antes de aplicar y comparación con la de descanso; si difiere en algo propio del
  cliente, frenar y revisar.
- **Rendimiento**: se agregan, por parcela con propuesta, dos consultas sobre `CREDITOS` y un
  `COUNT` más; `RECLAMOS_CREDITOS` se llama una vez como antes. Medir el tiempo de apertura del cubo
  antes y después.
- **`DIMENSIONES_CUBO` sin generador**: dos altas simultáneas desde el ABM podrían chocar con el
  `MAX + 1`; el script corre en una sola transacción de instalación.

## Rendimiento (script 03)

Medido en Unidos (26.366 parcelas, 1,94 millones de cuotas periódicas): 72 s las primeras 1.000
parcelas. La suma de cuotas periódicas impagas tardaba 36 s y `CANT_DIAS_VENCIDOS_CUO_PER` 34 s: con el
filtro `ANULADO = 0 AND FECHA_PAGO IS NULL AND FECHA_RENDICION IS NULL`, Firebird combina los índices
de esas columnas (muy poco selectivos) con el de `COD_CONFIGURACION` y recorre gran parte de la tabla
por cada propuesta. Con `ANULADO + 0`, `FECHA_PAGO + 0` y `FECHA_RENDICION + 0` la suma baja a 0,9 s.

Decisión: en `CONSULTA_ESTADOS_PARCELAS`, filtro con `+ 0` y días vencidos calculados en la misma
consulta (`MIN` del vencimiento impago de la configuración de mayor código, igual que
`CANT_DIAS_VENCIDOS_CUO_PER`). `CANT_DIAS_VENCIDOS_CUO_PER` no se modifica: es compartido y tendría
el mismo problema en otros procesos (fuera de alcance; candidato a otro ticket).

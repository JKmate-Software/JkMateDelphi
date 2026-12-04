# Validación de ticket #73489 — error en cubo deudas crédito histórico

**Veredicto:** Confirmar necesidad (con un bug real confirmado en la parte 1)

**Cliente:** Desarrollo Urbano de Tepic (base `tepic`, copia local del 13/10/2026) · **Asignado:** Carolina ·
**Estado:** Esperando información del cliente · **Tipo:** Desktop

El ticket mezcla **dos reclamos distintos** sobre el mismo SP `CONSULTA_DEUDA_CREDITOS_HIST`, que usan el
cubo Delphi `VCSN/moduloestadisticas/UCUBODEUDASCREDITOSHIST.pas` ("Cubo Deudas Creditos Hist") y el
panel web JK3 "Deuda Créditos Histórico". Conviene tratarlos por separado.

## Pedido literal

> (04/06) "Productos que no son nichos ni terrenos está mostrando datos de parcelas y manzanas; ese de
> ejemplo es una venta de servicios funerarios y no tiene porque sacar esos datos. Adjunto imagen."

> (23/11) "esto es lo que hay que revisar en el panel web de DEUDA CREDITOS HISTORICO, la formula del
> campo capital a vencer, comenta la contadora Edith que el resultado de ese campo debe de ser lo que se
> obtenga de la resta de la columna saldo a pagar menos la columna de total vencido"

El 01/12 Carolina respondió explicando cómo se calcula hoy el capital a vencer y pasó el ticket a
"Esperando información del cliente".

## Descomposición

| Elemento | Reclamo 1: parcela/manzana | Reclamo 2: capital a vencer |
|---|---|---|
| **Pedido literal** | Que créditos que no son de nichos/terrenos no muestren parcela ni manzana | Que "capital a vencer" = "saldo a pagar" − "total vencido" |
| **Solución implícita** | No (es un reporte de error) | Sí: impone una fórmula |
| **Objetivo / necesidad** | Que el cubo/panel muestre datos correctos por crédito | Presumiblemente, que los totales cuadren (saldo = vencido + a vencer) en el reporte contable. **No está dicho.** |
| **Contexto y motivo** | Ejemplo: venta de servicios funerarios (captura no disponible) | Lo pide la contadora; no dice qué crédito ni con qué fechas/punitorio vio la diferencia |
| **Reglas citadas** | — | Implícita: saldo = vencido + a vencer |
| **Apertura** | — | No |

## Señales de alerta

- **Reporta un error, pero puede ser otra interpretación** (reclamo 2): el campo ya se calcula como
  capital de cuotas impagas que vencen después de la fecha histórica. La diferencia que ve la contadora
  probablemente viene de los parámetros (fecha hasta ≠ fecha histórica, punitorios) o de créditos
  refinanciados/con cuotas anuladas, no de la fórmula.
- **Pide reutilizar un campo que ya tiene otro significado** (reclamo 2): "capital a vencer" hoy es
  capital puro de cuotas futuras. Si pasa a ser una resta, en créditos con punitorios, gastos o cuotas
  anuladas deja de ser capital, y en algunos casos da importes que no existen (ver verificación).
- **El dato pedido puede no existir en el sistema** (reclamo 2): "saldo a pagar" no es una columna del
  SP; la arma o renombra el panel web. No se pudo verificar cuál es.
- **El cliente atribuye todo a un mismo ticket**: son dos problemas con causas distintas.
- **El mismo síntoma tiene dos causas** (reclamo 1): una es un bug y la otra es un dato legítimo.

## Verificación en el sistema

Base `tepic` (copia local 13/10/2026), solo lectura.

**Reclamo 1 — parcela/manzana.** En el SP, por cada crédito se reinician `PARCELA`, `PROPUESTA` y
`ZONA_COMER`, pero **no** `MANZANA`, `ESTADO_PARCELA`, `TIPO_PROPUESTA`, `FECHA_PROPUESTA` ni
`COD_PARCELA`. Cuando el crédito no tiene propuesta, esas variables arrastran el valor del crédito
anterior. Con `CONSULTA_DEUDA_CREDITOS_HIST('13/10/2026','13/10/2026',0)`:

- **9 créditos sin propuesta muestran manzana y estado de parcela ajenos** (parcela vacía): p. ej.
  147273 "SERVICIO SEPELIO NRO REG 20515" (Plenitud Previsora) con manzana GALILEA, 148267 "SERVICIO
  SEPELIO NRO REG 20685" con manzana CAOBA, y 6 "CARGOS A CONTRATO". **Es un bug** y encaja con el
  reclamo (venta de servicio funerario con manzana).
- **20 créditos "Servicios Funerarios" con propuesta muestran una parcela real de esa propuesta**:
  cremaciones, urnas, féretros, salas y construcción de criptas asociadas a una parcela (p. ej. 12785
  "SERVICIO DE CREMACION" → MODULO VII-D-002; 118762 "SERVICIO SALA FRESNOS GARDENIA" → CIPRES-L-53).
  **No es un bug**: la propuesta tiene esa parcela cargada (servicio para un lote ya existente). Si
  deben verse o no es decisión del cliente.

Sin la captura no se sabe cuál de los dos casos es el del ejemplo.

**Reclamo 2 — capital a vencer.** Fórmula actual: suma de `CAPITAL` de cuotas no anuladas, con
vencimiento posterior a la fecha histórica e impagas a esa fecha. En Tepic `INTERES_A_VENCER` es 0 en
todos los créditos, así que capital a vencer = importe a vencer. Suponiendo saldo a pagar =
`IMPORTE_ORIGINAL − TOTAL_PAGADO` y total vencido = `TOTAL`:

- Con fecha hasta = fecha histórica y sin punitorios, la resta de la contadora **coincide en 6.390 de
  6.544 créditos (97,6 %)**.
- Los que no coinciden son créditos cuyo importe original ≠ suma de cuotas vigentes (refinanciados,
  cuotas anuladas, descuentos). Ej.: 127880 "CRIPTA T4", original 94.496, cuotas vigentes 40.261,50:
  capital a vencer correcto 28.835,05; la resta daría 83.069,55, que no se le puede cobrar a nadie.
- Con fecha hasta 01/12/2026, fecha histórica 13/10/2026 y punitorios, coincide en solo **1.242 de
  6.544**: el "total vencido" usa la fecha hasta (y suma punitorios) mientras el capital a vencer usa
  la fecha histórica, así que las cuotas entre ambas fechas quedan en los dos lados.

Sin verificar: qué columna es "saldo a pagar" en el panel web (no figura en el catálogo; el SP no tiene
dependientes en la base) y con qué parámetros lo corrió la contadora.

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| **R1-A (recomendada): reiniciar por crédito todas las variables de propuesta/parcela en el SP** | Los 9 créditos sin propuesta dejan de mostrar manzana/estado ajenos | Bajo; corrección pura | Todos los clientes que usan el SP (cubo Delphi y panel web) |
| R1-B: además ocultar parcela/manzana según tipo de contrato | Lo pedido literal para los 20 servicios ligados a una parcela | Se pierde el dato de para qué lote es el servicio; regla por tipo de contrato frágil | Todos los usuarios del cubo/panel |
| R2 tal cual: capital a vencer = saldo a pagar − total vencido | Que la resta cuadre siempre en pantalla | Mezcla punitorios y gastos en un campo de "capital"; en créditos refinanciados da importes falsos | Contabilidad y cualquiera que use el campo |
| **R2 sin desarrollo (recomendada para empezar)**: explicar la fórmula y pedir el caso concreto; usar fecha hasta = fecha histórica y sin punitorios para cuadrar | Que la contadora vea que ya cuadra en el 97,6 % | Ninguno | — |
| R2 orientada a la necesidad: si lo que necesita es conciliar, corregir el "saldo a pagar" del panel para que use las cuotas vigentes (no el importe original) y alinear fechas | Que saldo = vencido + a vencer también en refinanciados | Hay que ubicar el panel web y ver quién más lo usa | Usuarios del panel web |

## Mensaje al cliente

> Hola Mireya, gracias por los detalles. Revisamos los dos puntos del ticket por separado:
>
> **1. Parcela y manzana en créditos que no son de nichos ni terrenos.** Encontramos un error: en
> algunos créditos que no tienen una propuesta asociada (por ejemplo, servicios de sepelio y cargos a
> contrato), el reporte mostraba la manzana de otro crédito. Lo vamos a corregir.
> Además hay otro caso que no es un error: servicios (cremación, urna, féretro, sala, construcción de
> cripta) que se vendieron sobre una propuesta que tiene un lote asignado. Ahí la parcela que se ve es la
> del lote para el que se contrató el servicio.
> - ¿Nos pueden pasar el número de crédito o el cliente de la imagen que adjuntaron, para confirmar en
>   cuál de los dos casos está?
> - En el segundo caso, ¿prefieren seguir viendo el lote asociado al servicio o que no aparezca?
>
> **2. Capital a vencer.** Entendemos que la contadora necesita que en el reporte se cumpla que el saldo
> es igual a lo vencido más lo que está por vencer. Hoy el capital a vencer es el capital de las cuotas
> que vencen después de la fecha histórica y que no estaban pagadas a esa fecha. Al comparar con la
> resta que propone, coincide en casi todos los créditos cuando la "fecha hasta" y la "fecha histórica"
> son la misma y no se calculan punitorios. Las diferencias aparecen cuando el total vencido incluye
> punitorios o cuotas de otro período, o en créditos refinanciados o con cuotas anuladas. En esos casos,
> cambiar la fórmula haría que el capital a vencer muestre montos que no corresponden a capital.
> - ¿Nos pueden indicar un crédito donde vean la diferencia y con qué fechas y opción de punitorios
>   corrieron el reporte?
> - ¿El objetivo es conciliar el saldo de la cartera con contabilidad a una fecha?

## Pendiente

- Cliente: número de crédito de la captura (R1), si quiere ver el lote en servicios con propuesta
  (R1-B), un crédito de ejemplo con los parámetros usados y el objetivo de la contadora (R2).
- Desarrollador: R1-A se puede proponer ya como bug (`jkmate-propose`), independiente de la respuesta.
- Desarrollador: ubicar el panel web "Deuda Créditos Histórico" y qué calcula como "saldo a pagar".

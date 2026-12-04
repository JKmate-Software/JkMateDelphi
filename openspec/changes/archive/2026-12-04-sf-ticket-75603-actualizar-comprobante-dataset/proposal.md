**Ticket JKmate:** #75603 -- FACTURACION (Desktop no actualiza la factura despues de facturar en web)

# Proposal

## Why

En Agrupación Consorcio Los Apóstoles, con "Imputación y facturación de cuotas" abierto en escritorio,
si se factura en JK3 web con el mismo talonario, el número que muestra el formulario queda viejo y
sale "comprobante ya emitido". La salida prevista es el botón de actualizar el número (al lado del
combo Talonario), pero a veces falla con *"El Dataset CONS ya esta abierto"* y desde ese momento no
vuelve a funcionar hasta cerrar el formulario: el usuario queda sin forma de tomar el próximo número.

La causa del segundo error está en `TFormFacturacionMostrador.BitBtn4Click`: abre el dataset con
nombre fijo `'CONS'` y lo libera sin `try/finally`; si algo falla entre la apertura y el `Free`
(asignar el número al frame, o el `UPDATE NUMEROS_EMITIR` bloqueado por una transacción de JK3), el
dataset queda registrado con ese nombre y cada click posterior da el error.

## What Changes

- `BitBtn4Click` abre la consulta de `PROC_GET_PROX_NRO_COMPROB_REAL2` con `DB.AbrirUnico` (nombre
  único por apertura) en vez de `DB.Abrir('CONS', ...)`.
- El uso del dataset queda dentro de `try/finally` con su `Free`, para que siempre se libere aunque
  falle la asignación del número o el `UPDATE`.
- Se mantiene igual el `UPDATE NUMEROS_EMITIR` para talonarios sin numeración automática, y el resto
  del comportamiento del botón (cuándo actúa, qué número asigna).

Fuera de alcance:

- Recalcular el número automáticamente al marcar cuotas o al grabar (el usuario sigue teniendo que
  presionar el botón cuando otro puesto o JK3 consumió el número).
- Cambios en el frame `TFrameNumeroComprobante` (`VCSN/frames/FNumeroComprobante.pas`) y en el
  control de existencia de `FrameExit`.
- Cambios en `PROC_GET_PROX_NRO_COMPROB_REAL2` o en la numeración de JK3 web.

## Capabilities

### New Capabilities

- `facturacion-mostrador-numero-comprobante`: obtención y actualización del número de comprobante a
  emitir en los formularios de facturación de mostrador (`TFormFacturacionMostrador` y derivados).

### Modified Capabilities

(ninguna)

## Impact

**Unidades a modificar:**

- `VCSN/moduloventas/UFacturacionMostrador.pas`, clase `TFormFacturacionMostrador`, método
  `BitBtn4Click`. En solo lectura al proponer: verificar al aplicar y, si sigue así, pedir el Check
  Out en JEDI VCS. El `.dfm` no cambia.

**Módulos:** `VCSN/moduloventas`. No toca el core compartido de `VCSN/` raíz. La unidad está en los
proyectos `ventas` (`UsesModuloVentas.pas`) y `serviciossociales` (`UsesModuloServiciosSociales.pas`).

**Variante:** todos los clientes; el método no está bajo `{$IFDEF}`.

**Objetos de BD:** ninguno nuevo ni modificado. Se sigue llamando a `PROC_GET_PROX_NRO_COMPROB_REAL2`
y actualizando `NUMEROS_EMITIR` igual que hoy.

**Consumidores (unidad Delphi compartida):**

- `TFormFacturacionFondos` (`VCSN/moduloventas/UFacturacionFondos.pas`, "Imputación y facturación de
  cuotas") -- riesgo BAJO: hereda el botón sin redefinir `BitBtn4Click`; es el formulario del ticket.
- `TFormFacturacionPagosCuenta` (`VCSN/moduloventas/UFacturacionPagosCuenta.pas`) -- riesgo BAJO:
  hereda el botón sin redefinir `BitBtn4Click`.
- El propio `TFormFacturacionMostrador` -- riesgo BAJO: el camino sin errores no cambia; solo cambia
  el nombre interno del dataset y su liberación ante una excepción.
- BD y JK3 web: sin impacto (no se modifica ningún objeto de base).

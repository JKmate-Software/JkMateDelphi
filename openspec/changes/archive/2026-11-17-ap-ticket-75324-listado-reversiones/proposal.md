**Tarea JKmate:** #6823 -- Listado de reversiones de fondos: comprobante revertido vs. comprobante de reversión (Tepic)
**Ticket JKmate:** #75324 -- Listado de reversiones

# Proposal

## Why

Desarrollo Urbano de Tepic necesita controlar las reversiones de movimientos de fondos de un período: qué comprobante se revirtió, con qué comprobante de reversión, a qué cliente correspondía, por cuánto, con qué forma de pago y qué usuario lo hizo. Hoy el vínculo existe en la base (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO`), pero ningún listado muestra el par: Listados > Comprobantes solo marca "REV" en el comprobante revertido. En la copia de Tepic hay 1071 reversiones en 2026.

## What Changes

- Listado nuevo **Listados > Comprobantes > Reversiones de fondos** en el módulo Fondos, con filtros por período, usuario que hizo la reversión y tipo de comprobante del movimiento revertido.
- Una fila por reversión con: número y fecha del comprobante de reversión, número y fecha del comprobante revertido, tipo de comprobante revertido, cliente o proveedor, importe, formas de pago concatenadas y usuario que hizo la reversión.
- Salida en grilla (exportable) y en reporte impreso con el encabezado corporativo.
- Decisiones de alcance confirmadas con el desarrollador:
  - Incluye **todas** las reversiones de fondos (cobros, pagos, transferencias, depósitos, movimientos varios), no solo cobros.
  - El período filtra por la **fecha contable de la reversión** (`FECHA` del movimiento de reversión), aunque al revertir se haya elegido conservar la fecha original.
  - El usuario es **quien hizo la reversión** (`COD_USUARIO_CREO` del movimiento de reversión), no el usuario de caja.
  - Si el movimiento revertido tiene varias formas de pago, van **concatenadas en una sola columna**.
- No cambia el proceso de reversión ni Listados > Comprobantes.

## Capabilities

### New Capabilities

- `fondos-listado-reversiones`: listado de las reversiones de movimientos de fondos que muestra cada comprobante revertido junto a su comprobante de reversión, con filtros y columnas de control.

### Modified Capabilities

(ninguna)

## Impact

**Unidades Delphi**

| Unidad | Acción | Clase | Tipo |
|---|---|---|---|
| `VCSN/modulofondos/FichaConfiguracionListados_Reversiones.pas` / `.dfm` | Crear | `TFormConfiguracionListados_Reversiones` (hereda de `TFormConfiguracionListados`) | Proceso / Listado |
| `VCSN/modulofondos/ReportReversionesFondos.pas` / `.dfm` | Crear | `TQRReversionesFondos` (hereda de `TQRFormatoGeneral`) | Reporte |
| `VCSN/modulofondos/UsesModuloFondos.pas` | Modificar: agregar las dos unidades nuevas | - | - |

- `UsesModuloFondos.pas` no estaba en solo lectura al proponer (verificar al aplicar; si cambió, pedir el Check Out en JEDI VCS).
- La clase base `TFormConfiguracionListados` (`VCSN/modulofondos/FichaConfiguracionListados.pas`) se hereda y **no se modifica**.

**Módulos**: solo `VCSN/modulofondos` (ejecutable ModuloFondos). No toca el core compartido.

**Variante**: código común a todos los clientes, sin `{$IFDEF}` propio. Se compila y prueba con el cliente `tepic`.

**Base de datos**: sin objetos nuevos ni modificados. El listado solo lee `MOVIMIENTOS_FONDOS`, `DET_MOVIMIENTOS_FONDOS`, `CUENTAS_FONDOS`, `TIPOS_COMPROBANTES` (vía `TIPOS_COMP_USUARIOS_ASIG`), `CLIENTES`, `PROVEEDORES` y `USUARIOS`.

**Permisos**: el proceso nuevo se da de alta solo en `PROCESOS_SISTEMAS` la primera vez que el administrador abre el módulo compilado. Después hay que asignarlo a los perfiles que corresponda.

**Consumidores**: no se modifica ningún objeto existente, así que no hay consumidores en riesgo.

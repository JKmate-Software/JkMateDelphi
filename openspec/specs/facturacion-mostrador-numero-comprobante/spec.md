# facturacion-mostrador-numero-comprobante Specification

## Purpose

Define cómo los formularios de facturación de mostrador obtienen y actualizan, a pedido del usuario,
el número de comprobante a emitir para el talonario elegido.

## Requirements

### Requirement: Actualizar el número de comprobante a pedido

Al presionar el botón de actualizar número junto al combo Talonario, con un talonario elegido, el
formulario SHALL mostrar el próximo número libre del talonario según la base en ese momento,
incluidos los números consumidos por otros puestos o por JK3 web desde que se abrió el formulario.

#### Scenario: Número consumido por JK3 web

- **GIVEN** el formulario abierto con el talonario T y el número N mostrado
- **WHEN** se emite en JK3 web un comprobante N con el talonario T y luego el usuario presiona el
  botón de actualizar número
- **THEN** el formulario muestra el número N+1 (o el próximo libre) y permite facturar sin el error de
  comprobante ya emitido

#### Scenario: Talonario sin numeración automática

- **GIVEN** un talonario sin numeración automática
- **WHEN** el usuario presiona el botón de actualizar número
- **THEN** el formulario muestra el próximo número libre y `NUMEROS_EMITIR.NUMERO_EMITIR` de ese
  talonario queda actualizado a ese número, igual que antes del cambio

#### Scenario: Sin talonario elegido

- **WHEN** el usuario presiona el botón sin un talonario elegido
- **THEN** el formulario no cambia el número ni muestra error

### Requirement: Botón de actualizar número reutilizable después de un error

Si una actualización del número falla, el botón SHALL seguir funcionando en los siguientes intentos
dentro de la misma sesión del formulario; un fallo no MUST dejar al formulario en un estado que
produzca "El Dataset ... ya esta abierto".

#### Scenario: Reintento después de un fallo

- **GIVEN** que una actualización del número falló (por ejemplo, por un bloqueo de `NUMEROS_EMITIR`
  mientras JK3 web emite con el mismo talonario)
- **WHEN** el usuario vuelve a presionar el botón de actualizar número
- **THEN** no aparece el error "El Dataset CONS ya esta abierto" y el formulario obtiene el próximo
  número, o muestra el error real de la base si persiste

#### Scenario: Varios clicks seguidos

- **WHEN** el usuario presiona el botón varias veces seguidas sin errores
- **THEN** cada click muestra el próximo número libre sin errores

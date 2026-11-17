# fondos-listado-reversiones Specification

## Purpose

Permite controlar las reversiones de movimientos de fondos de un período, mostrando cada comprobante revertido junto al comprobante de reversión que lo anuló, con cliente, importe, forma de pago y usuario.

## Requirements

### Requirement: Una fila por reversión con su comprobante revertido
El listado SHALL mostrar una fila por cada movimiento de fondos de reversión, junto al movimiento que revirtió. Incluye las reversiones de cualquier tipo de movimiento (cobros, pagos, transferencias, depósitos, movimientos varios), hechas desde cualquiera de los procesos de reversión de fondos.

#### Scenario: Recibo de cobro revertido
- **WHEN** un recibo de cobro fue revertido y el usuario lista el período que contiene la fecha de la reversión
- **THEN** aparece una fila con el número y la fecha del comprobante de reversión, y el número y la fecha de emisión del recibo revertido

#### Scenario: Movimiento sin cliente revertido
- **WHEN** una transferencia o un depósito fue revertido en el período
- **THEN** aparece en el listado con la columna de cliente vacía

#### Scenario: Movimiento no revertido
- **WHEN** un movimiento de fondos no fue revertido
- **THEN** no aparece en el listado

### Requirement: Columnas del listado
Cada fila SHALL mostrar: número y fecha del comprobante de reversión, número y fecha de emisión del comprobante revertido, tipo de comprobante revertido, cliente o proveedor del movimiento revertido, importe del movimiento revertido, formas de pago y usuario que hizo la reversión.

#### Scenario: Pago a proveedor revertido
- **WHEN** se lista la reversión de un pago a proveedor
- **THEN** la columna de cliente o proveedor muestra la razón social del proveedor

#### Scenario: Importe
- **WHEN** se lista una reversión
- **THEN** el importe es el total del movimiento revertido

### Requirement: Formas de pago concatenadas
La columna de formas de pago SHALL mostrar las cuentas de fondos (caja, banco, valores, medios electrónicos) que movió el comprobante revertido, con su importe, concatenadas en una sola columna. No SHALL incluir las cuentas de contrapartida (clientes, proveedores, anticipos, sueldos).

#### Scenario: Recibo con una forma de pago
- **WHEN** el recibo revertido se cobró en efectivo
- **THEN** la columna muestra solo la cuenta de efectivo con su importe, y no la cuenta de clientes

#### Scenario: Recibo con varias formas de pago
- **WHEN** el recibo revertido se cobró parte en efectivo y parte con tarjeta de débito
- **THEN** la columna muestra ambas cuentas con su importe en la misma fila, y el listado sigue teniendo una sola fila para esa reversión

#### Scenario: Cuenta que aparece varias veces en el movimiento
- **WHEN** el movimiento revertido es una transferencia en la que la misma cuenta bancaria aparece en varias líneas, al debe y al haber
- **THEN** la cuenta aparece una sola vez en la columna, con el importe movido

#### Scenario: Pago a proveedor
- **WHEN** el movimiento revertido es un pago a proveedor con una cuenta bancaria
- **THEN** la columna muestra la cuenta bancaria y no la cuenta del proveedor

### Requirement: Filtro por período de la reversión
El listado SHALL filtrar por un rango de fechas aplicado a la fecha contable del comprobante de reversión.

#### Scenario: Reversión guardada con la fecha original
- **WHEN** una reversión hecha hoy se guardó con la fecha del recibo original del mes anterior, y el usuario lista el mes anterior
- **THEN** la reversión aparece en ese listado

#### Scenario: Fuera del período
- **WHEN** la fecha del comprobante de reversión está fuera del rango elegido
- **THEN** la reversión no aparece

### Requirement: Filtro por usuario que hizo la reversión
El listado SHALL permitir filtrar por uno o varios usuarios, comparando con el usuario que hizo la reversión, no con el usuario de caja ni con quien emitió el comprobante revertido. Sin usuarios elegidos, SHALL incluir todos.

#### Scenario: Filtro por un usuario
- **WHEN** el usuario A revirtió un recibo que había emitido el usuario B, y se filtra por el usuario A
- **THEN** la reversión aparece y la columna de usuario muestra al usuario A

#### Scenario: Filtro por el emisor del original
- **WHEN** se filtra solo por el usuario B del caso anterior
- **THEN** esa reversión no aparece

### Requirement: Filtro por tipo de comprobante revertido
El listado SHALL permitir filtrar por uno o varios tipos de comprobante del movimiento revertido. Sin tipos elegidos, SHALL incluir todos los tipos que el usuario tiene habilitados.

#### Scenario: Solo recibos de cobro
- **WHEN** se eligen solo tipos de comprobante de recibo de cobro
- **THEN** se listan solo las reversiones de esos recibos

#### Scenario: Tipo no habilitado para el usuario
- **WHEN** el usuario que consulta no tiene habilitado un tipo de comprobante
- **THEN** las reversiones de comprobantes de ese tipo no aparecen

### Requirement: Salida en grilla e impresión
El listado SHALL poder verse en una grilla exportable y en un reporte impreso con el encabezado de la empresa, ambos con las mismas filas y columnas para los mismos filtros.

#### Scenario: Grilla y reporte coinciden
- **WHEN** el usuario genera la grilla y después el reporte con los mismos filtros
- **THEN** ambos muestran las mismas reversiones con los mismos importes

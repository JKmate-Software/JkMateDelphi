# balanza-comprobacion Specification

## Purpose

Define cómo la Balanza de Comprobación fiscal reparte, por cuenta, el saldo inicial, los movimientos
del período y el saldo final, incluido el tratamiento del asiento de apertura del ejercicio.

## Requirements

### Requirement: Apertura como saldo inicial al empezar en el inicio del ejercicio
Cuando la fecha desde del rango es la primera fecha del ejercicio, la Balanza de Comprobación SHALL
mostrar el asiento de apertura del ejercicio en las columnas de saldo inicial (S Ini D / S Ini H),
con las sumas de debe y haber de la apertura sin netear, y SHALL NOT sumarlo en las columnas Debe /
Haber del período.

#### Scenario: Cuenta con apertura y movimientos en el período
- **WHEN** se emite la balanza del ejercicio 2026 con rango 01/01/2026 - 31/01/2026 y la cuenta tiene
  asiento de apertura al 01/01/2026 por Debe 165.980.255,85 y movimientos de enero por Debe
  297.416.933,83 y Haber 403.700.213,00
- **THEN** la fila de la cuenta muestra S Ini D 165.980.255,85, Debe 297.416.933,83, Haber
  403.700.213,00 y Saldo D 59.696.976,68

#### Scenario: Cuenta con apertura y sin movimientos en el período
- **WHEN** se emite la balanza con fecha desde igual a la primera fecha del ejercicio y la cuenta
  solo tiene el asiento de apertura
- **THEN** la fila muestra el importe de la apertura en S Ini D / S Ini H, Debe y Haber en cero, y el
  saldo final igual al de la apertura

#### Scenario: Apertura con debe y haber en la misma cuenta
- **WHEN** el asiento de apertura tiene importes al debe y al haber para la misma cuenta
- **THEN** S Ini D muestra la suma del debe y S Ini H la suma del haber de la apertura, sin netear, y
  el saldo final es el neto

### Requirement: Saldo inicial con fecha desde posterior al inicio del ejercicio
Cuando la fecha desde es posterior a la primera fecha del ejercicio, la Balanza de Comprobación SHALL
mostrar como saldo inicial el neto de la apertura más los movimientos desde el inicio del ejercicio
hasta el día anterior a la fecha desde, y en Debe / Haber solo los movimientos del rango.

#### Scenario: Rango que empieza después del 01/01
- **WHEN** se emite la balanza del ejercicio 2026 con rango 01/02/2026 - 28/02/2026
- **THEN** S Ini D / S Ini H muestran el neto de la apertura más los movimientos de enero, y Debe /
  Haber solo los movimientos de febrero

### Requirement: Saldo final independiente del reparto
El saldo final de cada cuenta (Saldo D / Saldo H) y los totales del reporte SHALL ser el neto de
saldo inicial más debe menos haber, y SHALL NOT variar por cómo se reparte la apertura entre saldo
inicial y movimientos.

#### Scenario: Mismo saldo final antes y después de la corrección
- **WHEN** se emite la balanza con fecha desde igual a la primera fecha del ejercicio
- **THEN** el Saldo D / Saldo H de cada cuenta y los totales de saldo son los mismos que mostraba el
  reporte antes del cambio

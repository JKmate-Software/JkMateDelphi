# cubo-estados-parcelas Specification

## Purpose
Que el Cubo Estados Parcelas muestre, para cada parcela del parque, su propuesta activa, el titular
con sus datos de contacto y la deuda real de cuotas periódicas y de créditos de esa propuesta.

## Requirements

### Requirement: Una fila por parcela con datos propios
El cubo SHALL mostrar una fila por cada parcela, tenga o no propuesta activa o cuota periódica, y
cada columna SHALL corresponder a esa parcela: si la parcela no tiene propuesta, deuda, teléfono,
domicilio, categoría, tipo de contrato o vencimiento, la columna SHALL quedar vacía o en cero, nunca
con el valor de otra parcela.

#### Scenario: Parcela sin propuesta después de una parcela con deuda
- **WHEN** en el cubo aparece una parcela sin propuesta activa a continuación de otra con deuda y teléfono
- **THEN** la parcela sin propuesta muestra deuda 0, cuotas adeudadas 0, teléfono, celular, DNI, domicilio y cobrador vacíos y "No Vence"

#### Scenario: Parcela al día
- **WHEN** la propuesta de la parcela no tiene cuotas vencidas sin pagar
- **THEN** muestra deuda de cuota periódica 0 y deuda de crédito 0, aunque la parcela anterior tenga deuda

### Requirement: Deuda de todos los créditos y configuraciones de la propuesta
La deuda de crédito SHALL ser la suma de lo que devuelve el cálculo de reclamos de créditos para
todos los créditos de la propuesta, y la deuda de cuota periódica SHALL sumar las cuotas vencidas
sin pagar de todas sus configuraciones.

#### Scenario: Propuesta con dos créditos
- **WHEN** la propuesta tiene dos créditos con 2 y 3 cuotas vencidas sin pagar
- **THEN** la deuda de crédito es la suma de las 5 cuotas y las cuotas adeudadas de crédito son 5

#### Scenario: Propuesta con dos configuraciones de cuota periódica
- **WHEN** la propuesta tiene dos configuraciones con cuotas vencidas sin pagar
- **THEN** la deuda y las cuotas adeudadas de cuota periódica suman las de ambas

### Requirement: Dimensiones nuevas
El cubo SHALL ofrecer como dimensiones el teléfono celular y el DNI del primer titular, el estado de
deuda de los créditos de la propuesta, la cantidad de cuotas adeudadas de cuotas periódicas y de
créditos, y el cobrador de los créditos: el asignado al medio de cobro o, si no tiene, el de la zona de cobranza del medio de cobro. Si la propuesta tiene varios
créditos con distinto estado o cobrador, SHALL mostrarlos todos, separados por coma.

#### Scenario: Dimensiones disponibles sin actualizar el ejecutable
- **WHEN** se aplican los scripts en la base y se abre el cubo con el ejecutable actual
- **THEN** las 6 dimensiones nuevas aparecen disponibles para arrastrar a filas o columnas

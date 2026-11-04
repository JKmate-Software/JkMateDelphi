# Spec Delta

## Purpose

Define cómo se tiene que comportar la capa de acceso a datos del ERP Delphi sobre Firebird 5 para que
los formularios escritos para la versión IBX sigan funcionando sin cambios: parámetros, maestro-detalle,
grabación con SQL de actualización y tablas temporales.

## ADDED Requirements

### Requirement: Asignación de parámetros sin conflicto de tipo
La capa de datos SHALL aceptar que el valor de un parámetro se asigne con cualquier tipo de dato
compatible (texto, entero, fecha, fecha y hora, booleano, nulo) y reabrir la consulta sin error de cambio
de tipo, convirtiendo el valor al tipo que el parámetro ya tiene.

#### Scenario: Fecha asignada a un parámetro de fecha de un procedimiento seleccionable
- **WHEN** la Consulta general por cliente asigna la fecha `HASTA` a la consulta de créditos y la reabre al cambiar de cliente
- **THEN** la grilla de mantenimientos, afiliaciones y créditos se carga sin el error "Param [HASTA] type changed"

#### Scenario: Texto asignado a un parámetro entero
- **WHEN** la búsqueda por propuesta asigna el legajo escrito por el usuario (texto) al parámetro `LEGAJO`, que en la tabla es entero
- **THEN** la consulta se abre y trae la propuesta, sin el error "Param [LEGAJO] type changed"

#### Scenario: Booleano asignado a un parámetro SMALLINT
- **WHEN** un formulario asigna verdadero o falso a un parámetro de entrada `SMALLINT` de un procedimiento
- **THEN** el procedimiento recibe 1 o 0 y la consulta se abre sin error

#### Scenario: Parámetro en nulo
- **WHEN** un formulario asigna nulo a un parámetro que antes tuvo valor y reabre la consulta
- **THEN** la consulta se abre con el parámetro en nulo, sin error de tipo desconocido

### Requirement: Lectura de parámetros booleanos
La capa de datos SHALL devolver como booleano el valor de un parámetro entero o `SMALLINT`:
verdadero si vale 1 y falso en cualquier otro caso.

#### Scenario: Leer un parámetro booleano
- **WHEN** un formulario lee como booleano un parámetro que vale 1
- **THEN** obtiene verdadero, sin error de conversión

### Requirement: Maestro-detalle con tablas y consultas
La capa de datos SHALL permitir enlazar un dataset hijo a un padre cuando cualquiera de los dos es una
tabla o una consulta, y SHALL rechazar el enlace solo si alguno es un procedimiento ejecutable.

#### Scenario: Consulta hija de una tabla
- **WHEN** se abre un ABM cuyo detalle es una consulta enlazada al registro de la tabla principal (por ejemplo la ficha de contactos)
- **THEN** el formulario abre sin el error "El Dataset no puede estar enlazado a un padre" y el detalle muestra los registros del maestro actual

#### Scenario: Consulta hija de una consulta
- **WHEN** un formulario enlaza una consulta a otra consulta por campos comunes
- **THEN** al moverse en la consulta padre, la hija se reabre con los registros que corresponden

#### Scenario: Procedimiento como padre o hijo
- **WHEN** un formulario intenta enlazar un procedimiento ejecutable como padre o como hijo
- **THEN** la capa de datos rechaza el enlace con el mensaje "El Dataset ... no puede estar enlazado a un padre"

### Requirement: Detalle con maestro vacío
Cuando el padre no tiene registros, la capa de datos SHALL dejar vacíos los datasets hijos sin error.

#### Scenario: Maestro sin registros
- **WHEN** el dataset padre queda vacío (por ejemplo un filtro que no trae nada)
- **THEN** los hijos se reabren vacíos y no aparece ningún error de parámetros

### Requirement: Grabación con el SQL de actualización configurado
Cuando un formulario configura el SQL de alta, modificación o baja de una consulta, la capa de datos
SHALL grabar con ese SQL y conservarlo aunque después se filtre, se ordene o se reabra la consulta.

#### Scenario: Grabar después de filtrar
- **WHEN** un formulario configura el SQL de modificación de una consulta, aplica un filtro y modifica un registro
- **THEN** el cambio se graba en la tabla destino usando el SQL configurado

#### Scenario: Alta con clave autogenerada
- **WHEN** un formulario configura el SQL de alta de una consulta y da de alta un registro sin informar la clave
- **THEN** la clave se autogenera igual que en la versión IBX

### Requirement: Consultas sin SQL de actualización son de solo lectura
La capa de datos SHALL rechazar el alta, la modificación y la baja sobre una consulta que no tiene SQL
de actualización configurado, en lugar de generar uno propio y escribir en la base.

#### Scenario: Intentar modificar una consulta de solo lectura
- **WHEN** un formulario intenta editar un registro de una consulta sin SQL de modificación configurado
- **THEN** la operación se rechaza y la base no cambia

### Requirement: Modificación de la clave de un registro de tabla
Al modificar un registro de una tabla abierta como tabla, la capa de datos SHALL ubicar la fila por los
valores originales de la clave, de modo que se pueda cambiar la clave del registro.

#### Scenario: Cambiar un campo de la clave primaria
- **WHEN** en un ABM de tabla el usuario cambia un campo que forma parte de la clave primaria y guarda
- **THEN** se actualiza la fila original con la clave nueva, sin el error "updated 0 instead of 1 record"

### Requirement: SQL de actualización automático por tabla
Cuando un formulario pide generar automáticamente el SQL de alta, modificación o baja a partir del
nombre de la tabla, la capa de datos SHALL armarlo con las columnas y la clave primaria de esa tabla y
grabar con él.

#### Scenario: Ficha con SQL automático
- **WHEN** en la ficha de servicio de sepelio se agrega, modifica o borra una factura de compra asociada
- **THEN** el cambio queda grabado en `SERVICIO_SEPELIO_FACTCOMP_ASOC`

#### Scenario: Diálogo de modificación de datos de clientes
- **WHEN** en Modificar datos de clientes se agrega o modifica una obra social del cliente
- **THEN** el cambio queda grabado en `CLIENTES_OBRAS_SOCIALES`

### Requirement: Borrado de tablas temporales sin error de ejecución
Cuando la capa de datos borra una tabla temporal (`TMP$...`), SHALL ejecutar la sentencia sin el error
"Cannot open command, which does not return result sets".

#### Scenario: Borrar una temporal
- **WHEN** se pide borrar una tabla temporal y la condición previa de borrado se cumple
- **THEN** la tabla se elimina sin error -308

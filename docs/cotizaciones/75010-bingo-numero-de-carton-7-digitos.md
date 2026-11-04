# Cotización de desarrollo — Número de cartón de 7 dígitos

**Fecha:** 2026-11-02 | **Referencia:** Ticket #75010

## Pedido recibido

> AJUSTE 7 DIGITOS AL NUMERO DE CARTON
> NECESITAMOS AJUSTAR EL SISTEMA PARA USAR 7 DIGITOS COMO IDENTIFICADOR DEL CARTÓN.

## Lo que entendimos

Hoy el número de cartón (billete impreso y código de barras) tiene hasta 6 dígitos y los últimos
sorteos ya llegan a 952.000. Necesitan emitir sorteos nuevos con números del 1.000.001 al 9.999.999.
Los sorteos ya creados conservan sus 6 dígitos y siguen funcionando igual (premios y devoluciones
incluidos).

Hoy la generación de cartones solo cubre números hasta 1.000.000, las pantallas que leen billetes con
pistola y la verificación web rechazarían el código más largo, y el envío a retail recortaría el
número.

## Qué vamos a hacer

1. **Numeración de 7 dígitos**: ampliar el catálogo de números para generar cartones de sorteos nuevos.
2. **Pistola en asignación y devolución**: asignación a agencias, devoluciones (individual y por lote)
y control de devoluciones.
3. **Pistola en pago de premios**: pagos mayores y menores, anulación y consulta de billetes con premio.
4. **Verificación web y auditoría de devoluciones**.
5. **Envío a retail**: código completo de 7 dígitos en los sorteos nuevos.
6. **Pantallas del sorteo**: ajustarlas solo si en las pruebas el número no se ve completo.

Los puntos 2 a 4 aceptan tanto los billetes actuales como los de 7 dígitos.

## Fuera de alcance

* Ajustes en los sistemas de la imprenta y de retail (les informamos el formato nuevo).
* Renumerar sorteos o billetes ya emitidos.
* Cambiar el diseño del billete o del código de barras, salvo el dígito extra.
* Adecuar reportes y listados existentes o crear nuevos (ticket aparte por reporte).
* Procesos que no usen el número de billete como identificador del cartón.

## Estimación de horas

|#|Trabajo|Horas|
|-|-|-|
|1|Numeración de 7 dígitos|4 - 5|
|2|Pistola en asignación y devolución|6 - 8|
|3|Pistola en pago de premios|4 - 6|
|4|Verificación web y auditoría|3 - 4|
|5|Envío a retail|2 - 3|
|6|Pantallas del sorteo (solo si hace falta)|4 - 6|
|—|Revisión de otros procesos que usan el número de billete|3 - 6|
|—|Pruebas internas (sorteo de prueba con 7 dígitos y sorteos actuales)|8 - 10|
|—|Puesta en producción|2|
||**Total estimado**|**36 - 50**|

## Supuestos

* Ampliar el catálogo agrega cerca de 9 millones de números: es una carga única en la puesta en
producción que puede demorar, y la coordinamos para que no coincida con la operación.
* El código de barras mantiene su composición (sorteo + billete) con un dígito más, y la imprenta y
retail lo aceptan.
* Talisman hace las pruebas de aceptación en su entorno de testing; le enviamos los casos a probar.
* Horas sobre la versión instalada hoy; actualizarla se cotiza aparte.

\---

Quedamos a disposición. Con su conformidad, programamos el desarrollo.

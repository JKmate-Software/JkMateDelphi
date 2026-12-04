# Tasks

Sin tasks de BD: el change no crea ni modifica objetos de base.

## 1. Delphi: botón de actualizar número en TFormFacturacionMostrador

- [x] 1.1 En `VCSN/moduloventas/UFacturacionMostrador.pas`, `TFormFacturacionMostrador.BitBtn4Click`: reemplazar `DB.ABRIR('CONS', SQL, TCCONSULTA)` por `DB.AbrirUnico('CONS', SQL, tcConsulta)` y envolver todo el uso de `DSCON` (asignación a `FrameNumero.NumeroComprobante` y el `UPDATE NUMEROS_EMITIR`) en `try ... finally DSCON.Free; end`. Sin otros cambios: el `UPDATE NUMEROS_EMITIR`, la condición `ComboTalonario.KeyValue >= 0` y el `inherited` final quedan como están. Archivo en solo lectura al proponer: verificar al aplicar y, si sigue así, pedir el Check Out en JEDI VCS. Verificar con `verificar-encoding.ps1` que el `.pas` sigue en ANSI + CRLF y con un diff contra el respaldo que solo cambió ese método.
- [x] 1.2 Compilar `ventas` (cliente `los-apostoles`) y verificar RESULTADO: OK. El cliente no está en `clientes` de `delphi-defines.json`: cargar antes sus defines o, si el desarrollador lo indica, compilar con el cliente equivalente que él diga.
- [x] 1.3 Compilar `serviciossociales` (cliente `los-apostoles`) y verificar RESULTADO: OK (mismo aviso de defines que 1.2).

## 2. Verificación funcional manual (desarrollador)

- [x] 2.1 Probar en escritorio "Imputación y facturación de cuotas" (`TFormFacturacionFondos`) contra una base con JK3 web, y dejar constancia del resultado en el change:
  - Caso del ticket: abrir el formulario con un talonario, facturar en JK3 web con ese talonario, volver a escritorio, presionar el botón de actualizar número (junto a Talonario): muestra el próximo número libre y se puede facturar sin "comprobante ya emitido".
  - Presionar el botón varias veces seguidas: no aparece "El Dataset CONS ya esta abierto".
  - Forzar un fallo (por ejemplo, dejar una transacción abierta en JK3 o en isql que bloquee `NUMEROS_EMITIR` del talonario), presionar el botón, liberar el bloqueo y volver a presionar: el segundo intento funciona.
  - Talonario sin numeración automática: después de presionar el botón, `NUMEROS_EMITIR.NUMERO_EMITIR` del talonario queda en el número mostrado (igual que antes).
  - Sin talonario elegido: el botón no hace nada ni da error.
- [x] 2.2 Abrir `TFormFacturacionPagosCuenta` (`UFacturacionPagosCuenta.pas`), presionar el botón de actualizar número y verificar que muestra el próximo número sin errores.

Resultado de la verificación manual (2026-12-04): el desarrollador probó en escritorio y confirmó que funciona.

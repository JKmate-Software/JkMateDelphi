# Tasks

Sin tasks de base de datos: el listado solo lee tablas existentes (ver design.md, Decisión 3).

## 1. Reporte QuickReport

- [x] 1.1 Crear `VCSN/modulofondos/ReportReversionesFondos.pas` / `.dfm` con `TQRReversionesFondos` (hereda de `TQRFormatoGeneral`, A4 horizontal) según `docs/conventions/formularios/tipo-d-reporte.md`. Propiedad `Sql: TSqlString` que se abre en `BeforePrint`. Columnas: `NRO_REVERSION`, `FECHA_REVERSION`, `NRO_REVERTIDO`, `FECHA_REVERTIDO`, `TIPO_REVERTIDO`, `CLIENTE_PROVEEDOR`, `IMPORTE`, `FORMAS_PAGO` (con `AutoStretch`), `USUARIO_REVERSION`, y total de `IMPORTE` en el pie. Crear los archivos ANSI con `editar-ansi.ps1` y verificar con `verificar-encoding.ps1` (DFM en texto, CRLF, acentos de los títulos escapados `#nnn`).

## 2. Ficha del listado

- [x] 2.1 Crear `VCSN/modulofondos/FichaConfiguracionListados_Reversiones.pas` / `.dfm` con `TFormConfiguracionListados_Reversiones` (hereda de `TFormConfiguracionListados`). En `FormCreate`, caption "Listado de Reversiones de Fondos" y ocultar las solapas que no usa (`TabCuentas`, `TabCheques`, `TabTarjetas`, `TabConsultaCaja`, `TabModulo`, `TabClientes`, `TabProveedor`). Deja visibles `TabFechas`, `TabUsuarios` y `TabComprobantes`; en esta última, `GrillaTipoComprobante` comparte solapa con `GrillaTalonarios`, así que se ocultan solo los controles de talonarios. Agrega `TabReversionesGrilla` con `GrillaReversiones` y `BtnGrilla`. Verificar con `verificar-encoding.ps1` y que el DFM herede con `inherited` sin redeclarar lo que no cambia.
- [x] 2.2 Implementar `ArmarSqlReversiones` con la consulta de design.md (Decisión 3) y los filtros de la Decisión 2: `R.FECHA` por `CajaFechaDesde`/`CajaFechaHasta`, `R.COD_USUARIO_CREO` por `GrillaUsuarios`, `O.COD_TIPO_COMPROBANTE` por `GrillaTipoComprobante` y `TIPOS_COMP_USUARIOS_ASIG(_CodUsuario)`. Opciones de `Rg_Ordenar`: fecha de reversión (por defecto), número de reversión, usuario. Verificar copiando el SQL generado (con filtros de un período de octubre 2026) y corriéndolo con `execute-query` en la base `tepic`: tiene que devolver filas.
- [x] 2.3 `BtnGrilla` llena `GrillaReversiones` con `TAdmGrilla` y el SQL de 2.2. `BotonPrevisualizar` crea `TQRReversionesFondos`, le pasa el mismo SQL y `OpcionesFiltro` (`LLenarOpcionesFiltro`) y hace `Preview`. Verificar en el código que las dos salidas usan `ArmarSqlReversiones` y no copias de la consulta.
- [x] 2.4 Registrar en el menú: en la `initialization` de la ficha, `Fabrica.Registrar(TFormConfiguracionListados_Reversiones, 'Reversiones de fondos', K_MENU_LISTADOS, K_MENU_COMPROBANTES)` con `UFabrica` en el `uses` de la implementation. Agregar `FichaConfiguracionListados_Reversiones` y `ReportReversionesFondos` a `VCSN/modulofondos/UsesModuloFondos.pas`, que no estaba en solo lectura al proponer: verificar al aplicar y, si cambió, pedir el Check Out en JEDI VCS. Verificar con grep que las dos unidades quedan en el `uses`.
- [x] 2.5 Revisar los índices de `MOVIMIENTOS_FONDOS` sobre `COD_MOVIMIENTO_REVERTIDO` y `FECHA` (`describe-table` en `tepic`) y medir la consulta de 2.2 con `analyze-query-performance` sobre todo 2026. Si es lenta por falta de índice, no crear nada acá: revisar el change con `jkmate-update` para agregar el script.
- [x] 2.6 Compilar `fondos` (cliente `tepic`) con `compilar-delphi.ps1`: tiene que compilar sin errores.

## 3. Verificación funcional manual (desarrollador)

- [x] 3.1 Con ModuloFondos compilado para Tepic, entrar como administrador una vez (alta en `PROCESOS_SISTEMAS`), asignar el permiso "Reversiones de fondos" al perfil de prueba y abrir Listados > Comprobantes > Reversiones de fondos. Probar:
  - Período de octubre 2026: aparecen los recibos revertidos, con número y fecha de la reversión y del recibo, cliente, importe y forma de pago (p. ej. "EFECTIVO ..." o "Tarjetas Debito ...").
  - Un recibo con varias formas de pago: todas en una sola fila.
  - Una transferencia y un pago a proveedor revertidos: cliente vacío o proveedor, y las cuentas bancarias como forma de pago, sin repetir cuentas.
  - Filtro por un usuario que revirtió recibos de otro: aparecen sus reversiones, y la columna de usuario lo muestra a él.
  - Filtro por tipos de comprobante de recibo: solo reversiones de recibos.
  - Una reversión guardada con la fecha original: aparece en el período de esa fecha, no en el del día en que se revirtió.
  - Grilla y reporte con los mismos filtros: mismas filas y mismo total.
  - Listados > Comprobantes sigue funcionando igual.

## Workflow follow-up

- Avisar al cliente qué probar (los casos de 3.1) y pasar la tarea #6823 a Finaliza desarrollo en el portal.
- Con el OK del cliente, archivar con `jkmate-archive`. Al archivar, Check In de `UsesModuloFondos.pas` y alta en JEDI VCS de las cuatro unidades nuevas.

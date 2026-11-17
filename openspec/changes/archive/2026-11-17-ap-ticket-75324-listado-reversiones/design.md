# Design

## Context

- La reversión la graban `TFormFondosRevertirComprobante` (`VCSN/modulofondos/UFondosRevertirComprobante.pas`) y `TFormFondosRevertirComprobanteyNc` (`UFondosRevertirComprobanteyNC.pas`). Las dos crean un `MOVIMIENTOS_FONDOS` de reversión R y marcan el original O con `O.COD_MOVIMIENTO_REVERTIDO = R.COD_MOVIMIENTO_FONDO` (`UFondosRevertirComprobante.pas:206`).
- R copia `COD_CLIENTE`, `COD_PROVEEDOR` y `TOTAL` de O. Graba `COD_USUARIO` = usuario de caja y `COD_USUARIO_CREO` = operador. `FECHA` es la del día o la de O, según elija el usuario (`UFondosRevertirComprobante.pas:429`).
- Los listados de Fondos heredan de `TFormConfiguracionListados` (`VCSN/modulofondos/FichaConfiguracionListados.pas`, base `TFormBotonera`). Esa clase trae las solapas `TabFechas` (`CajaFechaDesde`/`CajaFechaHasta`), `TabUsuarios` (`GrillaUsuarios` con `SeleccionarUsuarios`, `CheckUsuarioActivo`) y la grilla de tipos de comprobante (`GrillaTipoComprobante`, `CheckTipoComprobante`), además de `BotonPrevisualizar`, `Rg_Ordenar` y `LLenarOpcionesFiltro`. El modelo a seguir es `TFormConfiguracionListados_Comprobantes`: oculta las solapas que no usa, arma sus propios filtros, llena una grilla con `TAdmGrilla` y abre un `TQRFormatoGeneral`.
- Datos verificados en la base `tepic` (copia del 13/10/2026): 1071 reversiones en 2026, todas con `COD_USUARIO_CREO`. En 160 casos `COD_USUARIO_CREO` es distinto de `COD_USUARIO`, y en 510 la `FECHA` de R difiere de su `FECHA_HORA_CARGA`.

## Goals / Non-Goals

**Goals:**
- Un listado de solo lectura que reutilice la ficha base de listados de Fondos sin modificarla.
- Que la grilla y el reporte usen exactamente la misma consulta.

**Non-Goals:**
- Objetos de BD nuevos (SP o vista).
- Mostrar datos del CFDI del comprobante revertido.
- Filtrar por `FECHA_HORA_CARGA`. El desarrollador eligió la fecha contable.

## Decisions

### 1. Ficha que hereda de `TFormConfiguracionListados` + reporte `TQRFormatoGeneral`
- `TFormConfiguracionListados_Reversiones` en `FichaConfiguracionListados_Reversiones.pas`. Usa `TabFechas`, `TabUsuarios` y `TabComprobantes` (donde está `GrillaTipoComprobante`, junto a `GrillaTalonarios`; los controles de talonarios se ocultan). Las demás solapas se ocultan en `FormCreate`, como en Comprobantes.
- Agrega una solapa de grilla `TabReversionesGrilla` con `GrillaReversiones` (`TAdvStringGrid` llenada por `TAdmGrilla`) y un botón `BtnGrilla`.
- `TQRReversionesFondos` en `ReportReversionesFondos.pas`, apaisado (A4 horizontal) por la cantidad de columnas.
- Se registra con `Fabrica.Registrar(TFormConfiguracionListados_Reversiones, 'Reversiones de fondos', K_MENU_LISTADOS, K_MENU_COMPROBANTES)`, al lado de "Comprobantes".
- **Alternativa descartada:** agregar un modo "solo reversiones" a Listados > Comprobantes. Ese listado arma un UNION de ventas, fondos y compras con columnas fijas (y usa `PROC_COMPROBANTES` para la grilla). Meterle el par original/reversión lo deformaría y pondría en riesgo un listado compartido.

### 2. Filtros propios con alias de la consulta nueva
La base arma filtros sobre el alias `MF`, pero acá hay dos movimientos. La ficha arma su propio filtro y no reutiliza el `GenerarFiltro` de Comprobantes:
- Período: `R.FECHA BETWEEN :desde AND :hasta`, con `CajaFechaDesde`/`CajaFechaHasta`. Si una de las dos casillas está destildada, ese extremo queda abierto, igual que en la base.
- Usuarios: `R.COD_USUARIO_CREO IN (...)` con los tildados de `GrillaUsuarios`. Sin tildados, no filtra.
- Tipos de comprobante: `O.COD_TIPO_COMPROBANTE IN (...)` con los tildados de `GrillaTipoComprobante`. Sin tildados, no filtra.
- Los valores son códigos enteros que salen de las grillas y las fechas van con `FormatFechaDb`. Es el mismo patrón que la base, sin texto libre del usuario.

### 3. Una sola función arma el SQL; el reporte recibe el SQL ya armado
`function ArmarSqlReversiones: TSqlString` en la ficha. La grilla abre ese SQL y el reporte lo recibe en una propiedad `Sql` y lo abre en `BeforePrint`. Así no hay dos copias de la consulta que puedan divergir (requisito "Grilla y reporte coinciden").

Consulta (Firebird 3.0). La subconsulta de `FORMAS_PAGO` se probó en `tepic`:

```sql
SELECT
    TRIM(COALESCE(R.NRO_COMPROBANTE, R.NRO_COMPROBANTE_FONDO)) AS NRO_REVERSION,
    CAST(R.FECHA AS DATE) AS FECHA_REVERSION,
    TRIM(COALESCE(O.NRO_COMPROBANTE, O.NRO_COMPROBANTE_FONDO)) AS NRO_REVERTIDO,
    CAST(O.FECHA AS DATE) AS FECHA_REVERTIDO,
    TC.DESCRIPCION AS TIPO_REVERTIDO,
    CAST(COALESCE(CLI.NOMBRE, P.RAZON_SOCIAL, '') AS VARCHAR(100)) AS CLIENTE_PROVEEDOR,
    O.TOTAL AS IMPORTE,
    (SELECT CAST(LIST(F.CUENTA || ' ' || CAST(F.IMPORTE AS NUMERIC(15,2)), ' / ') AS VARCHAR(1000))
       FROM (SELECT TRIM(CF.DESCRIPCION) AS CUENTA, MAXVALUE(SUM(D.DEBE), SUM(D.HABER)) AS IMPORTE
               FROM DET_MOVIMIENTOS_FONDOS D
               INNER JOIN CUENTAS_FONDOS CF ON CF.COD_CUENTA = D.COD_CUENTA
              WHERE D.COD_MOVIMIENTO_FONDO = O.COD_MOVIMIENTO_FONDO
                AND CF.ES_FONDOS = 1
              GROUP BY CF.DESCRIPCION) F) AS FORMAS_PAGO,
    U.ALIAS AS USUARIO_REVERSION
FROM MOVIMIENTOS_FONDOS O
INNER JOIN MOVIMIENTOS_FONDOS R ON R.COD_MOVIMIENTO_FONDO = O.COD_MOVIMIENTO_REVERTIDO
INNER JOIN TIPOS_COMP_USUARIOS_ASIG(<_CodUsuario>) TC ON TC.COD_TIPO_COMPROBANTE = O.COD_TIPO_COMPROBANTE
LEFT JOIN CLIENTES CLI ON CLI.COD_CLIENTE = O.COD_CLIENTE
LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = O.COD_PROVEEDOR
LEFT JOIN USUARIOS U ON U.COD_USUARIO = R.COD_USUARIO_CREO
WHERE 1 = 1 <filtros>
ORDER BY <orden>
```

- Orden (`Rg_Ordenar`): fecha de reversión + número (por defecto), número de reversión, usuario.
- `TIPOS_COMP_USUARIOS_ASIG` es el mismo SP que usa `ReportComprobantes` para respetar los tipos habilitados del usuario.
- Para Firebird 3.0: `LIST` con separador, `CAST` a `NUMERIC(15,2)` y `VARCHAR`. No se usa nada de FB4/5.

### 4. Forma de pago = cuentas del original con `CUENTAS_FONDOS.ES_FONDOS = 1`
Se verificó en `tepic`:
- Las cuentas de medios de pago (`TIPO_CUENTA` Cajas, Bancos, Valores, y Otras con `ES_FONDOS = 1` como transferencias electrónicas) tienen `ES_FONDOS = 1`.
- Las contrapartidas (CLIENTES CONTADO, proveedores, anticipos, sueldos) tienen `ES_FONDOS = 0`.

Se usa ese campo y no el lado del asiento:
- En un cobro la forma de pago está al DEBE.
- En un pago a proveedor está al HABER (39 filas de bancos al HABER en `MOD_COMPRA`).
- **Alternativa descartada:** "cuentas al DEBE", que daría la cuenta del proveedor como forma de pago en los pagos.
- **Una entrada por cuenta**, agrupando las líneas del detalle. El importe de cada cuenta es el mayor entre su total al debe y su total al haber.
  - En una transferencia la misma cuenta puede estar en los dos lados. Por ejemplo, la T-0002-00000618 tiene SANTANDER 33421.19 al debe y al haber, en 6 líneas.
  - Sin agrupar, cada cuenta salía repetida. Neteando debe contra haber, salía 0 y la columna quedaba vacía.
- En un depósito aparecen las cuentas de origen y de destino. Es aceptable, porque es lo que se movió.
- Si el movimiento no tiene cuentas de fondos (p. ej. un traslado de anticipos), la columna queda vacía.
- Resultado verificado en `tepic`:
  - Recibo en efectivo: "EFECTIVO 2953.27".
  - Recibo con tarjeta: "Tarjetas Debito 1000.00".
  - Pago a proveedor: "SANTANDER 23200.00".
  - Transferencia: "BANORTE (Cuenta Cheques) 1661.17 / BBVA BANCOMER 15126.06 / SANTANDER 33421.19".

### 5. Columnas de grilla y reporte
`NRO_REVERSION`, `FECHA_REVERSION`, `NRO_REVERTIDO`, `FECHA_REVERTIDO`, `TIPO_REVERTIDO`, `CLIENTE_PROVEEDOR`, `IMPORTE`, `FORMAS_PAGO`, `USUARIO_REVERSION`.
- El reporte suma `IMPORTE` en el pie.
- En el reporte, `FORMAS_PAGO` usa `AutoStretch` para no cortar varias formas de pago.

## Risks / Trade-offs

- [El período por fecha contable no muestra lo revertido "hoy" cuando se eligió conservar la fecha original (510 de 1071 casos)] -> Es la decisión del desarrollador. Se documenta en la verificación manual para explicárselo al cliente.
- [Reversión de una reversión: hay 17 en 2026 cuyo original es de tipo "Reversión de fondos"] -> Aparecen como una fila más, con el tipo "Reversión de fondos" en la columna de tipo. No se filtran.
- [Rendimiento: el join es por `COD_MOVIMIENTO_REVERTIDO` y el filtro por `R.FECHA`] -> Al aplicar, revisar los índices de `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO` y `FECHA` y medir con `analyze-query-performance` sobre un año de `tepic`. Si hace falta un índice, va como script en `db-scripts/` (con una revisión del change).
- [Un usuario sin tipos de comprobante asignados no ve nada: `TIPOS_COMP_USUARIOS_ASIG(1)` devuelve 0 filas en `tepic`] -> Es el mismo criterio de Listados > Comprobantes. Se prueba con un usuario que tenga tipos asignados.
- [`FORMAS_PAGO` largo en movimientos con muchas cuentas] -> `VARCHAR(1000)` y `AutoStretch` en el reporte.

## Migration Plan

Sin migración de datos. Se distribuye con el ejecutable ModuloFondos. Después de instalarlo, el administrador abre el módulo una vez (alta en `PROCESOS_SISTEMAS`) y asigna el permiso a los perfiles que corresponda.

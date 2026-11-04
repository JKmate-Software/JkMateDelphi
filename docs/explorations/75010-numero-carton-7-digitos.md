# Número de cartón (billete) de 7 dígitos — Talisman — especificación técnica

**Tarea JKmate:** #6565 (análisis) | **Ticket JKmate:** #75010 | **Cliente:** Talisman (`PRJ_TALISMAN`)
**Base analizada:** `talisman` (`10.0.0.21:D:\bases\3\talisman\TALISMAN64.FDB`), último sorteo 2081
**Cotización al cliente:** [`docs/cotizaciones/75010-bingo-numero-de-carton-7-digitos.md`](../cotizaciones/75010-bingo-numero-de-carton-7-digitos.md) (34-38 h)

Documento para el programador Delphi que implemente el cambio. Antes de tocar código, el trabajo se
formaliza como change con `jkmate-propose`: los SQL de este documento son **borradores de referencia**
y se pasan a `db-scripts/<change>/pendientes/`. No se ejecutan sueltos.

## 1. Contexto

- En Talisman, el "número de cartón" del cliente es el **número de billete**. Cada sorteo guarda sus
  cartones en `CARTONES<LPAD(COD_SORTEO,10,'0')>` (por ejemplo `CARTONES0000002081`), con
  `COD_BILLETE` y `CODIGO` = número de billete (hoy de 6 dígitos: 100001..557000 en el sorteo 2081).
- Los sorteos llegan hoy hasta 952.000 (`SORTEOS.NRO_BILLETE_HASTA`). Los sorteos **nuevos** van a
  usar números de 7 dígitos (rango confirmado: 1.000.001 a 9.999.999). Los sorteos
  existentes **no se tocan**.
- Código de barras del billete en Talisman: `NRO_SORTEO (4) + NRO_BILLETE` sin relleno ni dígito
  verificador (lo arma `PROC_EXPORTAR_IMPRENTA`: `'*'||NRO_SORTEO||NRO_BILLETE||'*'`). Hoy son 10
  caracteres y con billetes de 7 dígitos son **11**. Los otros clientes usan 12 (verificador + sorteo
  4 + billete 7): esa rama no se toca.

**Regla del cambio:** en la variante Talisman, toda lectura del código de barras acepta **10 u 11**
caracteres. El sorteo son siempre los primeros 4 y el billete es **el resto**
(`copy(cadena, 5, Length(cadena) - 4)`). Los billetes viejos (10) y los nuevos (11) conviven hasta que
prescriban los sorteos anteriores.

Lo que **no** necesita cambios (verificado): todos los `NRO_BILLETE`/`COD_BILLETE` son `INTEGER`;
`CARTONES*.CODIGO` es `VARCHAR(30)`; `REMISIONES.CODCARTON` es `VARCHAR(50)`; `SEMI_LOTE.NRO_BILLETE`
es `VARCHAR(12)`; los SPs que generan los cartones (`PROC_GENERAR_CARTONES_X_SOR07/08/12/13/15`) copian
`B.COD_BILLETE` al `CODIGO`, así que sale de 7 dígitos solo; el alta de sorteo no tiene tope de rango;
ningún `EditBillete*` de los `.dfm` tiene `MaxLength`.

## 2. Piezas a desarrollar

### Ítem 1 — Catálogo `BILLETES` hasta 9.999.999 (4 h)

Las 4 h incluyen armar los scripts por tramos, medir el tiempo de un tramo y el crecimiento de la
base, y dejar documentada la ventana de carga para producción.

**Problema.** `BILLETES` es un catálogo único (no por sorteo) con 1.000.000 de filas: `COD_BILLETE` =
`NRO_BILLETE` = `CODIGO` = 1..1.000.000, `COD_COMBINATORIA_BILLETE` = 1 y `LETRASB` = dígitos en letras
(`234567` → `dostrescuatrocincoseissiete`). Ningún SP ni formulario vigente lo carga.
`PROC_GENERAR_CARTONES_X_SORxx` hace:

```sql
FROM SEMI_CARTONES_SORTEOS_15_25 S
INNER JOIN BILLETES B ON S.BILLETE = B.NRO_BILLETE AND B.COD_COMBINATORIA_BILLETE = <combinatoria del sorteo>
```

Un billete que no está en el catálogo **no genera cartón y el proceso no da error** (en
`FormCreacionCartonesSorteo` termina con "La Generación se realizó exitosamente").
`PROC_EXPORTAR_IMPRENTA` también toma `LETRASB` de ahí.

**Cambio.** Script de datos (sin DDL) que agrega 1.000.001..9.999.999, es decir, **9 millones de
filas**: el catálogo pasa de 1 a 10 millones. No hay que cambiar ninguna columna: `CODIGO` es
`VARCHAR(20)` y `LETRASB` es `VARCHAR(50)` (el caso más largo de 7 dígitos, siete veces "cuatro",
ocupa 42).

Por el volumen, conviene correrlo **por tramos de 1 millón**, cada uno en su propia transacción y
cambiando `DESDE`/`HASTA` en cada corrida. Así cada tramo es un script de `pendientes/`, o el mismo
script con el límite parametrizado. Una sola transacción de 9 millones de inserts infla la base y el
undo log. Borrador de un tramo:

```sql
-- db-scripts/<change>/pendientes/01-billetes-7-digitos.sql  (BORRADOR)
EXECUTE BLOCK AS
  DECLARE VARIABLE N INTEGER;
  DECLARE VARIABLE S VARCHAR(10);
  DECLARE VARIABLE L VARCHAR(50);
  DECLARE VARIABLE I INTEGER;
BEGIN
  N = 1000001;                -- DESDE del tramo
  WHILE (N <= 1999999) DO     -- HASTA del tramo (último tramo: 9999999)
  BEGIN
    S = CAST(N AS VARCHAR(10));
    L = '';
    I = 1;
    WHILE (I <= CHAR_LENGTH(S)) DO
    BEGIN
      L = L || DECODE(SUBSTRING(S FROM I FOR 1),
             '0','cero','1','uno','2','dos','3','tres','4','cuatro',
             '5','cinco','6','seis','7','siete','8','ocho','9','nueve');
      I = I + 1;
    END
    INSERT INTO BILLETES (COD_BILLETE, CODIGO, COD_COMBINATORIA_BILLETE, NRO_BILLETE, LETRASB)
    VALUES (:N, :S, 1, :N, :L);
    N = N + 1;
  END
END
```

- Antes, confirmar que `SORTEOS.COD_COMBINATORIA_BILLETE` de los sorteos de Talisman es siempre 1
  (en la base lo es para todo el catálogo).
- Rollback: `DELETE FROM BILLETES WHERE NRO_BILLETE BETWEEN 1000001 AND 9999999`, también por
  tramos. Es seguro mientras ningún sorteo use esos números.
- Medir en la base de prueba cuánto tarda un tramo y cuánto crece la base, y con eso estimar la
  carga completa. En producción se corre en una ventana coordinada con Talisman, fuera de la
  operación. Después conviene un backup/restore o un sweep, por los registros que deja la carga
  masiva.
- Prueba: crear un sorteo de prueba con `NRO_BILLETE_DESDE` 1.000.001 y generar los cartones.
  `SELECT COUNT(*), MIN(CODIGO), MAX(CODIGO) FROM CARTONES<sorteo>` tiene que dar la cantidad esperada
  con 7 dígitos.

### Ítem 2 — Lectura con pistola en asignación y devolución (6-8 h)

En todas las unidades, solo la rama `{$IFDEF PRJ_TALISMAN}` (o el código que hoy es exclusivo de
Talisman). La rama de 12/24 de los otros clientes queda igual.

| Unidad (`VCSN/modulobingo/`) | Lugar actual | Cambio |
|---|---|---|
| `uAsignacionBilletesAgencia.pas` | `ObtenerNumeroDeBilleteDesde` (l. ~887, `copy(…,5,6)` Talisman); `ObtenerNumeroDeSorteo` (l. ~903, Talisman `copy(…,1,4)`); `EditBilleteDesde` exit (l. ~936, `length = 10`) y `EditBilleteHasta` exit (l. ~994, `length = 10`) | Condición `Length(...) in [10, 11]`; billete con `copy(c, 5, Length(c) - 4)` |
| `uDevolucionAsignacionBilletesAgencia.pas` | Modo billete (l. ~2310 `length = 10` Talisman; l. ~2363-2366 bloque `IFNDEF`/`= 10`); modo rango hasta (l. ~2529 `length = 10`); `ObtenerNumeroDeBillete` (l. ~2580, Talisman `copy(…,5,6)`) | Ídem |
| `uDevolucionxLote.pas` | Lectura (l. ~1936 `length = 10`); `ObtenerNumeroDeBillete` (l. ~2047, Talisman `copy(…,5,6)`); `ObtenerNumeroDeSorteoDesdeBillete` (l. ~2057) | Ídem. El código completo se guarda en `SEMI_LOTE.NRO_BILLETE` (`VARCHAR(12)`, alcanza) y lo procesa `LIST_GRILLA_DEVOLUCIONES` (ítem 4) |
| `UControlDevolucionAsignacionBilletesAgencia.pas` | `EditBilleteDesdeKeyPress` / `EditBilleteHastaKeyPress` (l. ~258-285): exige `length = 10` y muestra "Billete desde/hasta debe tener 10 numeros" | Aceptar 10 u 11; mensaje "debe tener 10 u 11 números". El código completo va a `PROC_INS_BILLETES_DEV_AUDITADOS` (ítem 4) |

Recomendación de implementación: en cada unidad, una función local (o una constante con los dos
largos) para no repetir `in [10, 11]` en cada evento. No llevarla a `Funciones.pas` ni a
`uLecturaConPistola.pas`: tocar el core obliga a recompilar y probar todos los ejecutables, y este
cambio es solo de Talisman.

Fuera de este ítem (sin rama Talisman, no leen el formato de 10; **verificar con soporte que Talisman
no los usa con pistola** antes de descartarlos): `uAsignacionBilletesJurisdiccion.pas`,
`uRegistrarVentasBilletes.pas`, `VCSN/uLecturaConPistola.pas`.

**Comportamiento previo a revisar (no forma parte del cambio).** En `uAsignacionBilletesAgencia`,
rama Talisman:

- El "hasta" por pistola usa `ObtenerNumeroDeBilleteHasta` = `copy(c,18,7)`, que con un código de 10
  devuelve `''` y daría error en `StrToInt`.
- `ObtenerNumeroPaquete` se aplica al billete ya extraído (`copy(billete,5,6)`), por lo que
  `BilletePerteneceAPaquete` parece fallar salvo con 1 billete por paquete y números chicos.

Probarlo en el estado actual. Si ya falla con 10, no se arregla en este change: se avisa al
desarrollador responsable.

### Ítem 3 — Lectura con pistola en pagos de premios (4 h)

| Unidad (`VCSN/modulobingo/`) | Lugar actual | Cambio |
|---|---|---|
| `FichaABMPagosPremiosMayores.pas` | `EditBillete` exit (l. ~2324, Talisman `length = 10`); `ObtenerNumeroDeBillete` (l. ~2394, Talisman `copy(…,5,6)`) | `in [10, 11]`; `copy(c, 5, Length(c) - 4)` |
| `FichaABMPagosPremiosMenores.pas` | l. ~2509 (`length = 10`); `ObtenerNumeroDeBillete` l. ~2392 | Ídem |
| `FichaABMEliminarPagosPremiosMen.pas` | l. ~2470 (`length = 10`); `ObtenerNumeroDeBillete` l. ~2353 | Ídem |
| `uBilletesConPremios.pas` | `EditBilleteDesde` (l. ~155, `length = 10` sin `IFDEF`); `ObtenerNumeroDeBillete` (l. ~76, `copy(…,5,6)` sin `IFDEF`) | Ídem (la unidad ya es de formato Talisman) |

En los tres `FichaABM*` hay más bloques `{$IFDEF PRJ_TALISMAN}` (l. ~320, 591, 638, 663, 977, 1115,
1400): revisar uno por uno que ninguno asuma 6 dígitos (concatenaciones, `Copy` o `Length`). En el
análisis no apareció ninguno, pero no se recorrieron completos.

### Ítem 4 — SPs de verificación web, auditoría y devolución por lote (3 h)

Son tres `ALTER PROCEDURE` sobre objetos existentes: respaldo del fuente actual en `rollback/`.

| SP | Hoy | Cambio |
|---|---|---|
| `PROC_VERIFICAR_BILLETE_JK3` (lo usa JK3 web) | Entrada `BILLETE VARCHAR(10)`; `IF (CHAR_LENGTH(:BILLETE)<>10)` → "Nro billete incorrecto"; `NRO_BILLETE = SUBSTRING(:billete FROM 5 FOR 6)` | Entrada `VARCHAR(11)` (o 12); aceptar 10 u 11; `SUBSTRING(:BILLETE FROM 5)` |
| `PROC_INS_BILLETES_DEV_AUDITADOS` (lo usa `UControlDevolucion…`) | Entrada `NRO_SORTEO_BILLETE VARCHAR(10)`; `<> 10` → error; `NRO_BILLETE = RIGHT(:…, 6)` | Entrada `VARCHAR(11)`; aceptar 10 u 11; `SUBSTRING(:NRO_SORTEO_BILLETE FROM 5)` |
| `LIST_GRILLA_DEVOLUCIONES` (lo usa `uDevolucionxLote`) | `DECLARE NRO_BILLETE_ASIG VARCHAR(6)`; `SUBSTRING(:NRO_BILLETE FROM 5 FOR 6)` | Variable `VARCHAR(7)` (o `INTEGER`); `SUBSTRING(:NRO_BILLETE FROM 5)` |

- Ensanchar un parámetro de entrada es compatible con los llamadores actuales. No hay dependencias
  en `RDB$DEPENDENCIES`, pero `PROC_VERIFICAR_BILLETE_JK3` lo llama un webservice/formulario de JK3
  web: revisar que su control de entrada (largo máximo, máscara) no limite a 10, con
  `conocimiento-jkmate-mcp` / `asistente-jakemate-local`. Si limita, es un cambio de JK3 aparte (no
  cotizado).
- Mismo borrador de patrón para los tres:

```sql
IF (CHAR_LENGTH(:BILLETE) NOT IN (10, 11)) THEN ...error...
NRO_BILLETE = CAST(SUBSTRING(:BILLETE FROM 5) AS INTEGER);
COD_SORTEO  = CAST(SUBSTRING(:BILLETE FROM 1 FOR 4) AS INTEGER);
```

### Ítem 5 — Envío de cartones a retail (2 h)

`PROC_ENVIO_RETAIL` (lo llaman `uEnvioRetail.pas` y `uEnvioVentasContabilidad.pas`) arma:

```sql
LPAD(:NRO_SORTEO, 4, '0') || LPAD(a.NRO_BILLETE, 6, '0')   -- -> REMISIONES.CODCARTON
```

En Firebird, `LPAD` **trunca** si el valor supera el largo: un billete de 7 dígitos se mandaría
cortado a 6, sin error. Cambio (mantiene los 10 caracteres para los sorteos de 6 dígitos):

```sql
LPAD(:NRO_SORTEO, 4, '0') || IIF(a.NRO_BILLETE > 999999, CAST(a.NRO_BILLETE AS VARCHAR(7)), LPAD(a.NRO_BILLETE, 6, '0'))
```

- `uEnvioRetail.pas` copia `codcarton` tal cual al `REMISIONES` del SQL Server de retail (ADO):
  avisar al proveedor de retail que llegan códigos de 11 caracteres y confirmar el ancho de su
  columna. Ese ajuste queda fuera de alcance.
- `uRecepcionRetail.pas` busca por `codcarton` igual al enviado: no cambia.
- Revisar `PROC_REMISIONES_NO_VENDIDAS` y `LIST_REMISIONES_RETAIL`, que también usan `CODCARTON`
  (en el análisis no se vio que lo recorten).

### Ítem 6 — Posibles ajustes en las pantallas del sorteo (2 h, condicional)

Las pantallas que muestran el número ganador usan `TLabel` con `AutoSize = False`, ancho fijo y
`Alignment = taCenter`: un número que no entra se corta sin dar error. Se toca solo si en la prueba
(o en las pruebas del cliente) un número de 7 dígitos no se ve completo. Para ajustarlas: más ancho
en el `.dfm` o una fuente apenas más chica. No usar `AutoSize`, porque descentra la pizarra.

| Pantalla (`VCSN/modulobingo/`) | Dónde se usa | Hoy | Holgura estimada con 7 dígitos |
|---|---|---|---|
| `dlgMensajeResultadoTalisman` (`labCarton`) | Cartón ganador del bingo (`FichaSorteoBingoTalisman`) | 209 px, fuente 48 negrita | ~187 px: entra justo |
| `dlgMensajeResultadoNumeros10` (`Label0..9`) | Ronda 4, premio de 10 billetes (`FichaSorteoNumeroBilleteTalisman`) | 121 px, fuente 29 | ~113 px: **la más justa** |
| `dlgMensajeResultadoNumerosTal` (`Label0..`) | Ronda 4, premios de muchos billetes | 145-150 px, fuente 29 | Entra |
| `dlgMensajeResultadoNumeros1/2/3/4/5/12/15/25` | Ronda 4, según la cantidad de billetes del premio | Varía (por ejemplo, la de 1: 257 px, fuente 40) | Revisar una por una con un número de 7 dígitos |

Las holguras son una estimación (ancho de dígito de Arial negrita ≈ 0,56 × alto de fuente): lo que
vale es lo que se vea en la pantalla real, a la resolución del proyector o monitor del sorteo. Los
`.dfm` son texto ANSI: si el cambio es solo de `Width`/`Left`/`Font.Height` (ASCII), alcanza con Edit.

**La jugada por número de billete no necesita otros cambios** (verificado en la base `talisman`). Es
la ronda 4: motos, Changan Hunter, DUO del Telebingo y efectivo de 500 mil. Funciona así:

- `PROC_LLENAR_SEMI_CARTONES_VEND` se ejecuta al pasar a "Sorteando" y carga los billetes vendidos.
- `PROC_GEN_SEMI_CARTONES_VEND` elige al azar con `RNG_RAND`.
- La grabación inserta en `CARTONES_PREMIADOS.COD_BILLETE`, con `COD_CARTON` en NULL.

Todo el camino es `INTEGER` y la lista de ganadores (`PROC_NUMEROS_GANADORESXPREMIO`) usa
`LPAD(BILLETE, 20)`. Depende del ítem 1: la consulta que graba cruza con `BILLETES` por `NRO_BILLETE`.
La ronda 6 (premio por terminación, `PROC_GEN_TERMINA_SORT_BILLETE`) compara los últimos N dígitos
(`CORTAR_DER`, como mucho 5) y tampoco cambia. `FichaSorteoNumeroBilleteNoGanador` ("Billetes No
ganadores") no aplica: Talisman no tiene premios de ese tipo.

### Revisión del resto (3 h)

Unos 115 SPs de la base combinan `LPAD` con billete. Casi todos son de otros clientes (Corrientes,
Río Negro, Salta, Telecordobés, MMB legacy) o rellenan otras cosas (sorteo a 4, `COD_SORTEO` a 10).
Recorrer los que usa Talisman buscando `LPAD(…BILLETE…, 6`, `FOR 6`, `RIGHT(…, 6)` y variables
`VARCHAR(6)` con billete. Candidatos ya vistos que **no** cambian: `PROC_EXPORTAR_IMPRENTA` (el código
de barras crece solo; `LPAD(:PAQ1,6)` es el índice de paquete, no el billete) y `PROC_FORMATO_IMPRENTA`
(formato de otro cliente, ya usa 7). En Delphi, `moduloimprenta/ReporteRemitosLoteria*.pas` usa
`LPAD(C.BILLETE,6,0)`: confirmar si Talisman lo usa.

**Reportes: fuera de alcance.** Adecuar los reportes y listados existentes (QuickReport y SPs que solo
alimentan reportes: extractos, comprobantes de pago, listados de billetes, etc.) **no** entra en este
change ni en la cotización. Si en esta revisión aparece un reporte que corta o rellena el billete a 6,
se anota (unidad, SP y qué hace) para abrir un **ticket aparte por reporte**, pero no se corrige
acá. Lo mismo para lo que el cliente reporte en sus pruebas sobre un reporte.

## 3. Compilación

- `delphi-defines.json` y `delphi-build.json` no tienen todavía el proyecto de bingo ni el cliente
  `talisman`: hay que agregarlos (defines de `D:\ProyectosJakemate\Todos\` del `.dproj`/`.optset` de
  Talisman) para compilar con `compilar-delphi.ps1`. No está en las horas cotizadas.
- Compilar el/los ejecutables de Talisman que incluyen `modulobingo`. Las unidades tocadas no son del
  core, pero `uBilletesConPremios` y `UControlDevolucion…` no tienen `IFDEF`: confirmar que no las
  usa otro cliente con formato de 10 (si lo hacen, el cambio también les sirve: aceptar 11 no rompe
  el 10).

## 4. Plan de pruebas

**Quién prueba qué:**

- **Desarrollo (8-10 h cotizadas):** recorre este plan en una copia de la base de Talisman antes de
  entregar.
- **Talisman:** hace las pruebas de aceptación en **su entorno de testing**, con su hardware (pistolas,
  impresora, proyector de la pizarra), antes de pasar a producción. Con la entrega se le manda esta
  lista en lenguaje llano como casos a probar. Lo que reporte de las pantallas del sorteo se resuelve
  con el ítem 6.

Casos (en una copia de la base de Talisman o en el entorno de testing del cliente):

1. Correr el script del ítem 1 (por lo menos el primer tramo y el último, para probar también un
   número alto como 9.999.999). Crear un sorteo de prueba con rango 1.000.001-1.010.000 (más chico
   para que las pruebas sean rápidas) y generar los cartones. Verificar la cantidad y el `CODIGO` de 7
   dígitos.
2. Generar el archivo para la imprenta y verificar que el código de barras salga de 11 caracteres.
3. Con códigos de 11 (tipeados o con la pistola sobre una etiqueta impresa): asignar a agencia,
   devolver (individual, por rango y por lote), hacer el control de devolución y la auditoría.
4. Envío a retail: verificar que `REMISIONES.CODCARTON` tenga 11 caracteres para el sorteo nuevo y 10
   para uno viejo.
5. Cargar un resultado de prueba y pagar premios menores y mayores, anular un pago y consultar
   billetes con premio con un billete de 11.
6. Verificación web (`PROC_VERIFICAR_BILLETE_JK3`) con un billete de 11 y con uno de 10.
7. Sorteo de prueba con 7 dígitos:
   - Ronda de bingo hasta que haya un cartón ganador: el número tiene que verse completo en la
     pizarra.
   - Ronda 4: "Generar" y "Grabar" en premios de 1, 10 y más billetes. Revisar
     `CARTONES_PREMIADOS.COD_BILLETE` y que el número se vea completo en cada pizarra.
   - Ronda 6 con una terminación de 2 dígitos.
8. **Regresión:** repetir 3, 5 y 6 con billetes de 10 de un sorteo existente (por ejemplo 2081).

## 5. Puesta en producción (2 h)

- Primero se instala en el entorno de testing de Talisman. Se pasa a producción solo cuando el
  cliente da el ok de sus pruebas.
- Ejecutables nuevos de Talisman.
- Scripts del change en la base del cliente con el actualizador: 3 `ALTER PROCEDURE` + `PROC_ENVIO_RETAIL`
  + la carga de `BILLETES` (9 millones de filas por tramos, en la ventana acordada con Talisman).
- Avisar a la imprenta y al proveedor de retail que, desde el primer sorteo con 7 dígitos, el código
  tiene 11 caracteres.

## 6. Pendientes a confirmar

- El primer sorteo que va a usar 7 dígitos.
- Que la imprenta toma el código de barras de nuestro archivo y no lo arma por su cuenta.
- Lo que se habló con Federico el 16/10 (nota interna de Carolina en el ticket, sin detalle).

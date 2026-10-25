# Formato DFM y registro en el menú

> Parte de las [convenciones de formularios Delphi](../dfm-formularios.md) (VCSN / JKMate). Destinatario: un agente de IA que escribe a mano `.dfm` y su `.pas`.
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

## 2. Reglas generales del formato DFM

### 2.1 Formato de archivo
- **Siempre DFM de texto**, nunca binario. Unos 198 `.dfm` de `moduloventas` están en binario (empiezan con bytes `FF 0A 00`). No se pueden leer como texto ni tomarlos de modelo.
- **Codificación ANSI (Windows-1252)** y fin de línea **CRLF**. Indentación de **2 espacios** por nivel.
- **Caracteres no ASCII** dentro de strings: se escapan con `#código` fuera de las comillas.
  - `'Descripci'#243'n'`, `'Categor'#237'a'`, `'Zona Geogr'#225'fica'`, `'A'#241'o'`, `'N'#176`
  - Tabla rápida: á=`#225` é=`#233` í=`#237` ó=`#243` ú=`#250` ñ=`#241` Ñ=`#209` Á=`#193` É=`#201` Í=`#205` Ó=`#211` Ú=`#218` ü=`#252` °=`#176` ¿=`#191` ¡=`#161`
  - Comilla simple dentro del texto: `''` (doble comilla simple).
- Los colores van como entero decimal BGR (`14216681`) o como constante (`clWindow`, `clBtnFace`).

### 2.2 Herencia visual: `inherited` / `object` / `inline`
- La **primera línea** es siempre `inherited NombreForm: TNombreClase`. Nunca `object`, porque los 4 tipos heredan visualmente de su base.
- **Componente que ya existe en la base:** se usa `inherited NombreExacto: TClaseExacta`, con el mismo nombre y la misma clase que en el `.dfm` base, y adentro **solo las propiedades que cambian**.
- **Componente nuevo:** se usa `object Nombre: TClase`.
- **Frame:** se usa `inline Nombre: TClaseFrame` (ver §7.6 en [tipo-c-proceso.md](tipo-c-proceso.md#76-frames-reutilizables-vcsnframes)).
- **No re-declarar heredados que no cambian.** El IDE suele volcar ruido (paneles de `StatusBar` con todo el bloque `Progress.*`, `NAVIGATORDBUS.Hints`, `Bitmap` del `ImageList`). **No se debe generar a mano.** Si el IDE lo agrega después, no pasa nada.
- **El IDE reescribe el DFM al guardar**: agrega `[n]`, `ControlLook.*`, `ColWidths`/`RowHeights`, el `Bitmap` de `ImageEnable`... Un DFM que el desarrollador ya abrió y guardó no es el que se escribió a mano: hay que releerlo antes de volver a editarlo. Y si se edita mientras está abierto en el IDE, hay que cerrarlo **sin guardar** antes de reabrirlo, o el IDE pisa la edición.
- **Índice de creación `[n]`:** el IDE lo pone en objetos nuevos de primer nivel que quedan intercalados entre heredados (`object GroupBox1: TGroupBox [2]`).
  - **Regla para redactar:** colocar todos los componentes nuevos **después** de los `inherited` del mismo nivel y **sin** `[n]`. Delphi lo acepta y el IDE lo normaliza al guardar.
  - Si se intercala un `object` antes de un `inherited`, sí hay que poner `[n]`, con n igual a su posición entre los hermanos.

### 2.3 Propiedades del formulario raíz
- Se redefinen solo `Left`, `Top`, `Caption`, el tamaño y los eventos nuevos.
- **No redefinir** `Font`, `Color` (14216681), `Position` (poDesktopCenter), `KeyPreview`, `Icon` ni `BorderIcons`. Vienen de la base.
- **Eventos heredados:** no se repiten (`OnCreate`, `OnShow`, `OnClose` y `OnKeyUp` ya están enlazados en la base). Si el `.pas` hace override de `FormShow`, el método se llama igual y el DFM base ya lo referencia por nombre. Un `OnShow = FormShow` extra en el hijo no hace daño, pero tampoco hace falta.
- Cerrar siempre con:
  ```
    PixelsPerInch = 96
    TextHeight = 13
  ```
- `OldCreateOrder = True` es habitual en los descendientes. Se puede incluir.
- **No generar** `ExplicitLeft/Top/Width/Height`: el IDE los recalcula.

### 2.4 Nombres de componentes (convención **prescriptiva** para código nuevo)
El código existente usa muchos `Label1`, `DBEdit1`, etc. Para lo nuevo se usan nombres semánticos en PascalCase con estos prefijos:

| Prefijo | Clase | Ejemplo |
|---|---|---|
| `Lbl` | TLabel | `LblDescripcion` |
| `DbEd` | TDBEdit | `DbEdDescripcion` |
| `DbCmb` | TJkMtDBLookupComboBox | `DbCmbCategoria` |
| `DbChk` | TDBCheckBox | `DbChkActivo` |
| `DbMemo` | TDBMemo | `DbMemoObservaciones` |
| `DbTxt` | TDBText | `DbTxtCodigo` |
| `Ed` | TEdit | `EdNumero` |
| `Cmb` | TJkMtComboBox / TComboBox | `CmbMotivo` |
| `Chk` | TCheckBox | `ChkIncluirAnulados` |
| `Rg` | TRadioGroup | `RgOrden` |
| `Gb` | TGroupBox | `GbFechas`, `GbDatos` |
| `Pnl` | TPanel | `PnlFiltros`, `PnlBotones` |
| `Pc` / `Ts` | TPageControl / TTabSheet | `PcDatos`, `TsGeneral` |
| `Fecha` | TDateTimePicker / TJvDatePickerEdit | `FechaDesde`, `FechaHasta` |
| `Grilla` | TAdvStringGrid | `GrillaComprobantes` |
| `Btn` | TBitBtn | `BtnProcesar`, `BtnAbmCategoria`, `BtnBrowCliente` |
| `Data` | TDataSource | `DataPrincipal`, `DataCategorias` |
| `Banda` / `Grupo` / `Pie` | TQRBand / TQRGroup / TQRBand rbGroupFooter | `BandaDetalle`, `GrupoCobrador`, `PieCobrador` |
| `QRDB` / `Eti` / `QRExpr` | TQRDBText / TQRLabel / TQRExpr | `QRDBImporte`, `EtiImporte`, `QRExprTotal` |

**Nombres reservados.** Ya existen en la base y no se pueden usar para componentes nuevos (ver la lista de cada tipo): `StatusBar`, `ImageEnable`, `TBAceptar`, `BtnAceptar`, `EtiTitulo`, etc.

### 2.5 Medidas estándar de controles (pixeles, fuente heredada MS Sans Serif 8)
| Control | Height | Notas |
|---|---|---|
| TLabel | 13 | `Top` = Top del control + 3 o 4 cuando está a la izquierda. `AutoSize` por defecto. Si se fija ancho: `AutoSize = False` + `Width` |
| TEdit / TDBEdit / combos / TDateTimePicker | 21 | |
| TCheckBox / TDBCheckBox | 17 | |
| TBitBtn acción | 25 | `Width = 105` (estándar de la base) |
| TBitBtn "abrir ficha" / "browse" | 23–25 | `Width = 25`, pegado a la derecha del combo (+4 px) |
| Paso vertical entre filas | 24–32 | Usar **28** por defecto |
| Margen interno de GroupBox | 8–16 | Primera fila en `Top = 20` |

---

## 9. Registro en el menú (`Fabrica.Registrar`)
Los ABM y los Procesos que se abren desde el menú se registran al final de la unidad:
```pascal
initialization
  Fabrica.Registrar(TClaseForm, 'Título en el menú', K_MENU_xxx, K_SUBMENU_xxx);
```
- Requiere `UFabrica` en el `uses` de la implementation.
- Constantes usadas: `K_MENU_ARCHIVO`, `K_MENU_LISTADOS`, `K_MENU_HERRAMIENTAS`, `K_MENU_COMPROBANTES`, `K_MENU_PROCESOS_PERIODICOS`, `K_MENU_OTROS`, `K_MENU_COBRANZA`, `K_SUBMENU_CLIENTES`… Las constantes están declaradas en `VCSN\UFabrica.pas`: hay que verificar ahí que existan antes de usarlas.
- **Codificación:** los `.pas` se guardan en ANSI (Windows-1252). En este documento los literales con acentos se muestran legibles, pero en el archivo real tienen que quedar en ANSI. En el `.dfm` se escapan como `#243`.
- Si el form es exclusivo de un módulo, se envuelve en `{$IF DEFINED (PRJ_MOD_VENTAS)} ... {$IFEND}`.
- Además de los menús, la base usa el `ClassName` para buscar el proceso en `PROCESOS_SISTEMAS` (permisos, ayuda, mails). Por eso **el nombre de la clase es parte del contrato**: hay que elegirlo bien y no renombrarlo.
- **El alta en `PROCESOS_SISTEMAS` es automática: no lleva script.** `TFabrica.LlenarBase` (`VCSN\UFabrica.pas`) recorre las clases registradas:
  - **Clase nueva:** la da de alta con `PROCESO` = `ClassName`, `NOMBRE` = título del menú, la categoría (crea la de `CAT_PROCESOS` si falta), `SUB_CATEGORIA` = submenú y la marca del módulo.
  - **Clase existente:** le actualiza el nombre, la subcategoría y la marca del módulo.
  - **Reportes:** los registrados con `RegistrarReport` van del mismo modo a `FORMATOS_IMPRESION`.
- **Cuándo corre:** solo al iniciar el ejecutable con el usuario administrador (`_CodUsuario = _CodUsuarioAdmin`, en `MainModulos.pas`). Hasta que el admin abra una vez el módulo compilado, el proceso nuevo no existe en `PROCESOS_SISTEMAS` y no se le pueden asignar permisos; después los asigna el administrador como a cualquier proceso.

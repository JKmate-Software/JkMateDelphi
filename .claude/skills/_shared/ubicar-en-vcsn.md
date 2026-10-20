# Ubicar un formulario o proceso en VCSN (referencia compartida de los skills jkmate-*)

No es un skill: lo leen los `jkmate-*` y `crear-tarea-dev` cuando tienen que pasar de "la pantalla
que dice el cliente" a unidades `.pas`/`.dfm` concretas.

## Estructura

- `VCSN/` (raíz): core compartido (`Abm`, `UFormDialogo`, `UFormBotonera`, `ReportFormatoGeneral`,
  `MiAccesoDb`, `Funciones`, `VarGlobales`, `UFabrica`). Tocarlo impacta a **todos** los ejecutables.
- `VCSN/moduloXxx/`: formularios y reportes catalogados por su área de uso más habitual: ventas,
  compras, fondos, contabilidad, stock, parque, funeraria, personal, central, factura electrónica
  por país, etc. La carpeta **no** es el ejecutable: cada proyecto (`ModuloXxx.dpr`) arma su exe con
  la lista de `VCSN/moduloXxx/UsesModuloXxx.pas`, que incluye formularios de otras carpetas. Un
  mismo formulario puede estar en varios ejecutables: para saber en cuáles, buscá la unidad en los
  `UsesModulo*.pas` (o `compilar-delphi.ps1 -Archivos`).
- `VCSN/submoduloXxx/`, `VCSN/frames/`, `VCSN/dlgsvarios/`, `VCSN/fichasvarias/`: piezas
  reutilizables entre módulos (frames, diálogos y fichas compartidos).
- `VCSN/aplicvarias/`: utilitarios, servicios y proyectos aparte.
- `VCSN/proyectosdelphi/`: obsoleto (época Delphi 6). No usarlo como referencia de proyectos ni de
  defines.
- No son fuente: `.dcu`, `__history/`, `__recovery/`. `VCSN/.migraciones/` y `VCSN/.repositorio/`
  son históricos (los scripts nuevos van en `db-scripts/`, ver su `README.md`).

## Del nombre que da el usuario a la unidad

El cliente nombra la pantalla por el **título del menú** o el **Caption** de la ventana. En orden:

1. **Título del menú**: los ABM y Procesos se registran con
   `Fabrica.Registrar(TClase, 'Título en el menú', K_MENU_xxx, K_SUBMENU_xxx)`. Grep del título
   (sin acentos o con `.` en su lugar, porque el `.pas` está en ANSI) en `VCSN/**/*.pas`, buscando
   líneas con `Fabrica.Registrar`.
2. **Caption de la ventana**: grep en `VCSN/**/*.dfm` de `Caption = '...'`. En el DFM los acentos
   están escapados (`'Descripci'#243'n'`): buscá un tramo sin acentos.
3. **Nombre de clase o de unidad** si el usuario lo da (`TFormXxx`, `FichaXxx`). La unidad se llama
   `Ficha*` (ABM), `Dialogo*` (diálogo), `Form*`/`U*` (proceso) o `Report*` (reporte).
4. **Manual de usuario**: `manual_formulario` / `manual_buscar` de `conocimiento-jkmate-mcp` pueden
   dar el nombre interno a partir del nombre funcional.

Si hay más de un candidato razonable (es común: el mismo proceso existe en varios módulos o con
sufijos por cliente), mostrálos con su módulo y confirmá. No elijas por similitud de nombre.

Algunos `.dfm` están en **binario** (empiezan con bytes `FF 0A 00`): no se pueden leer ni editar
como texto. Si el formulario a tocar es uno de esos, avisá: hay que convertirlo a texto desde el IDE
antes de editarlo.

## Variantes por cliente

El mismo código compila distinto por cliente con directivas (`{$IFDEF PRJ_PARQUE}`,
`DOMICILIO_CONCALLE`, `PRJ_FUNERARIA`, `PRJ_NAPOLITANO`...). Los defines se cargan por módulo
(`PRJ_MOD_VENTAS`...) y por cliente en `delphi-defines.json` (versionado): el módulo X del cliente Z
compila con los comunes + los de X + los de Z. Para saber si un `{$IFDEF}` aplica a un cliente,
mirá sus defines ahí (y los del módulo).

- Antes de describir "cómo funciona hoy", fijate si el código relevante está bajo un `{$IFDEF}` y
  cuál aplica al cliente del ticket.
- Un cambio dentro de una rama `{$IFDEF}` afecta solo a esos clientes; uno fuera, a todos.
- El `ClassName` del formulario es la clave en `PROCESOS_SISTEMAS` (permisos, ayuda, mails): no se
  renombra.

## Contexto que conviene leer antes de cambiar algo

- El `.pas` y el `.dfm` del formulario, y la clase base que hereda.
- `docs/conventions/dfm-formularios.md` (índice) y solo la parte del tipo de formulario.
- Los SPs que llama el `.pas` (grep de `EXECUTE PROCEDURE` / `FROM <SP>(`) y su código con
  `describe-procedure` del server `firebird` (con `base` si es de un cliente).

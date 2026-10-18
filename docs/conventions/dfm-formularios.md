# Convenciones de formularios Delphi (VCSN / JKMate)

> **Destinatario:** un agente de IA que tiene que **escribir a mano** archivos `.dfm` (y el `.pas` que los acompaña) para la aplicación Delphi de `D:\Desarrollo\Delphi\VCSN`.
> **Fuente:** análisis de las clases base del core (`Abm`, `UFormDialogo`, `UFormBotonera`, `ReportFormatoGeneral`, `MiAccesoDb`) y de una muestra de formularios de `VCSN\moduloventas` (99 ABMs, 26 diálogos, 319 procesos y 159 reportes).
> **Regla de oro:** el `.dfm` nuevo tiene que **abrir en el IDE sin errores** y **compilar** junto a su `.pas`. Ante la duda, gana el formato más conservador y parecido a la base.

Este archivo es el **índice**: elegí el tipo de formulario acá y leé solo las partes que la tarea necesita. Las partes están en [`formularios/`](formularios/) y conservan la numeración de secciones original (`§2.4`, `§7.5`...), así que una referencia `§N` siempre apunta a la parte de la tabla de abajo.

## Qué leer según la tarea

| Tarea | Leer |
|---|---|
| Elegir tipo de formulario y clase base (diseño, propuesta) | Solo este índice (§1) |
| Crear un formulario nuevo | §1 + [general](formularios/general.md) + [componentes](formularios/componentes.md) + el **tipo** que corresponda + [checklist](formularios/checklist.md) |
| Agregar o mover controles en un `.dfm` existente | [general](formularios/general.md) + [componentes](formularios/componentes.md) + el **tipo** (sección Layout) + [checklist](formularios/checklist.md) |
| Cambiar solo lógica en el `.pas` (sin tocar el `.dfm`) | [acceso-datos](formularios/acceso-datos.md) + el **tipo** (sección `.pas` de acompañamiento) |
| Cambiar SQL o acceso a Firebird desde Delphi | [acceso-datos](formularios/acceso-datos.md) |
| Reporte QuickReport | [general](formularios/general.md) + [tipo D](formularios/tipo-d-reporte.md) + [checklist](formularios/checklist.md) |
| Revisar un cambio antes de entregarlo | [checklist](formularios/checklist.md) |

## Partes

| Archivo | Secciones | Contenido |
|---|---|---|
| [formularios/general.md](formularios/general.md) | §2, §9 | Formato DFM (texto, ANSI, CRLF, escapes `#nnn`), herencia `inherited`/`object`/`inline`, propiedades del form raíz, nombres de componentes, medidas estándar, registro en el menú (`Fabrica.Registrar`) |
| [formularios/componentes.md](formularios/componentes.md) | §3 | Catálogo cerrado de componentes VCL, data-aware y QuickReport; lo que no se agrega a mano |
| [formularios/acceso-datos.md](formularios/acceso-datos.md) | §4 | `TMiAccesoDb` / `TMiDataset`: qué va en el DFM, API del `.pas`, SQL seguro |
| [formularios/tipo-a-abm.md](formularios/tipo-a-abm.md) | §5 | ABM: herencia de `Abm.dfm`, layout, plantilla DFM, `.pas` mínimo, hooks |
| [formularios/tipo-b-dialogo.md](formularios/tipo-b-dialogo.md) | §6 | Diálogo: herencia de `UFormDialogo.dfm`, layout, plantilla, entrada/salida por propiedades |
| [formularios/tipo-c-proceso.md](formularios/tipo-c-proceso.md) | §7 | Proceso / Listado: herencia de `UFormBotonera.dfm`, layout por alineación, grilla `TAdmGrilla`, transacción, lanzar reportes, frames |
| [formularios/tipo-d-reporte.md](formularios/tipo-d-reporte.md) | §8 | Reporte QuickReport: bandas heredadas, conversión px ↔ décimas de mm, formato QR5/6, `.pas` |
| [formularios/checklist.md](formularios/checklist.md) | §10, §11 | Checklist de validación, antipatrones del código existente, formularios modelo verificados |

---

## 1. Los 4 tipos de formulario

| Tipo | Clase base | Unidad base | Uso | Prefijo de unidad | Nombre del form / clase | Detalle |
|---|---|---|---|---|---|---|
| **ABM / CRUD** | `TFormABM` | `VCSN\Abm.pas` | Alta, baja, modificación y navegación de **una tabla principal** (más detalles opcionales) | `FichaXxx.pas` | `ABMXxx` / `TABMXxx` | [tipo A](formularios/tipo-a-abm.md) |
| **Diálogo** | `TFormDialogo` | `VCSN\UFormDialogo.pas` | Ventana modal chica que **pide datos y devuelve un resultado** (Aceptar/Cancelar) | `DialogoXxx.pas` | `DlgXxx` / `TDlgXxx` | [tipo B](formularios/tipo-b-dialogo.md) |
| **Proceso / Listado** | `TFormBotonera` | `VCSN\UFormBotonera.pas` | Filtros + grilla + acción masiva (ejecutar un SP) **o** filtros que lanzan un reporte | `FormXxx.pas` / `UXxx.pas` | `FormXxx` / `TFormXxx` | [tipo C](formularios/tipo-c-proceso.md) |
| **Reporte** | `TQRFormatoGeneral` (hereda de `TQuickRep`) | `VCSN\ReportFormatoGeneral.pas` | Impresión QuickReport con el encabezado corporativo | `ReportXxx.pas` | `QRXxx` / `TQRXxx` | [tipo D](formularios/tipo-d-reporte.md) |

Para elegir el tipo:
- ¿Mantiene registros de **una** tabla con navegación y botones Nuevo, Modificar, Guardar y Borrar? Entonces es **ABM**.
- ¿Lo abre otro formulario con `ShowModal` para pedir 1 a 10 datos y leer el resultado? Entonces es **Diálogo**.
- ¿Se abre desde el menú, tiene filtros y **ejecuta** algo (SP, actualización masiva) o **lista** algo? Entonces es **Proceso**.
- ¿Se imprime o previsualiza? Entonces es **Reporte**, y casi siempre lo invoca un Proceso.

Reglas que valen para los cuatro tipos y que conviene tener presentes aun sin abrir las partes:
- DFM siempre en **texto**, **ANSI (Windows-1252)** y **CRLF**; acentos escapados como `#243` dentro del DFM.
- Primera línea siempre `inherited NombreForm: TNombreClase`; no re-declarar heredados que no cambian.
- Solo componentes del [catálogo](formularios/componentes.md); en el DFM nunca componentes de conexión ni datasets.
- El `ClassName` es parte del contrato (permisos, ayuda y mails en `PROCESOS_SISTEMAS`): no se renombra.

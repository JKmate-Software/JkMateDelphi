# Contexto del repo — JkMateDelphi

Archivo que toda skill del plugin `flujo-openspec-jkmate` lee antes de su primer paso. Lo que figura
acá prevalece sobre lo general del plugin; las preferencias de un cliente prevalecen sobre esto.

**Este archivo se versiona**: lo leen todos los clones del repo y todos los desarrolladores. No
pongas acá nada de un clon (carpeta local, unidades `N:`/`O:`), de un desarrollador (va en su `.env`)
ni de un cliente (va en `docs/informes-cliente/<cliente>/preferencias.md`).

## Repo y producto

- Repo: `https://github.com/JKmate-Software/JkMateDelphi`. Cada desarrollador lo clona con el nombre
  de carpeta que prefiera: el nombre de la carpeta no identifica al repo.
- Es la capa de planificación (OpenSpec + skills) del **ERP de escritorio JKMate** (Delphi 10 VCL
  Win32 + Firebird 3.0). Las bases (desarrollo y copias de clientes) se nombran por alias en el
  registro del server `firebird` (ver `CLAUDE.md`).
- El ERP está en transición a JK3: los clientes de este repo son los que siguen en el ERP Delphi.

## Código fuera de git

- El código del ERP está en `VCSN/`, versionado en **JEDI VCS** y gitignorado: el `git log` de este
  repo solo muestra la capa de planificación (changes, scripts de BD, docs, `delphi-proyectos/`).
  Para saber qué se hizo en un período, relevar los changes (las unidades `.pas`/`.dfm` que nombran
  su `proposal.md` y su `tasks.md`, y las tasks "Compilar ..." con los ejecutables a regenerar), los
  scripts aplicados y las exploraciones; no suponer que los commits muestran los cambios de código.

## Rutas

| Qué | Dónde |
|---|---|
| Changes activos | `openspec/changes/` |
| Changes archivados | `openspec/changes/archive/<fecha>-<nombre>/` |
| Scripts de BD aplicados | `db-scripts/<change>/aplicados/AAAAMMDD-NN-*.sql` (la primera línea dice change, task, base, quién y fecha de aplicación) |
| Respaldos / rollback | `db-scripts/<change>/rollback/` |
| Otros scripts de producción | No hay: las bases de los clientes se actualizan aparte (actualizador / instalación), nunca desde los skills |
| Exploraciones y consultas al cliente | `docs/explorations/` (`<ticket>-<tema>.md`); validaciones con el cliente en `docs/validaciones-cliente/` y cotizaciones en `docs/cotizaciones/` |
| Documentos para el cliente | `docs/informes-cliente/<cliente>/` |

## Identificación del cliente

- El `proposal.md` dice la base del change (`**Base:**`); el alias de la base y su `cliente` en el
  registro de bases identifican al cliente. Si no la dice, la base por defecto es la del `cliente` de
  `delphi-build.json` del desarrollador: no sirve para identificar al cliente, preguntá.
- El nombre del change suele incluir el ticket (`ap-ticket-75135-...`); ante la duda, el ticket del
  MCP `tickets-jkmate-mcp` nombra al cliente.
- Hay changes internos del repo (tooling, skills, entorno, migración a Firebird 5): no son de ningún
  cliente.

## Camino a producción

| Vía | Cómo se reconoce | Dónde queda registrado |
|---|---|---|
| Cambio de código del ERP (`VCSN/`) | Change archivado; sus unidades se devuelven (Check In) en JEDI VCS y los ejecutables de las tasks "Compilar ..." se regeneran | No queda en el repo cuándo llegó el ejecutable al cliente (actualizador / instalación): preguntar al desarrollador; si no está confirmado, va como "Terminado (próxima actualización)" |
| Script de BD | Script en `aplicados/` con `Base: <alias>` en el encabezado | El encabezado registra la aplicación en la base del change (desarrollo o la copia local de un cliente). Después el script se aplica también en la producción del cliente, pero eso no queda en el repo: salvo que el `tasks.md` registre la verificación en la instalación del cliente, preguntar al desarrollador |
| Verificación en el cliente | Una tarea de `tasks.md` que registra la verificación en la instalación del cliente, marcada como hecha | El `tasks.md` del change |

Un script con la nota "Solo base del change: NO llevar a clientes" (copias para comparar, objetos de
prueba) no es trabajo que llegue al cliente.

## Datos del desarrollador

| Dato | De dónde sale | Si falta |
|---|---|---|
| Autor para relevar | `git config user.name` | Preguntar |
| Firma de los documentos para el cliente | Variable `DEV_FIRMA_INFORMES` del `.env` en la raíz (ver `.env.example`) | Preguntar y sugerir agregarla al `.env` |

## Carpeta de salida

- Archivos generados que no se versionan (PDF, HTML intermedio): `workspace/` (gitignorada salvo su
  `README.md`).

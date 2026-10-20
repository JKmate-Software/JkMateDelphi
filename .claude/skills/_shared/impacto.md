# Impacto de modificar un objeto existente (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-client-validate` y
`jkmate-client-quote`.

## Cuándo

Siempre que la solución **modifique** algo que ya existe y que otros pueden estar usando:

- Un objeto de base: SP, tabla/columna, vista, trigger, dominio.
- Una unidad compartida de Delphi: el core de `VCSN/` (raíz), un `submoduloXxx/`, un frame de
  `VCSN/frames/`, o un diálogo/reporte que se invoca desde varios formularios.

Si solo se crean objetos nuevos, no aplica: no hay consumidores previos.

## Las tres fuentes de consumidores

La base es la misma para el ERP Delphi y para JK3 web: un SP que se cambia para un formulario Delphi
puede romper un webservice JK3, y viceversa. Revisá las tres; una sola no alcanza.

### 1. Delphi (código en `VCSN/`)

Grep sin distinguir mayúsculas, como palabra completa, sobre los `.pas` (el SQL vive en strings del
`.pas`; los `.dfm` no llevan datasets):

```
Grep  pattern: \bNOMBRE_OBJETO\b   path: VCSN   glob: *.pas   -i: true   output_mode: content
```

Para una unidad Delphi compartida, buscá el nombre de la unidad en las cláusulas `uses` y el nombre
de la clase (`TDlgXxx`, `TQRXxx`).

Por cada hallazgo anotá módulo (carpeta: raíz = core, `moduloXxx`, `submoduloXxx`, `aplicvarias`),
unidad y clase. Si el uso está dentro de un `{$IFDEF}`, anotá la variante: solo afecta a esos
clientes. Excluí `.dcu`, `__history` y `__recovery`.

### 2. Base de datos

`db_dependencias` de `conocimiento-jkmate-mcp` con el objeto. Si no está disponible o el objeto es
nuevo en desarrollo, con `execute-query` del server `firebird`:

```sql
SELECT DISTINCT TRIM(RDB$DEPENDENT_NAME) AS DEPENDIENTE, RDB$DEPENDENT_TYPE AS TIPO
FROM RDB$DEPENDENCIES
WHERE RDB$DEPENDED_ON_NAME = '<NOMBRE_OBJETO>'
```

(`TIPO`: 1 vista, 2 trigger, 5 procedure.) Cada SP/vista dependiente es a su vez un objeto con
consumidores: si el cambio altera lo que el dependiente recibe, repetí las fuentes 1 y 3 para él (un
nivel; si hace falta más, avisá en vez de seguir en cadena).

### 3. JK3 web

Solo para SPs, con `execute-query` del server `firebird` (base desarrollo):

```sql
SELECT * FROM JKMT_DONDE_SE_USA('<NOMBRE_SP>', NULL, NULL, NULL)
```

Devuelve `WEBSERVICE`, `PROCESO`, `NOMBRE_FUNCION`, `CONTROL`, `BROWSER`, `REPORTE`: quién lo
consume en JK3 (expande SP -> webservice -> formulario). Es búsqueda de texto (`CONTAINING`): puede
traer falsos positivos con nombres cortos o genéricos. Para tablas no aplica: usá la fuente 2 (los
webservices JK3 llaman SPs, no tablas).

Ninguna de las tres es dependencia estructural perfecta (el grep no ve SQL armado dinámicamente con
nombres concatenados). Tratalas como evidencia fuerte, no como verdad absoluta, y decí qué fuente no
se pudo consultar.

## Riesgo por consumidor (lo usa jkmate-propose)

Según el tipo de cambio en el objeto modificado; si combina varios, el más alto:

| Tipo de cambio | Riesgo |
|---|---|
| Agregar o quitar parámetro de entrada de un SP | ALTO |
| Quitar o renombrar campo de resultado de un SP, o columna de tabla/vista | ALTO |
| Cambiar tipo/dominio de un parámetro, campo o columna existente | ALTO |
| Agregar columna `NOT NULL` sin default a una tabla con `INSERT` desde código | ALTO |
| Cambiar firma o comportamiento público de una unidad del core / submódulo / frame | ALTO |
| Cambiar solo lógica interna, misma firma | MEDIO |
| Agregar campo de resultado a un SP o columna nullable a una tabla | BAJO (ojo con `SELECT *` + `INSERT ... SELECT` en otros SPs: ahí es ALTO) |

Un consumidor en el **core** de `VCSN/` impacta a todos los ejecutables y a todos los clientes:
destacalo aunque el riesgo de la tabla sea MEDIO.

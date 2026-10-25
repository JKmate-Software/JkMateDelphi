# db-scripts

Scripts SQL de cambios de base de datos originados en changes de OpenSpec (creación o modificación
de objetos: tablas, columnas, procedures, vistas, triggers, índices, datos de catálogo).

Reemplaza a `VCSN/.migraciones/`, que queda como histórico: lo nuevo va acá.

## Estructura

```
db-scripts/
  <nombre-change>/
    pendientes/
    aplicados/
    rollback/
    datos-prueba/
```

Una carpeta por change, con el mismo nombre que `openspec/changes/<nombre-change>/` (incluido el
prefijo `DEV_INITIALS`). Las subcarpetas se crean a medida que hacen falta.

La división no es DDL vs DML sino **persiste vs descartable**:

| Carpeta | Qué va | Nombre | Ciclo de vida |
|---|---|---|---|
| `pendientes/` | Scripts sin confirmar | `NN-<nombre>.sql` (`NN` = orden de ejecución: `01`, `02`...) | Pasa a `aplicados/` o se borra |
| `aplicados/` | Lo que cambió la base del change y debe persistir (y llegar a los clientes): DDL, seeds de catálogo, migraciones de datos | `AAAAMMDD-NN-<nombre>.sql` | Inmutable |
| `rollback/` | Estado previo a un cambio destructivo | `NN-<nombre>-rollback.sql`; al aplicar, toma la fecha del aplicado | Permanente |
| `datos-prueba/` | Datos de humo o de desarrollo | `<nombre>.sql` | Descartable; no pasa por confirmación ni llega a `aplicados/` ni a clientes |

## Reglas de escritura

- SQL completo y ejecutable, compatible con **Firebird 3.0** (sin `INT128`, `DECFLOAT`, `TIME ZONE`
  ni otras features de FB4/5).
- Scripts cortos e **idempotentes** cuando se pueda (`CREATE OR ALTER`, `ALTER TABLE ... ADD` dentro
  de un bloque que verifique `RDB$RELATION_FIELDS` si se va a reejecutar en clientes): la ejecución
  para en el primer error y no hay rollback automático.
- `SET TERM ^ ;` ... `SET TERM ; ^` alrededor de procedures y triggers.
- Literales con acentos: los `.sql` se guardan en **UTF-8** salvo que el script compare literales
  acentuados contra datos ISO-8859-1; en ese caso, latin-1 y avisarlo en el encabezado.
- Convenciones de naming, contrato `RESULTADO`/`MENSAJE_ERROR` y tipos: skill
  `convenciones-jkmate:firebird-conventions`.
- Encabezado mínimo:

  ```sql
  -- Change: <nombre-change> | Task: <n.m>
  -- Objetivo: <una línea>
  -- Inverso: <DROP/DELETE que lo deshace, o "ver rollback/NN-<nombre>-rollback.sql">
  ```

## Flujo

1. **Propuesta** (`jkmate-propose`): el SQL completo de cada task de BD se escribe en
   `<change>/pendientes/NN-<nombre>.sql` y la task lo referencia. Si es destructivo, su respaldo va en
   `rollback/` (ver Rollback); los datos de prueba van directo a `datos-prueba/`.
2. **Confirmación explícita del programador** (`jkmate-apply`), una vez por grupo: el agente muestra
   todos los `.sql` del change en `pendientes/`, con sus respaldos (lista y contenido actual), y un
   solo ok autoriza a aplicar todo el grupo mostrado. La aprobación del change o un "seguí" genérico
   **no** valen como confirmación. Si un archivo cambia, se agrega o se quita después del ok, hace
   falta un ok nuevo.
3. **Aplicación** en la base del change (`**Base:**` de `proposal.md`; por defecto, la base del
   registro del `cliente` de `delphi-build.json`, ver `.claude/skills/_shared/firebird-mcp.md`),
   según si el server `firebird` está conectado y tiene `ALLOW_RAW_SQL=true` en `.mcp.json`:
   - **Por el agente**: ejecuta el contenido confirmado, en orden, una sentencia por llamada a
     `execute-query` con `base` explícita, y se detiene en el primer error (sin rollback: el reporte
     detalla qué quedó aplicado). Nunca usa `execute-batch-queries` para DDL. Las sentencias salen de
     `.claude/skills/jkmate-apply/scripts/partir-sql.ps1` (sin `SET TERM` ni terminador), no de una
     copia a mano.
   - **Manual** (fallback): el desarrollador corre los scripts confirmados a mano si el server no
     está conectado o no tiene escritura habilitada, o si una sentencia fue rechazada con
     `SECURITY_ERROR` por el filtro `validateSql`. En ese caso el script **no** se reescribe para
     esquivar el filtro.
4. **Registro**: recién cuando el script se aplicó (por el agente, o tras confirmar el desarrollador
   que lo corrió a mano), se mueve a `<change>/aplicados/AAAAMMDD-NN-<nombre>.sql` con este encabezado
   en la primera línea, que **reemplaza** a la línea `-- Change: ... | Task: ...` del encabezado
   mínimo (el resto del encabezado queda igual), y la task se marca como hecha:

   ```sql
   -- Change: <nombre-change> | Task: <n.m> | Base: <alias> | Por: <agente o manual> | Aplicado: AAAA-MM-DD
   ```

   Si tiene respaldo, se renombra con el mismo prefijo de fecha y se queda en `rollback/`. Las dos
   cosas las hace `.claude/skills/jkmate-apply/scripts/registrar-aplicado.ps1`.

## Límites conocidos

- **Sin atomicidad multi-sentencia**: cada `execute-query` hace su propio commit. Si un grupo falla a
  mitad, lo anterior ya quedó aplicado. Mitigación: parar en el primer error, reportar qué se aplicó
  y escribir scripts reejecutables (`CREATE OR ALTER`, verificaciones contra `RDB$*`).
  `execute-batch-queries` no sirve como transacción: no se usa para DDL.
- **Falsos positivos que siguen en `validateSql`**: un bloque PSQL (procedure, trigger,
  `EXECUTE BLOCK`) que tiene `;` seguido de `DROP`, y un DDL que no es PSQL con `UNION SELECT` o con
  varias sentencias, pueden salir rechazados con `SECURITY_ERROR` aunque sean legítimos. Ese script
  lo corre el desarrollador a mano; nunca se reescribe para esquivar el filtro. Historia y casos:
  `D:\Desarrollo\_Repos\mcpFirebird\ISSUE_FILTRO_SEGURIDAD_SQL.md`.

## Despliegue en bases de clientes

`aplicados/` significa **aplicado en la base del change** (por defecto, la base local de trabajo del
`cliente` de `delphi-build.json`). Las bases reales de los clientes se actualizan aparte
(actualizador / instalación), nunca desde los skills: de las bases del registro de mcpFirebird, solo
la del change recibe escrituras; las demás son para consultar. Al archivar el change, `jkmate-archive` lista los scripts de `aplicados/` en orden
para que el desarrollador los lleve a los clientes que correspondan (todos, o solo los de la
variante `{$IFDEF}` del change).

## Rollback

Obligatorio solo ante un cambio destructivo sobre algo existente:

- `ALTER`/`DROP`/`CREATE OR ALTER` de un objeto existente -> su DDL actual. Preferí
  `isql -ch ISO8859_1 -x` (byte-exacto); si no está disponible, `describe-procedure` o
  `RDB$PROCEDURE_SOURCE` con el server `firebird`, avisando en el
  encabezado que no es byte-exacto.
- `UPDATE`/`DELETE` -> el `UPDATE` inverso o un respaldo de las filas afectadas.

Un `CREATE` nuevo o un `INSERT` de catálogo no llevan archivo aparte: el `DROP`/`DELETE` inverso va
en el encabezado del propio script.

El respaldo se escribe junto al pendiente y se confirma con él: después del `ALTER` el cuerpo viejo
ya no se recupera. Ejecutar un rollback es un cambio más: se copia a
`aplicados/AAAAMMDD-NN-revertir-<nombre>.sql` y el original queda en `rollback/`.

## Datos de prueba

Idempotentes, con este encabezado:

```sql
-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCIÓN
-- Base destino: <alias de la base del change> | Change: <nombre-change>
-- Limpieza: <DELETE que lo deshace, o "idempotente: reejecutable">
```

Un dato de catálogo que el sistema necesita para funcionar (estados, tipos, parámetros) persiste: va
por `pendientes/` -> `aplicados/`, aunque sea DML.

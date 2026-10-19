# Plantilla: tarea de desarrollo

Para quien va a **implementar** algo en el ERP Delphi: un formulario nuevo o modificado (ABM, Diálogo,
Proceso, Reporte), un control, una columna de grilla, un SP, un trigger o una tabla. La tarea tiene
que alcanzarle para trabajar sin ir a buscar contexto a otro lado.

- **Verificar objetos**: sí, siempre (paso 3 del skill): unidades `.pas`/`.dfm` en `VCSN/`, tablas y
  SPs en la base, y consumidores si se modifica algo existente.
- **Tipo de asignación sugerido**: 1 (Desarrollo). Si el trabajo es solo SQL (SP, vista, script), 3 (Sql).
- **Mínimo obligatorio**: Resumen y Criterios de aceptación.
- Si ya hay un change de OpenSpec para este trabajo, citarlo en Referencias y no copiar las specs:
  resumir y apuntar al change.
- Si el cambio depende del cliente, decir para qué clientes aplica: define la variante `{$IFDEF}` y
  qué compilaciones hay que probar (clientes de `delphi-defines.json`).

## Estructura

```markdown
## Resumen
[Qué hay que hacer, en 2-3 líneas]

## Análisis
[Contexto: por qué hace falta, qué comportamiento actual hay, qué lo dispara]

## Objetivos
- [Qué tiene que lograr la tarea]

## Fuera de alcance
- [Qué explícitamente NO incluye esta tarea, para evitar scope creep]

## Mockup del layout
[Solo si la tarea implica un cambio visual. Ver abajo.]

## Criterios de aceptación
- [Condición verificable 1]
- [Condición verificable 2]
- [Lo que tiene que seguir funcionando igual, sobre todo si se toca el core o un SP compartido]

## Especificaciones técnicas
- Formulario: [título del menú] -> [unidad .pas/.dfm verificada] ([clase], [tipo: ABM/Diálogo/Proceso/Reporte])
- Módulo(s): [VCSN/moduloXxx y ejecutables que lo incluyen] [aclarar si toca el core compartido]
- Clientes: [todos / solo variante {$IFDEF ...}]
- Procedure(s) y tablas: [nombres verificados; nuevo o modificado]
- Impacto: [otros formularios Delphi, SPs o webservices JK3 que usan lo que se modifica]
- [Cualquier otro detalle concreto: columna, evento, parámetro]

## Referencias
- Ticket asociado: #[nro] (si aplica)
- Change de OpenSpec: openspec/changes/[nombre] (si aplica)
```

## Mockup del layout — solo cuando hay cambio visual

Si la tarea agrega/mueve/reordena algún control visible en un formulario, incluir esta sección con un
mockup de esa parte puntual (la fila, el panel o la banda del reporte afectada, no la pantalla
entera). Si la tarea es puramente de backend (procedure, lógica sin impacto visual), omitir la sección.

Conviene nombrar los componentes del `.dfm` que se tocan (p. ej. "debajo de `EdFecha`, dentro de
`PanelFiltros`") para que el desarrollador ubique el lugar sin abrir el IDE.

El mockup va **siempre en ASCII art puro** (`+ - | > <` y similares, solo caracteres del rango ASCII
básico) — nunca caracteres de dibujo de caja Unicode (`┌┐└┘─│`), emojis, ni flechas Unicode
(`→ ▼ ✓`). Ver la regla de charset ISO-8859-1 en el SKILL.md.

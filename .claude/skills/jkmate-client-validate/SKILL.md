---
name: jkmate-client-validate
description: >-
  Genera en docs/validaciones-cliente/ un .md en lenguaje llano para que el cliente valide el alcance
  de un pedido sobre el ERP Delphi JKMate antes de proponer un change: investiga en modo
  openspec-explore cómo funciona hoy el formulario (.pas/.dfm, SPs, variante del cliente) y el impacto
  de cumplir el pedido, y lo vuelca en la plantilla de esa carpeta. Usar ante "armá un documento para
  validar con el cliente", "quiero confirmar el alcance antes de implementar", "necesito un .md para
  mandarle al cliente", o un pedido de cliente cuyo impacto hay que chequear antes de tocar código.
---

Usa `openspec-explore` como motor de investigación, pero entrega un `.md` para mandarle al cliente, no
un change.

## 1. Pedido y formulario

- Necesitás el texto del pedido (aunque sea informal) y el formulario o proceso afectado. Si falta
  alguno de los dos, pedilo; no lo inventes.
- Ubicá el formulario según `.claude/skills/_shared/ubicar-en-vcsn.md` (por título de menú, Caption o
  nombre de unidad) y, si hay más de un candidato razonable, confirmalo.
- Si hay número de ticket, podés traer el texto real según "Traer un ticket" de
  `.claude/skills/_shared/tickets-y-tareas.md`; si no, seguí con lo que te dieron. Anotá el cliente:
  define la variante `{$IFDEF}` y la base donde verificar.
- Si existe `docs/explorations/<ticket>-*-validacion.md` (de `jkmate-ticket-validate`), partí de la
  necesidad y la alternativa recomendada o confirmada, no del pedido literal. Si no existe, seguí sin
  él y no invoques `jkmate-ticket-validate`.

## 2. Investigar

Invocá `openspec-explore` (Skill tool) con el pedido y el formulario. Investigá el formulario real
(`.dfm` para lo que se ve, `.pas` para eventos, validaciones y SQL, SPs que llama con
`describe-procedure` del server `firebird`, clase base según `docs/conventions/dfm-formularios.md` §1) para responder como
mínimo:

- ¿Qué puede hacer hoy el usuario respecto de lo que pide? (¿el dato existe pero es de solo lectura?
  ¿no existe? ¿está en otro formulario? ¿depende de la variante del cliente?)
- ¿Qué habría que cambiar para cumplirlo tal cual está redactado (pantalla, evento, SP, tabla,
  permisos)?
- ¿Toca un objeto compartido? Si implica modificar un SP, tabla o unidad Delphi existente, buscá
  consumidores según `.claude/skills/_shared/impacto.md` (otros formularios, otros clientes, JK3 web).
- ¿Qué ambigüedades conviene resolver con el cliente (condiciones de uso, validaciones, alcance exacto,
  impacto en otros procesos, auditoría)?

Si hay una base de ese cliente en el registro de mcpFirebird, verificá ahí (con `base`) los datos o la
configuración que condicionan el comportamiento. No implementes nada ni crees un change.

## 3. Redactar

Seguí al pie de la letra `docs/validaciones-cliente/plantilla.md`. El destinatario es el cliente:

- Cero jerga técnica (ni nombres de unidades, clases, controles, tablas, SPs, eventos ni tools): todo
  en términos de lo que el usuario hace en pantalla y con el nombre del menú que él ve.
- "Cómo funciona hoy" describe lo que constataste en el código. Si hay una discrepancia con lo
  documentado (manual), contásela al usuario antes de escribir el documento.
- "Puntos a confirmar" son preguntas cerradas o de opción simple.
- "Fuera de alcance" anticipa expectativas razonables que el pedido no cubre.

## 4. Guardar y cerrar

Guardalo como `docs/validaciones-cliente/<nombre>.md` según la convención del `README.md` de la
carpeta. Indicá dónde quedó y ofrecé, sin forzar, correr `jkmate-propose` cuando el cliente confirme.
No propongas el change en esta misma pasada.

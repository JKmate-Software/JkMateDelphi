# Verificaciones propias de JkMateDelphi

Se suman a `references/verificaciones.md` del plugin: rutas de este repo y reglas propias del ERP
Delphi.

| Afirmación | Dónde confirmarla en este repo | Caso que la originó |
|---|---|---|
| "En producción" para un script de BD | El encabezado `Base:` del script dice dónde se aplicó primero: desarrollo o la copia local de un cliente. Después se aplica en la producción del cliente, sin registro en el repo: vale una verificación en la instalación del cliente registrada en `tasks.md`; si no hay, se pregunta al desarrollador | Jardines de Paz 11/2026: los scripts del ticket 75135 se aplicaron en `jardin-paz-col` (copia local) y después en producción; el `tasks.md` registraba la prueba de la cliente en su instalación (30/11) |
| "En producción" para un cambio de código | El change archivado y su Check In no dicen cuándo llegó el ejecutable al cliente: se pregunta | — |
| "Se cambió la pantalla X" / "del módulo Y" | Las unidades que nombran el `proposal.md` y el `tasks.md` del change, y sus tasks "Compilar ..."; el `git log` no muestra `VCSN/` | — |

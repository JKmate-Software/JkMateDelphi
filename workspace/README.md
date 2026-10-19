# workspace/

Carpeta de insumos temporales del change en curso: excels de referencia, capturas, PDFs, datos de
prueba, copias de `.pas`/`.dfm` para comparar, o cualquier archivo que sirva como modelo mientras se
explora, propone o implementa.

No es un repositorio de documentación ni de entregables.

## Reglas

- La carpeta es parte del repo, pero **su contenido no se versiona** (ver `.gitignore` de la raíz:
  solo se versiona este `README.md`).
- Todo lo de acá es descartable: si algo se tiene que conservar, se mueve a `docs/` o al change de
  OpenSpec que corresponda (`openspec/changes/<nombre>/`).
- No es una copia de trabajo de `VCSN/`: una unidad copiada acá no se compila ni se devuelve a JEDI
  VCS. Los cambios al código se hacen sobre `VCSN/` con `jkmate-apply`.
- No dejar acá datos sensibles de clientes más tiempo del necesario.

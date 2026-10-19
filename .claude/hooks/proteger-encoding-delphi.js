#!/usr/bin/env node
// Hook PreToolUse (Edit|MultiEdit|Write): protege el encoding de los archivos Delphi.
// Los .pas/.dfm/.dpr/.dpk/.inc son ANSI Windows-1252 + CRLF, y Edit/Write escriben UTF-8:
//   - Edit/MultiEdit con texto nuevo no ASCII -> el acento queda en UTF-8 dentro de un archivo ANSI.
//   - Write sobre un archivo Delphi -> lo graba entero en UTF-8 (y sin garantía de CRLF).
// Bloquea esos casos y manda al agente a editar-ansi.ps1 (skill jkmate-apply §2.2).
// Edit con texto 100 % ASCII pasa. Fail-open: ante cualquier error de parseo sale con 0.

'use strict';

const EXTENSIONES = /\.(pas|dfm|dpr|dpk|inc)$/i;
const SCRIPT = '.claude/skills/jkmate-apply/scripts/editar-ansi.ps1';

function noAscii(texto) {
  const encontrados = new Set();
  for (const c of String(texto || '')) if (c.charCodeAt(0) > 127) encontrados.add(c);
  return [...encontrados];
}

function mensajeEdit(archivo, caracteres) {
  return [
    `BLOQUEADO: texto nuevo con caracteres no ASCII (${caracteres.join(' ')}) en ${archivo}.`,
    'Los archivos Delphi son ANSI Windows-1252 + CRLF y Edit escribiría esos caracteres en UTF-8.',
    'Opciones:',
    `  - Usar ${SCRIPT} -Archivo <a> -Viejo <viejo.txt> -Nuevo <nuevo.txt>,`,
    '    con los borradores UTF-8 escritos con Write en el scratchpad (extensión .txt).',
    "  - En un .dfm, escapar los no ASCII: 'Descripci'#243'n' (docs/conventions/formularios/general.md §2.1).",
    '  - En un .pas, preferir #243 en literales y comentarios sin acentos.',
  ].join('\n');
}

function mensajeWrite(archivo) {
  return [
    `BLOQUEADO: Write sobre el archivo Delphi ${archivo}.`,
    'Write lo grabaría entero en UTF-8, y los archivos Delphi son ANSI Windows-1252 + CRLF.',
    'Opciones:',
    `  - Archivo nuevo: borrador UTF-8 con Write en el scratchpad (p. ej. FichaX.pas.txt) y después`,
    `    ${SCRIPT} -Archivo <a> -Crear -Nuevo <borrador>.`,
    '  - Archivo existente: editar solo el tramo necesario (Edit si es ASCII, si no editar-ansi.ps1).',
  ].join('\n');
}

function evaluar(entrada) {
  const tool = entrada.tool_name;
  const input = entrada.tool_input || {};
  const archivo = input.file_path || '';
  if (!EXTENSIONES.test(archivo)) return null;

  if (tool === 'Write') return mensajeWrite(archivo);

  let textos = [];
  if (tool === 'Edit') textos = [input.new_string];
  else if (tool === 'MultiEdit') textos = (input.edits || []).map((e) => e && e.new_string);
  else return null;

  const caracteres = noAscii(textos.join(''));
  return caracteres.length ? mensajeEdit(archivo, caracteres) : null;
}

function main() {
  let datos = '';
  process.stdin.setEncoding('utf8');
  process.stdin.on('data', (c) => { datos += c; });
  process.stdin.on('end', () => {
    try {
      const mensaje = evaluar(JSON.parse(datos));
      if (mensaje) {
        process.stderr.write(mensaje + '\n');
        process.exit(2);
      }
    } catch (e) {
      // fail-open
    }
    process.exit(0);
  });
}

if (require.main === module) main();
module.exports = { evaluar };

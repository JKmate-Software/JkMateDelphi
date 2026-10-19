#!/usr/bin/env node
// Tests del hook proteger-encoding-delphi.js: alimenta el hook por stdin y verifica el exit code.
// Uso: node .claude/hooks/proteger-encoding-delphi.test.js

'use strict';

const assert = require('node:assert');
const { spawnSync } = require('node:child_process');
const path = require('node:path');

const HOOK = path.join(__dirname, 'proteger-encoding-delphi.js');
const PAS = 'D:\\Desarrollo\\Delphi\\VCSN\\moduloventas\\FichaClientes.pas';
const DFM = 'D:\\Desarrollo\\Delphi\\VCSN\\moduloventas\\FichaClientes.dfm';

function correr(entrada) {
  return spawnSync(process.execPath, [HOOK], { input: entrada, encoding: 'utf8' }).status;
}

function caso(tool, toolInput) {
  return correr(JSON.stringify({ tool_name: tool, tool_input: toolInput }));
}

const bloquean = [
  ['Edit con acento en .pas', 'Edit', { file_path: PAS, old_string: 'x', new_string: "ShowMessage('Atención');" }],
  ['Edit con ñ en .dfm', 'Edit', { file_path: DFM, old_string: 'x', new_string: "Caption = 'Año'" }],
  ['Edit con comilla curva', 'Edit', { file_path: PAS, old_string: 'x', new_string: '// “x”' }],
  ['Edit en .dpr/.inc en mayúsculas', 'Edit', { file_path: 'VCSN\\X.INC', old_string: 'x', new_string: 'é' }],
  ['MultiEdit con un no ASCII', 'MultiEdit', { file_path: PAS, edits: [{ old_string: 'a', new_string: 'b' }, { old_string: 'c', new_string: 'ó' }] }],
  ['Write ASCII sobre .pas', 'Write', { file_path: PAS, content: 'unit FichaClientes;\ninterface\nend.' }],
  ['Write sobre .dfm', 'Write', { file_path: DFM, content: "Caption = 'Descripci'#243'n'" }],
];

const pasan = [
  ['Edit ASCII en .pas', 'Edit', { file_path: PAS, old_string: 'x := 1;', new_string: 'x := 2;' }],
  ['Edit con escape #243 en .dfm', 'Edit', { file_path: DFM, old_string: 'x', new_string: "Caption = 'Descripci'#243'n'" }],
  ['MultiEdit ASCII', 'MultiEdit', { file_path: PAS, edits: [{ old_string: 'a', new_string: 'b' }] }],
  ['Edit con acento en .md', 'Edit', { file_path: 'docs\\notas.md', old_string: 'x', new_string: 'Atención' }],
  ['Write de borrador .pas.txt', 'Write', { file_path: 'C:\\Temp\\scratchpad\\FichaX.pas.txt', content: 'Atención' }],
  ['Write de .dproj (XML)', 'Write', { file_path: 'X.dproj', content: '<Project/>' }],
  ['Read de .pas', 'Read', { file_path: PAS }],
];

let fallas = 0;
for (const [nombre, tool, input] of bloquean) {
  try { assert.strictEqual(caso(tool, input), 2); console.log(`ok   bloquea: ${nombre}`); }
  catch { fallas++; console.log(`FALLA bloquea: ${nombre}`); }
}
for (const [nombre, tool, input] of pasan) {
  try { assert.strictEqual(caso(tool, input), 0); console.log(`ok   pasa:    ${nombre}`); }
  catch { fallas++; console.log(`FALLA pasa:    ${nombre}`); }
}
for (const [nombre, entrada] of [['JSON inválido', '{no es json'], ['entrada vacía', '']]) {
  try { assert.strictEqual(correr(entrada), 0); console.log(`ok   fail-open: ${nombre}`); }
  catch { fallas++; console.log(`FALLA fail-open: ${nombre}`); }
}

console.log(fallas ? `\n${fallas} falla(s)` : '\nTodos los casos OK');
process.exit(fallas ? 1 : 0);

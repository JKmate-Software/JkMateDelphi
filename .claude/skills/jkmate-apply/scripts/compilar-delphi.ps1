<#
  Compila un proyecto Delphi del repo con dcc32 para verificar un change (skill jkmate-apply).
  Lee la configuracion local de delphi-build.json (ver delphi-build.json.example) y los defines del
  equipo de delphi-defines.json (versionado), ambos en la raiz del repo. Defines de la compilacion:
  comunes + modulos.<proyecto> + clientes.<cliente>. Cliente, en orden: -Cliente o "cliente" de
  delphi-build.json; sin ninguno, compilar da RESULTADO: CONFIG (siempre se compila para un cliente
  puntual; -Listar y -Archivos no lo necesitan). No depende de la base activa de mcpFirebird:
  "cliente": "activa" ya no se soporta y, sin -Cliente, da RESULTADO: CONFIG.
  Los .exe y .dcu van a la carpeta "salida" de la config, nunca a VCSN.

  Uso:
    powershell -NoProfile -ExecutionPolicy Bypass -File compilar-delphi.ps1 -Proyecto ventas [-Cliente plenitud] [-Make]
    powershell -NoProfile -ExecutionPolicy Bypass -File compilar-delphi.ps1 -Archivos VCSN\moduloventas\FormX.pas,VCSN\modulofondos\FormY.dfm
    powershell -NoProfile -ExecutionPolicy Bypass -File compilar-delphi.ps1 -Listar

  -Archivos no compila: dice que proyectos compilar. Busca cada unidad (nombre del .pas/.dfm sin
  extension) en las clausulas uses del UsesModulo*.pas ("uses" de cada proyecto) y del .dpr,
  ignorando los {$IFDEF}: ante la duda se compila de mas. Una unidad que no figura en ningun
  UsesModulo (core, frames, unidades auxiliares, aunque este en algun .dpr) devuelve todos los
  proyectos. El propio UsesModuloXxx.pas de un proyecto devuelve solo ese proyecto.

  Salida: resumen con RESULTADO: OK | ERROR | CONFIG, los errores de compilacion y la ruta del log.
  Con RESULTADO: ERROR, una linea "DIAGNOSTICO: ENTORNO ..." por cada F2613 de una unidad que no
  existe en VCSN (falta traerla de JEDI VCS o es de terceros): no es un error del change.
  Exit code: 0 compilo, 1 errores de compilacion, 2 problema de configuracion o de entorno.
#>
param(
  [string]$Proyecto,
  [string]$Cliente,
  [switch]$Make,
  [switch]$Listar,
  [string[]]$Archivos,
  [string]$Config
)

$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
if (-not $Config) { $Config = Join-Path $raiz 'delphi-build.json' }

function Salir-Config([string]$msg) {
  Write-Output "RESULTADO: CONFIG"
  Write-Output $msg
  exit 2
}

function Resolver([string]$ruta) {
  $r = [Environment]::ExpandEnvironmentVariables($ruta)
  if ([IO.Path]::IsPathRooted($r)) { return $r }
  return (Join-Path $raiz $r)
}

if (-not (Test-Path $Config)) {
  Salir-Config "No existe $Config. Copiar delphi-build.json.example a delphi-build.json y completarlo (dcc32, searchPaths, proyectos)."
}

if (-not (Test-Path (Join-Path $raiz 'VCSN'))) {
  Salir-Config "No existe $(Join-Path $raiz 'VCSN'): las fuentes del ERP tienen que estar en la raiz del repo, con N: apuntando ahi. Correr tools\setup-entorno.ps1 (README, Setup inicial)."
}

try {
  $cfg = Get-Content -Raw -Encoding UTF8 $Config | ConvertFrom-Json
} catch {
  Salir-Config "delphi-build.json no es JSON valido: $($_.Exception.Message)"
}

$nombresProyectos = @($cfg.proyectos.PSObject.Properties | ForEach-Object { $_.Name })

$archivoDefines = Join-Path $raiz 'delphi-defines.json'
if (-not (Test-Path $archivoDefines)) { Salir-Config "No existe $archivoDefines (defines por modulo y cliente, versionado)." }
try {
  $defs = Get-Content -Raw -Encoding UTF8 $archivoDefines | ConvertFrom-Json
} catch {
  Salir-Config "delphi-defines.json no es JSON valido: $($_.Exception.Message)"
}
$nombresClientes = @($defs.clientes.PSObject.Properties | ForEach-Object { $_.Name })

# Orden: -Cliente > "cliente" de delphi-build.json; sin default. "activa" (ya no soportado) sin -Cliente = CONFIG.
$origenCliente = 'de -Cliente'
if (-not $Cliente) {
  if ($cfg.cliente -eq 'activa') {
    Salir-Config "cliente: activa ya no se soporta: pone una clave de delphi-defines.json (clientes) en el ""cliente"" de delphi-build.json, o pasa -Cliente. Opciones: $($nombresClientes -join ', ')"
  } elseif ($cfg.cliente) {
    $Cliente = $cfg.cliente; $origenCliente = 'de delphi-build.json'
  } else {
    $origenCliente = 'sin definir'
  }
}

if ($Listar) {
  Write-Output "Proyectos:"
  foreach ($p in $cfg.proyectos.PSObject.Properties) {
    $existe = if (Test-Path (Resolver $p.Value.dpr)) { 'ok' } else { 'NO EXISTE' }
    $usesTxt = '(solo .dpr)'
    if ($p.Value.uses) {
      $usesTxt = "{0} [{1}]" -f $p.Value.uses, $(if (Test-Path (Resolver $p.Value.uses)) { 'ok' } else { 'NO EXISTE' })
    }
    Write-Output ("  {0,-18} {1} [{2}] uses={3}" -f $p.Name, $p.Value.dpr, $existe, $usesTxt)
  }
  $actual = if ($Cliente) { "$Cliente, $origenCliente" } else { $origenCliente }
  Write-Output "Clientes (delphi-defines.json): $($nombresClientes -join ', ') (actual: $actual)"
  exit 0
}

# Unidades nombradas en las clausulas uses de un .pas/.dpr (sin comentarios; las {$IFDEF} se ignoran)
function Unidades-Uses([string]$ruta) {
  $txt = [IO.File]::ReadAllText($ruta, [Text.Encoding]::Default)
  $txt = [regex]::Replace($txt, "'[^'\r\n]*'", "''")
  $txt = [regex]::Replace($txt, '\{[^}]*\}|\(\*.*?\*\)|//[^\r\n]*', ' ', 'Singleline')
  $unidades = @{}
  foreach ($m in [regex]::Matches($txt, '(?is)\buses\b(.*?);')) {
    foreach ($item in ($m.Groups[1].Value -split ',')) {
      $nombre = ($item.Trim() -split '\s+')[0]
      if ($nombre) { $unidades[$nombre.ToLower()] = $true }
    }
  }
  return $unidades
}

if ($Archivos) {
  $Archivos = @($Archivos | ForEach-Object { $_ -split ',' } | Where-Object { $_.Trim() })
  $indice = @()
  foreach ($p in $cfg.proyectos.PSObject.Properties) {
    foreach ($f in @($p.Value.uses, $p.Value.dpr) | Where-Object { $_ }) {
      $ruta = Resolver $f
      if (-not (Test-Path $ruta)) { Salir-Config "No se encuentra '$ruta' (proyectos.$($p.Name))." }
      $indice += [pscustomobject]@{ Proyecto = $p.Name; Fuente = (Split-Path $ruta -Leaf); EsUses = ($f -eq $p.Value.uses); Unidades = (Unidades-Uses $ruta) }
    }
  }
  $elegidos = @()
  $detalle = @()
  foreach ($a in $Archivos) {
    $unidad = [IO.Path]::GetFileNameWithoutExtension($a.Trim())
    # El propio UsesModulo*.pas de un proyecto: solo ese proyecto
    $propios = @($indice | Where-Object { $_.EsUses -and ([IO.Path]::GetFileNameWithoutExtension($_.Fuente) -eq $unidad) })
    if ($propios.Count -gt 0) {
      $elegidos += @($propios | ForEach-Object { $_.Proyecto })
      $detalle += "  $unidad -> " + (($propios | ForEach-Object { "$($_.Proyecto) (es su UsesModulo)" }) -join ', ')
      continue
    }
    $hits = @($indice | Where-Object { $_.Unidades.ContainsKey($unidad.ToLower()) })
    # Solo en .dpr (o en ninguno) = unidad del core que los demas proyectos usan indirectamente: todos
    if (@($hits | Where-Object { $_.EsUses }).Count -gt 0) {
      $elegidos += @($hits | ForEach-Object { $_.Proyecto })
      $detalle += "  $unidad -> " + (($hits | ForEach-Object { "$($_.Proyecto) ($($_.Fuente))" }) -join ', ')
    } else {
      $elegidos += $nombresProyectos
      $detalle += "  $unidad -> no figura en ningun UsesModulo (core o auxiliar): todos los proyectos"
    }
  }
  $elegidos = @($nombresProyectos | Where-Object { $elegidos -contains $_ })
  Write-Output "RESULTADO: OK"
  Write-Output "PROYECTOS: $($elegidos -join ' ')"
  $detalle | ForEach-Object { Write-Output $_ }
  exit 0
}

if (-not $Proyecto) { Salir-Config "Falta -Proyecto. Opciones: $($nombresProyectos -join ', ')" }
$p = $cfg.proyectos.$Proyecto
if (-not $p) { Salir-Config "Proyecto '$Proyecto' no esta en delphi-build.json. Opciones: $($nombresProyectos -join ', ')" }

$dcc32 = Resolver $cfg.dcc32
if (-not (Test-Path $dcc32)) { Salir-Config "No se encuentra dcc32 en '$dcc32' (clave dcc32)." }

$dpr = Resolver $p.dpr
if (-not (Test-Path $dpr)) { Salir-Config "No se encuentra el proyecto '$dpr' (proyectos.$Proyecto.dpr)." }

if (-not $Cliente) {
  Salir-Config "Falta el cliente: pasa -Cliente o pone una clave de delphi-defines.json (clientes) en el ""cliente"" de delphi-build.json. Opciones: $($nombresClientes -join ', ')"
}
if ($nombresClientes -notcontains $Cliente) {
  Salir-Config "Cliente '$Cliente' ($origenCliente) no esta en delphi-defines.json (clientes): agregalo o pasa -Cliente. Opciones: $($nombresClientes -join ', ')"
}
if (@($defs.modulos.PSObject.Properties | ForEach-Object { $_.Name }) -notcontains $Proyecto) {
  Salir-Config "Proyecto '$Proyecto' no esta en delphi-defines.json (modulos). Agregalo (puede ser [])."
}
$listaDefines = @()
foreach ($d in @($defs.comunes) + @($defs.modulos.$Proyecto) + @($defs.clientes.$Cliente)) {
  if ($d -and ($listaDefines -notcontains $d)) { $listaDefines += $d }
}
$defines = $listaDefines -join ';'

$salida = Join-Path (Resolver $cfg.salida) ("{0}-{1}" -f $Proyecto, $Cliente)
$dcuDir = Join-Path $salida 'dcu'
New-Item -ItemType Directory -Force -Path $dcuDir | Out-Null

$rutas = @()
foreach ($s in @($p.searchPaths) + @($cfg.searchPaths)) {
  if ($s) { $rutas += (Resolver $s) }
}

# Library Path del IDE (HKCU\Software\Embarcadero\BDS\<version>\Library\Win32), igual que compila el IDE
if ($cfg.usarLibraryPathIDE) {
  $ver = if ($cfg.versionBDS) { $cfg.versionBDS } else { '18.0' }
  $claveBds = "HKCU:\Software\Embarcadero\BDS\$ver"
  $lib = Get-ItemProperty "$claveBds\Library\Win32" -ErrorAction SilentlyContinue
  if (-not $lib) { Salir-Config "usarLibraryPathIDE: no existe $claveBds\Library\Win32 (versionBDS = $ver)." }
  $bds = (Get-ItemProperty $claveBds -ErrorAction SilentlyContinue).RootDir
  if (-not $bds) { $bds = Split-Path (Split-Path $dcc32 -Parent) -Parent }
  $macros = @{
    'BDS'          = $bds.TrimEnd('\')
    'BDSLIB'       = (Join-Path $bds 'lib')
    'PLATFORM'     = 'Win32'
    'BDSUSERDIR'   = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) "Embarcadero\Studio\$ver")
    'BDSCOMMONDIR' = (Join-Path $env:PUBLIC "Documents\Embarcadero\Studio\$ver")
  }
  foreach ($r in ($lib.'Search Path' -split ';')) {
    $r = $r.Trim()
    if (-not $r) { continue }
    $r = [regex]::Replace($r, '\$\(([^)]+)\)', {
      param($m)
      $k = $m.Groups[1].Value.ToUpper()
      if ($macros.ContainsKey($k)) { $macros[$k] } else { [Environment]::GetEnvironmentVariable($m.Groups[1].Value) }
    })
    if ($r -and ($rutas -notcontains $r)) { $rutas += $r }
  }
}
$faltantes = @($rutas | Where-Object { -not (Test-Path $_) })
$rutasTxt = ($rutas | Where-Object { Test-Path $_ }) -join ';'

$argumentos = @()
$argumentos += $(if ($Make) { '-M' } else { '-B' })
$argumentos += '-Q'
$argumentos += "-E$salida"
$argumentos += "-NU$dcuDir"
if ($cfg.namespaces) { $argumentos += "-NS$($cfg.namespaces)" }
if ($rutasTxt) {
  $argumentos += "-U$rutasTxt"
  $argumentos += "-I$rutasTxt"
  $argumentos += "-R$rutasTxt"
  $argumentos += "-O$rutasTxt"
}
if ($defines) { $argumentos += "-D$defines" }
foreach ($a in @($cfg.argsExtra)) { if ($a) { $argumentos += $a } }
$argumentos += (Split-Path $dpr -Leaf)

$log = Join-Path $salida 'compilar.log'
Push-Location (Split-Path $dpr -Parent)
try {
  $ErrorActionPreference = 'Continue'
  $out = & $dcc32 @argumentos 2>&1 | ForEach-Object { "$_" }
  $codigo = $LASTEXITCODE
} finally {
  Pop-Location
}
$out | Set-Content -Path $log -Encoding UTF8

$errores = @($out | Where-Object { $_ -match '(\bError\b|\bFatal\b)(:| [EF]\d{4})' })
$warnings = @($out | Where-Object { $_ -match '\bWarning\b(:| W\d{4})' })

$ok = ($codigo -eq 0) -and ($errores.Count -eq 0)
Write-Output ("RESULTADO: {0}" -f $(if ($ok) { 'OK' } else { 'ERROR' }))
Write-Output "Proyecto: $Proyecto ($dpr)"
Write-Output "Cliente: $Cliente, $origenCliente [$defines]"
Write-Output "Modo: $(if ($Make) { 'make (-M)' } else { 'build completo (-B)' })"
Write-Output "Exit code dcc32: $codigo | Errores: $($errores.Count) | Warnings: $($warnings.Count)"
if ($faltantes.Count -gt 0) {
  $raices = @($faltantes | ForEach-Object { [IO.Path]::GetPathRoot($_) } | Sort-Object -Unique)
  Write-Output "searchPaths inexistentes (omitidos): $($faltantes.Count), en las raices: $($raices -join ', ') (ver log)"
  Add-Content -Path $log -Value (@('', '--- searchPaths inexistentes ---') + $faltantes) -Encoding UTF8
}
if ($errores.Count -gt 0) {
  Write-Output "--- Errores (max. 50) ---"
  $errores | Select-Object -First 50 | ForEach-Object { Write-Output $_ }
  # F2613 de una unidad que no esta en VCSN: falta en la copia local (entorno), no es error del change
  $vcsn = Join-Path $raiz 'VCSN'
  foreach ($e in $errores) {
    if ($e -match "F2613 Unit '([^']+)' not found") {
      $u = $Matches[1]
      $enVcsn = @(Get-ChildItem -Path $vcsn -Recurse -Filter "$u.pas" -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notlike '*\__history\*' -and $_.FullName -notlike '*\__recovery\*' }).Count -gt 0
      if (-not $enVcsn) {
        Write-Output "DIAGNOSTICO: ENTORNO - la unidad '$u' no existe en VCSN: si es del ERP, traerla de JEDI VCS; si es de terceros, revisar searchPaths. No es un error del change."
      }
    }
  }
}
Write-Output "Log completo: $log"
if ($ok) { exit 0 } else { exit 1 }

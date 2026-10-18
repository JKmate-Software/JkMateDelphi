<#
  Edita o crea archivos Delphi (.pas, .dfm, .dpr, .inc) preservando ANSI Windows-1252 + CRLF
  (skill jkmate-apply). Hace falta porque Edit/Write rechazan archivos no UTF-8.

  El texto viejo y el nuevo se pasan en archivos UTF-8 (escritos con Write en el scratchpad):
  el script los convierte a Windows-1252 y normaliza los saltos de linea a CRLF.

  Uso:
    # Reemplazo exacto (el texto viejo tiene que aparecer exactamente una vez)
    powershell -NoProfile -ExecutionPolicy Bypass -File editar-ansi.ps1 -Archivo VCSN\moduloventas\FichaX.pas -Viejo C:\...\viejo.txt -Nuevo C:\...\nuevo.txt

    # Crear un archivo nuevo desde un borrador UTF-8 (falla si ya existe, salvo -Sobrescribir)
    powershell -NoProfile -ExecutionPolicy Bypass -File editar-ansi.ps1 -Archivo VCSN\moduloventas\FichaX.dfm -Crear -Nuevo C:\...\FichaX.dfm.txt

  Para leer un archivo ANSI con los acentos legibles:
    iconv -f cp1252 -t utf-8 VCSN/moduloventas/FichaX.pas | sed -n '100,140p'

  Exit code: 0 ok, 1 error (nada se escribio).
#>
param(
  [Parameter(Mandatory = $true)][string]$Archivo,
  [string]$Viejo,
  [string]$Nuevo,
  [switch]$Crear,
  [switch]$Sobrescribir
)

$ErrorActionPreference = 'Stop'
$ansi = [Text.Encoding]::GetEncoding(1252)
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Fallar([string]$msg) { Write-Output "ERROR: $msg"; exit 1 }

function Leer-Borrador([string]$ruta, [string]$nombre) {
  if (-not $ruta) { Fallar "Falta -$nombre." }
  if (-not (Test-Path $ruta)) { Fallar "No existe el borrador -$nombre '$ruta'." }
  $t = [IO.File]::ReadAllText((Resolve-Path $ruta).Path, $utf8)
  if ($t.Length -gt 0 -and $t[0] -eq [char]0xFEFF) { $t = $t.Substring(1) }
  return ($t -replace "`r`n", "`n") -replace "`n", "`r`n"
}

function Validar-Ansi([string]$texto, [string]$nombre) {
  $ida = $ansi.GetString($ansi.GetBytes($texto))
  if ($ida -ne $texto) {
    for ($i = 0; $i -lt $texto.Length; $i++) {
      if ($ida[$i] -ne $texto[$i]) {
        Fallar ("-$nombre tiene un caracter que no existe en Windows-1252 (U+{0:X4}) en la posicion {1}. Usar ASCII (-> en vez de flechas, comillas rectas, guion simple)." -f [int]$texto[$i], $i)
      }
    }
  }
}

$esDfm = $Archivo -match '\.dfm$'
$nuevoTxt = Leer-Borrador $Nuevo 'Nuevo'
Validar-Ansi $nuevoTxt 'Nuevo'
if ($esDfm -and ($nuevoTxt -match '[^\x00-\x7F]')) {
  Fallar "-Nuevo tiene caracteres no ASCII y el destino es un .dfm: escribirlos como #nnn fuera de las comillas ('Descripci'#243'n')."
}

if ($Crear) {
  if ((Test-Path $Archivo) -and -not $Sobrescribir) { Fallar "'$Archivo' ya existe. Usar reemplazo exacto, o -Sobrescribir si de verdad hay que pisarlo." }
  $dir = Split-Path $Archivo -Parent
  if ($dir -and -not (Test-Path $dir)) { Fallar "No existe la carpeta '$dir'." }
  if (Test-Path $Archivo) {
    if ((Get-Item $Archivo).IsReadOnly) { Fallar "'$Archivo' es de solo lectura (no tomado): el desarrollador tiene que hacer el Check Out en JEDI VCS." }
  }
  if (-not $nuevoTxt.EndsWith("`r`n")) { $nuevoTxt += "`r`n" }
  $destino = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Archivo)
  [IO.File]::WriteAllBytes($destino, $ansi.GetBytes($nuevoTxt))
  $lineas = ($nuevoTxt -split "`r`n").Count - 1
  Write-Output "OK: creado $Archivo ($lineas lineas, Windows-1252 + CRLF)"
  exit 0
}

if (-not (Test-Path $Archivo)) { Fallar "No existe '$Archivo'. Para crearlo, usar -Crear." }
$item = Get-Item $Archivo
if ($item.IsReadOnly) { Fallar "'$Archivo' es de solo lectura (no tomado): el desarrollador tiene que hacer el Check Out en JEDI VCS." }

$bytes = [IO.File]::ReadAllBytes($item.FullName)
if ($esDfm -and $bytes.Length -ge 3 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0x0A -and $bytes[2] -eq 0x00) {
  Fallar "'$Archivo' es un DFM binario: convertirlo a texto desde el IDE antes de editarlo."
}
$contenido = $ansi.GetString($bytes)

$viejoTxt = Leer-Borrador $Viejo 'Viejo'
if ($viejoTxt.Length -eq 0) { Fallar "-Viejo esta vacio." }
Validar-Ansi $viejoTxt 'Viejo'

$pos = $contenido.IndexOf($viejoTxt, [StringComparison]::Ordinal)
if ($pos -lt 0) {
  # reintento tolerando un salto de linea final distinto en el borrador
  $alt = $viejoTxt.TrimEnd("`r", "`n")
  $pos = $contenido.IndexOf($alt, [StringComparison]::Ordinal)
  if ($pos -ge 0 -and $alt.Length -gt 0) {
    $viejoTxt = $alt
    $nuevoTxt = $nuevoTxt.TrimEnd("`r", "`n")
  } else {
    Fallar "El texto -Viejo no aparece en '$Archivo'. Copiarlo exacto (con iconv para ver los acentos) o elegir un tramo sin acentos."
  }
}
$otra = $contenido.IndexOf($viejoTxt, $pos + 1, [StringComparison]::Ordinal)
if ($otra -ge 0) { Fallar "El texto -Viejo aparece mas de una vez en '$Archivo': ampliarlo para que sea unico." }

$resultado = $contenido.Substring(0, $pos) + $nuevoTxt + $contenido.Substring($pos + $viejoTxt.Length)
[IO.File]::WriteAllBytes($item.FullName, $ansi.GetBytes($resultado))
$linea = ($contenido.Substring(0, $pos) -split "`n").Count
Write-Output "OK: reemplazo en $Archivo a partir de la linea $linea (Windows-1252 + CRLF)"
exit 0

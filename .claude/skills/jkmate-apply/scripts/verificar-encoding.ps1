<#
  Verifica que archivos Delphi (.pas, .dfm, .dpr, .inc) sigan en ANSI Windows-1252 + CRLF
  despues de editarlos (skill jkmate-apply).

  Uso:
    powershell -NoProfile -ExecutionPolicy Bypass -File verificar-encoding.ps1 VCSN\moduloventas\FichaX.pas VCSN\moduloventas\FichaX.dfm

  Chequeos:
    ERROR  BOM UTF-8 al inicio.
    ERROR  Saltos de linea LF sin CR.
    ERROR  (.dfm) bytes > 127: en un DFM los no-ASCII se escriben como #nnn fuera de las comillas.
    AVISO  Secuencias UTF-8 multibyte validas (p. ej. C3 B3 en UTF-8): casi seguro el archivo
           se guardo en UTF-8 por error y los acentos van a verse mal en el IDE.
  Exit code: 0 sin errores, 1 con errores.
#>
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Archivos)

$hayErrores = $false
foreach ($a in $Archivos) {
  if (-not (Test-Path $a)) { Write-Output "ERROR  $a : no existe"; $hayErrores = $true; continue }
  $b = [IO.File]::ReadAllBytes((Resolve-Path $a).Path)
  $esDfm = $a -match '\.dfm$'
  $errores = New-Object System.Collections.Generic.List[string]
  $avisos = New-Object System.Collections.Generic.List[string]

  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) {
    $errores.Add('BOM UTF-8 al inicio')
  }
  if ($esDfm -and $b.Length -ge 3 -and $b[0] -eq 0xFF -and $b[1] -eq 0x0A -and $b[2] -eq 0x00) {
    Write-Output "AVISO  $a : DFM binario, no se verifica"
    continue
  }

  $linea = 1
  $lfSolos = New-Object System.Collections.Generic.List[int]
  $altos = New-Object System.Collections.Generic.List[int]
  $utf8 = New-Object System.Collections.Generic.List[int]
  for ($i = 0; $i -lt $b.Length; $i++) {
    $c = $b[$i]
    if ($c -eq 0x0A) {
      if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { if ($lfSolos.Count -lt 10) { $lfSolos.Add($linea) } }
      $linea++
      continue
    }
    if ($c -gt 127) {
      if ($esDfm -and $altos.Count -lt 10 -and -not $altos.Contains($linea)) { $altos.Add($linea) }
      # secuencia UTF-8 de 2 o 3 bytes bien formada
      $n = 0
      if ($c -ge 0xC2 -and $c -le 0xDF) { $n = 1 } elseif ($c -ge 0xE0 -and $c -le 0xEF) { $n = 2 }
      if ($n -gt 0 -and ($i + $n) -lt $b.Length) {
        $valida = $true
        for ($k = 1; $k -le $n; $k++) { if ($b[$i + $k] -lt 0x80 -or $b[$i + $k] -gt 0xBF) { $valida = $false } }
        if ($valida) {
          if ($utf8.Count -lt 10 -and -not $utf8.Contains($linea)) { $utf8.Add($linea) }
          $i += $n
        }
      }
    }
  }
  if ($lfSolos.Count -gt 0) { $errores.Add("LF sin CR en lineas: $($lfSolos -join ', ')") }
  if ($altos.Count -gt 0) { $errores.Add("bytes > 127 en DFM (usar #nnn) en lineas: $($altos -join ', ')") }
  if ($utf8.Count -gt 0) { $avisos.Add("posible texto UTF-8 en lineas: $($utf8 -join ', ')") }

  if ($errores.Count -eq 0 -and $avisos.Count -eq 0) {
    Write-Output "OK     $a"
  } else {
    foreach ($e in $errores) { Write-Output "ERROR  $a : $e" }
    foreach ($w in $avisos) { Write-Output "AVISO  $a : $w" }
    if ($errores.Count -gt 0) { $hayErrores = $true }
  }
}
if ($hayErrores) { exit 1 } else { exit 0 }

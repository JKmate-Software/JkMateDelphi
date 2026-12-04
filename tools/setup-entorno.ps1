<#
.SYNOPSIS
  Inicializa o actualiza el entorno de trabajo de un checkout de JkMateDelphi (OpenSpec + skills
  sobre el ERP Delphi JKMate).

.DESCRIPTION
  Automatiza el "Setup inicial" del README:
    - requisitos (git, gh, node, CLI claude) y los tests del hook de encoding
    - git pull --ff-only del repo (modo Actualizar)
    - fuentes del ERP en <repo>\VCSN (carpeta real, no junction) y N: apuntando ahi
    - fork mcpFirebird, en cualquier modo: compilado del ultimo GitHub Release + npm ci --omit=dev
      (o, si la carpeta es un clon con .git, git pull + npm install + npm run build), version minima
    - .env (DEV_INITIALS, JKMATE_COD_DESARROLLADOR), registro de bases + hardlink en .config-local\, .mcp.json (server
      firebird), .firebird-activa y enabledMcpjsonServers en .claude\settings.local.json
    - delphi-build.json (dcc32, .dpr de cada proyecto, cliente) y las unidades del Library Path del IDE
    - variables de usuario con passwords (se piden ocultas, nunca se escriben en archivos)
    - plugin convenciones-jkmate

  Es idempotente: solo toca lo que falta o difiere, y cada cambio pide confirmacion (salvo -Si).
  Nunca mueve VCSN ni cambia las unidades subst: si faltan o apuntan a otro lado, deja las
  indicaciones (con las rutas de esta maquina) en "Pasos manuales" y sigue con el resto.

  Modos:
    Inicializar  crea lo que falta.
    Actualizar   ademas trae commits nuevos del repo y actualiza marketplace/plugin.
    mcpFirebird se pone al dia con su ultimo release (o sus commits nuevos, si es un clon) en los dos.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File D:\Desarrollo\Delphi\tools\setup-entorno.ps1 -Modo Inicializar

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File D:\Desarrollo\Delphi\tools\setup-entorno.ps1 -SoloVerificar
#>
[CmdletBinding()]
param(
    [ValidateSet('Inicializar', 'Actualizar')]
    [string]$Modo = 'Actualizar',

    # Raiz del clon. Por defecto, la carpeta padre de tools\.
    [string]$RepoPath,

    # Carpeta del fork mcpFirebird (compilado del release, o clon con .git para quien lo desarrolla).
    # Por defecto, la que ya usa .mcp.json o <padre del repo>\_Repos\mcpFirebird.
    [string]$McpFirebirdPath,

    # Registro de bases. Por defecto, el que ya usa .mcp.json o %USERPROFILE%\.jkmate\bases-firebird.json.
    [string]$RegistroBases,

    # DEV_INITIALS para un .env nuevo (si falta, se pregunta).
    [string]$Iniciales,

    # JKMATE_COD_DESARROLLADOR para .env, si esta vacio (si falta, se pregunta).
    [string]$CodDesarrollador,

    [switch]$SinPlugin,

    # Solo informa que haria, sin cambiar nada.
    [switch]$SoloVerificar,

    # Aplica los cambios sin pedir confirmacion uno por uno (las passwords y los datos se piden igual).
    [switch]$Si
)

$ErrorActionPreference = 'Stop'

$McpFirebirdRepo = 'JKmate-Software/mcpFirebird'
$McpFirebirdMinimo = [version]'2.10.0'
$Marketplace = 'Jk3PluginClaude'
$MarketplaceRepo = 'JKmate-Software/Jk3-plugin-claude'
$Plugin = 'convenciones-jkmate@Jk3PluginClaude'
$ServerFirebird = 'firebird'

$script:Cambios = New-Object System.Collections.Generic.List[string]
$script:Pendientes = New-Object System.Collections.Generic.List[string]
$script:Omitidos = New-Object System.Collections.Generic.List[string]
$script:Avisos = New-Object System.Collections.Generic.List[string]
$script:Errores = New-Object System.Collections.Generic.List[string]
$script:PasosVcsn = New-Object System.Collections.Generic.List[string]
$script:ReiniciarSesion = $false

# --- Helpers ---------------------------------------------------------------------------------

function Escribir-Seccion([string]$Titulo) {
    Write-Host ''
    Write-Host "== $Titulo ==" -ForegroundColor Cyan
}

function Ok([string]$Mensaje) { Write-Host "  [ok] $Mensaje" -ForegroundColor Green }

function Aviso([string]$Mensaje) {
    Write-Host "  [!] $Mensaje" -ForegroundColor Yellow
    $script:Avisos.Add($Mensaje)
}

function Falla([string]$Mensaje) {
    Write-Host "  [x] $Mensaje" -ForegroundColor Red
    $script:Errores.Add($Mensaje)
}

# Ejecuta un cambio segun el modo: -SoloVerificar lo anota, sin -Si pide confirmacion.
# Devuelve $true solo si el cambio se aplico sin errores.
function Aplicar([string]$Descripcion, [scriptblock]$Accion) {
    if ($SoloVerificar) {
        Write-Host "  [pendiente] $Descripcion" -ForegroundColor DarkYellow
        $script:Pendientes.Add($Descripcion)
        return $false
    }
    if (-not $Si) {
        $r = Read-Host "  $Descripcion? (s/N)"
        if ($r -notmatch '^[sSyY]') {
            Write-Host "  [omitido] $Descripcion"
            $script:Omitidos.Add($Descripcion)
            return $false
        }
    }
    try {
        & $Accion | Out-Host
        Write-Host "  [hecho] $Descripcion" -ForegroundColor Green
        $script:Cambios.Add($Descripcion)
        return $true
    } catch {
        Falla "$Descripcion -> $($_.Exception.Message)"
        return $false
    }
}

# Corre un ejecutable capturando stdout+stderr, sin cortar el script si falla.
function Probar-Nativo([string]$Exe, [string[]]$Argumentos) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $salida = & $Exe @Argumentos 2>&1 | ForEach-Object { "$_" } | Out-String
        return [pscustomobject]@{ Codigo = $LASTEXITCODE; Salida = $salida.Trim() }
    } catch {
        return [pscustomobject]@{ Codigo = -1; Salida = $_.Exception.Message }
    } finally {
        $ErrorActionPreference = $prev
    }
}

# Corre un ejecutable mostrando su salida; lanza si termina con codigo distinto de 0.
function Invocar-Nativo([string]$Exe, [string[]]$Argumentos) {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $Exe @Argumentos | Out-Host
        $codigo = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    if ($codigo -ne 0) { throw "$Exe $($Argumentos -join ' ') termino con codigo $codigo" }
}

function Leer-Json([string]$Ruta) {
    return (Get-Content -Raw -Encoding UTF8 -LiteralPath $Ruta | ConvertFrom-Json)
}

# UTF-8 sin BOM: node (mcpFirebird) y Claude Code leen estos archivos.
function Escribir-Texto([string]$Ruta, [string]$Texto) {
    $dir = Split-Path -Parent $Ruta
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [IO.File]::WriteAllText($Ruta, $Texto.TrimEnd() + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
}

function Escribir-Json([string]$Ruta, $Objeto) {
    Escribir-Texto $Ruta ($Objeto | ConvertTo-Json -Depth 20)
}

function Normalizar-Ruta([string]$Ruta) {
    return [IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($Ruta)).TrimEnd('\')
}

function Dentro-De([string]$Ruta, [string]$Base) {
    $p = Normalizar-Ruta $Ruta
    $b = Normalizar-Ruta $Base
    return ($p -ieq $b) -or $p.StartsWith($b + '\', [StringComparison]::OrdinalIgnoreCase)
}

# Rutas relativas de delphi-build.json: se resuelven desde la raiz del repo (como compilar-delphi.ps1).
function Resolver-Repo([string]$Ruta) {
    $r = [Environment]::ExpandEnvironmentVariables($Ruta)
    if ([IO.Path]::IsPathRooted($r)) { return $r }
    return (Join-Path $RepoPath $r)
}

function Leer-Env([string]$Ruta) {
    $h = [ordered]@{}
    foreach ($l in Get-Content -LiteralPath $Ruta -Encoding UTF8) {
        if ($l -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=(.*)$') { $h[$Matches[1]] = $Matches[2].Trim() }
    }
    return $h
}

# Unidades subst de la sesion: 'N:' -> 'D:\Desarrollo\Delphi\VCSN'.
function Leer-Substs {
    $h = @{}
    foreach ($l in ((Probar-Nativo subst @()).Salida -split "`r?`n")) {
        if ($l -match '^([A-Za-z]):\\: => (.+)$') { $h[$Matches[1].ToUpper() + ':'] = $Matches[2].Trim() }
    }
    return $h
}

function Probar-Puerto([string]$Equipo, [int]$Puerto) {
    $cliente = New-Object System.Net.Sockets.TcpClient
    try {
        $intento = $cliente.BeginConnect($Equipo, $Puerto, $null, $null)
        if (-not $intento.AsyncWaitHandle.WaitOne(2000)) { return $false }
        $cliente.EndConnect($intento)
        return $true
    } catch {
        return $false
    } finally {
        $cliente.Close()
    }
}

# git fetch + pull --ff-only si hay commits nuevos. Devuelve $true si trajo commits.
function Sincronizar-Clon([string]$Ruta, [string]$Nombre) {
    $r = Probar-Nativo git @('-C', $Ruta, 'fetch', '--quiet')
    if ($r.Codigo -ne 0) { Aviso "${Nombre}: git fetch fallo ($($r.Salida))"; return $false }
    $upstream = Probar-Nativo git @('-C', $Ruta, 'rev-parse', '--abbrev-ref', '@{u}')
    if ($upstream.Codigo -ne 0) { Aviso "${Nombre}: la rama actual no tiene upstream, no se actualiza."; return $false }
    $conteo = (Probar-Nativo git @('-C', $Ruta, 'rev-list', '--left-right', '--count', 'HEAD...@{u}')).Salida -split '\s+'
    $adelante = [int]$conteo[0]
    $atras = [int]$conteo[1]
    $sucios = @((Probar-Nativo git @('-C', $Ruta, 'status', '--porcelain')).Salida -split "`r?`n" | Where-Object { $_ }).Count
    if ($atras -eq 0) {
        Ok "$Nombre al dia con $($upstream.Salida) ($adelante commit(s) locales sin pushear, $sucios archivo(s) con cambios)"
        return $false
    }
    if ($sucios -gt 0) {
        Aviso "$Nombre tiene $sucios archivo(s) con cambios sin commitear: el pull --ff-only se frena si alguno choca con lo que viene."
    }
    if ($adelante -gt 0) {
        Aviso "$Nombre tiene $adelante commit(s) locales y $atras remotos: no es fast-forward, hace el pull/rebase a mano."
        return $false
    }
    return (Aplicar "Traer $atras commit(s) nuevos en $Nombre (git pull --ff-only)" {
        Invocar-Nativo git @('-C', $Ruta, 'pull', '--ff-only')
    })
}

function Arg-Server($Server, [string]$Indice) {
    # Devuelve el arg que sigue a $Indice (ej. '--bases'), o el primero si $Indice es vacio.
    if (-not $Server -or -not $Server.args) { return $null }
    $a = @($Server.args)
    if (-not $Indice) { return $a[0] }
    $i = [array]::IndexOf($a, $Indice)
    if ($i -ge 0 -and $i + 1 -lt $a.Count) { return $a[$i + 1] }
    return $null
}

# Arma en PasosVcsn las indicaciones para dejar las fuentes en <repo>\VCSN con N: apuntando ahi.
# $Origen: donde estan hoy las fuentes (destino actual de N:), o vacio si no se sabe.
function Indicar-Unificacion([string]$Origen, [bool]$Mover, $Substs) {
    $p = $script:PasosVcsn
    $p.Add("Acuerdo del equipo: las fuentes del ERP van en $Vcsn (carpeta real, no junction) y N: apunta ahi.")
    $p.Add('  1. Cerrar Delphi y el cliente de JEDI VCS.')
    if ($Mover) {
        if (-not $Origen) {
            $p.Add("  2. Mover la carpeta de fuentes del ERP (la que usa N:) a $Vcsn.")
        } elseif ((Split-Path -Qualifier $Origen) -ieq (Split-Path -Qualifier $Vcsn)) {
            $p.Add("  2. Mover la carpeta (mismo disco: es un renombre, no copia nada):")
            $p.Add("       Move-Item -LiteralPath '$Origen' -Destination '$Vcsn'")
        } else {
            $p.Add("  2. Mover la carpeta (otro disco: copia y borra el origen, conservando el solo lectura):")
            $p.Add("       robocopy '$Origen' '$Vcsn' /E /MOVE /COPY:DAT /DCOPY:T")
        }
    } else {
        $p.Add("  2. Confirmar que $Vcsn tiene la version de trabajo (los cambios sin Check In de $Origen")
        $p.Add('     no pueden quedar afuera); la carpeta vieja deja de usarse.')
    }
    $p.Add('  3. Volver a apuntar las unidades:')
    $p.Add("       subst N: /D ; subst N: '$Vcsn'")
    if ($Origen) {
        foreach ($u in ($Substs.Keys | Sort-Object)) {
            if ($u -eq 'N:' -or -not (Dentro-De $Substs[$u] $Origen)) { continue }
            $nuevo = $Vcsn + (Normalizar-Ruta $Substs[$u]).Substring((Normalizar-Ruta $Origen).Length)
            $p.Add("       subst $u /D ; subst $u '$nuevo'")
        }
    }
    $p.Add('  4. Cambiar las mismas rutas donde se montan las unidades al iniciar Windows (.bat de inicio,')
    $p.Add('     tarea programada o la clave DOS Devices del registro), para que no vuelvan a la ruta vieja.')
    $p.Add('  5. Abrir Delphi y JEDI VCS: siguen trabajando sobre N:, no hace falta tocar nada mas.')
    $p.Add('  Despues, volver a correr este script.')
}

function Mostrar-Resumen {
    Escribir-Seccion 'Resumen'
    $listas = @(
        @{ Titulo = 'Cambios aplicados'; Items = $script:Cambios; Color = 'Green' },
        @{ Titulo = 'Pendientes (corrida con -SoloVerificar)'; Items = $script:Pendientes; Color = 'DarkYellow' },
        @{ Titulo = 'Omitidos'; Items = $script:Omitidos; Color = 'Gray' },
        @{ Titulo = 'Avisos'; Items = $script:Avisos; Color = 'Yellow' },
        @{ Titulo = 'Errores'; Items = $script:Errores; Color = 'Red' }
    )
    foreach ($l in $listas) {
        if ($l.Items.Count -eq 0) { continue }
        Write-Host "$($l.Titulo):" -ForegroundColor $l.Color
        foreach ($i in $l.Items) { Write-Host "  - $i" }
    }
    if (($script:Cambios.Count + $script:Pendientes.Count + $script:Avisos.Count + $script:Errores.Count) -eq 0) {
        Write-Host 'Todo en orden, no hizo falta cambiar nada.' -ForegroundColor Green
    }

    Write-Host ''
    Write-Host 'Pasos manuales:' -ForegroundColor Cyan
    if ($script:PasosVcsn.Count -gt 0) {
        Write-Host '  - Fuentes del ERP (VCSN):' -ForegroundColor Yellow
        foreach ($l in $script:PasosVcsn) { Write-Host "    $l" }
    }
    if ($script:ReiniciarSesion) {
        Write-Host '  - Reiniciar VS Code / Claude Code para que tome .mcp.json, las variables de entorno y el plugin.'
    }
    Write-Host "  - En Claude Code, /mcp: tiene que figurar conectado $ServerFirebird; list-databases muestra las bases"
    Write-Host '    y SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE responde contra la base activa.'
    $cli = 'honduras'
    if ($script:ClienteBuild) { $cli = $script:ClienteBuild }
    Write-Host '  - Prueba de compilacion (tiene que terminar en RESULTADO: OK):'
    Write-Host "    powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\compilar-delphi.ps1 -Proyecto compras -Cliente $cli"
    Write-Host '  - Si todavia no lo hiciste, autorizar los conectores tickets-jkmate-mcp y conocimiento-jkmate-mcp'
    Write-Host '    en la configuracion de conectores de claude.ai.'
    Write-Host '  - Abrir Claude Code siempre desde la raiz del repo, no desde VCSN.'
}

function Terminar {
    Mostrar-Resumen
    if ($script:Errores.Count -gt 0) { exit 1 }
    exit 0
}

# --- 0. Repo ---------------------------------------------------------------------------------

if (-not $RepoPath) { $RepoPath = Split-Path -Parent $PSScriptRoot }
$RepoPath = Normalizar-Ruta $RepoPath
$Vcsn = Join-Path $RepoPath 'VCSN'

Escribir-Seccion "Entorno (modo $Modo)"
if ($SoloVerificar) { Write-Host '  Corrida de solo verificacion: no se cambia nada.' }
if (-not (Test-Path -LiteralPath (Join-Path $RepoPath 'openspec\config.yaml'))) {
    Falla "$RepoPath no parece un checkout de JkMateDelphi (falta openspec\config.yaml). Pasa -RepoPath."
    Terminar
}
Ok "Repo: $RepoPath"

# --- 1. Requisitos ---------------------------------------------------------------------------

Escribir-Seccion 'Requisitos'
foreach ($c in @('git', 'gh', 'node')) {
    if (Get-Command $c -ErrorAction SilentlyContinue) { Ok "$c instalado" } else { Falla "Falta $c en el PATH." }
}
$hayNode = [bool](Get-Command node -ErrorAction SilentlyContinue)
if ($hayNode) {
    $vNode = [version]((Probar-Nativo node @('--version')).Salida.TrimStart('v'))
    if ($vNode.Major -lt 18) { Falla "Node $vNode es viejo: se necesita 18 o superior." } else { Ok "Node $vNode" }
}
if (Get-Command gh -ErrorAction SilentlyContinue) {
    if ((Probar-Nativo gh @('auth', 'status')).Codigo -eq 0) { Ok 'gh autenticado' } else { Falla 'gh no esta autenticado: corre gh auth login.' }
}
$hayClaude = [bool](Get-Command claude -ErrorAction SilentlyContinue)
if ($hayClaude) { Ok 'Claude Code CLI instalado' } else { Aviso 'No encontre el CLI claude en el PATH: se saltea el paso del plugin.' }
if ($script:Errores.Count -gt 0) { Terminar }

# --- 2. Git ----------------------------------------------------------------------------------

Escribir-Seccion 'Repo JkMateDelphi'
if (-not (Test-Path -LiteralPath (Join-Path $RepoPath '.git'))) {
    Aviso "$RepoPath no es un clon de git: clonalo con gh repo clone JKmate-Software/JkMateDelphi."
} else {
    $remoto = (Probar-Nativo git @('-C', $RepoPath, 'remote', 'get-url', 'origin')).Salida
    if ($remoto -notmatch 'JkMateDelphi') { Aviso "El origin de $RepoPath es '$remoto', no JkMateDelphi." }
    if ($Modo -eq 'Actualizar') {
        $antes = (Probar-Nativo git @('-C', $RepoPath, 'rev-parse', 'HEAD')).Salida
        if (Sincronizar-Clon $RepoPath 'JkMateDelphi') {
            $cambioScript = (Probar-Nativo git @('-C', $RepoPath, 'diff', '--name-only', $antes, 'HEAD', '--', 'tools/setup-entorno.ps1')).Salida
            if ($cambioScript) { Aviso 'El pull trajo una version nueva de este script: volve a correrlo para aplicar sus pasos nuevos.' }
        }
    } else {
        Ok 'Modo Inicializar: no se trae nada del remoto.'
    }
}

# --- 3. Fuentes del ERP (VCSN) y N: ----------------------------------------------------------

Escribir-Seccion 'Fuentes del ERP (VCSN)'
$substs = Leer-Substs
$destinoN = $substs['N:']
$hayVcsn = Test-Path -LiteralPath $Vcsn -PathType Container

if (-not $hayVcsn) {
    Falla "No existe ${Vcsn}: los skills y scripts buscan las fuentes del ERP ahi (ver Pasos manuales)."
    Indicar-Unificacion $destinoN $true $substs
} else {
    $item = Get-Item -LiteralPath $Vcsn -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        Aviso "$Vcsn es un junction o symlink (-> $($item.Target)): el acuerdo es la carpeta real, las busquedas del agente pueden no entrar."
    }
    if (Test-Path -LiteralPath (Join-Path $Vcsn 'MiAccesoDb.pas')) {
        Ok "Fuentes en $Vcsn"
    } else {
        Aviso "No encontre MiAccesoDb.pas en ${Vcsn}: revisa que sea la carpeta de trabajo de JEDI VCS."
    }
    if ((Probar-Nativo git @('-C', $RepoPath, 'check-ignore', '-q', 'VCSN/MiAccesoDb.pas')).Codigo -ne 0) {
        Falla 'git no ignora VCSN/: revisa .gitignore (VCSN trae certificados y .ini de conexion, nunca va a git).'
    }

    if (-not $destinoN) {
        Falla "N: no esta montada: el IDE y JEDI VCS la usan (ver Pasos manuales)."
        Indicar-Unificacion $null $false $substs
    } elseif ((Normalizar-Ruta $destinoN) -ieq (Normalizar-Ruta $Vcsn)) {
        Ok "N: -> $Vcsn"
    } else {
        Falla "N: apunta a $destinoN y no a ${Vcsn}: el agente editaria una copia que el IDE y JEDI VCS no ven (ver Pasos manuales)."
        Indicar-Unificacion $destinoN $false $substs
    }
}

# --- 4. mcpFirebird --------------------------------------------------------------------------

$mcpPath = Join-Path $RepoPath '.mcp.json'
$mcpActual = $null
if (Test-Path -LiteralPath $mcpPath) {
    try { $mcpActual = Leer-Json $mcpPath } catch { Falla ".mcp.json no es JSON valido: $($_.Exception.Message)" }
}
$serverActual = $null
if ($mcpActual -and $mcpActual.mcpServers) { $serverActual = $mcpActual.mcpServers.$ServerFirebird }

Escribir-Seccion 'Fork mcpFirebird'
if (-not $McpFirebirdPath) {
    $cliActual = Arg-Server $serverActual ''
    if ($cliActual -and $cliActual -match 'dist[\\/]cli\.js$') { $McpFirebirdPath = Split-Path -Parent (Split-Path -Parent $cliActual) }
}
if (-not $McpFirebirdPath) { $McpFirebirdPath = Join-Path (Split-Path -Parent $RepoPath) '_Repos\mcpFirebird' }
$McpFirebirdPath = Normalizar-Ruta $McpFirebirdPath
$cli = Join-Path $McpFirebirdPath 'dist\cli.js'

$sinDeps = -not (Test-Path -LiteralPath (Join-Path $McpFirebirdPath 'node_modules'))
$pkgFork = Join-Path $McpFirebirdPath 'package.json'
if (-not (Test-Path -LiteralPath (Join-Path $McpFirebirdPath '.git'))) {
    # Compilado del ultimo GitHub Release (zip con dist/ y package.json): sin fuente ni build local.
    # Quien desarrolla el MCP clona el repo a mano en esta carpeta y cae en la rama de abajo.
    # El ultimo release se consulta en cualquier modo: el MCP se mantiene al dia aunque se corra Inicializar.
    $vLocal = if (Test-Path -LiteralPath $pkgFork) { [version](Leer-Json $pkgFork).version } else { $null }
    $ultimo = Probar-Nativo gh @('release', 'view', '-R', $McpFirebirdRepo, '--json', 'tagName', '--jq', '.tagName')
    if ($ultimo.Codigo -ne 0 -or -not $ultimo.Salida) {
        Aviso "mcpFirebird: no se pudo consultar el ultimo release de $McpFirebirdRepo ($($ultimo.Salida))."
    } else {
        $tag = $ultimo.Salida
        $vUltimo = [version]$tag.TrimStart('v')
        if (-not $vLocal -or $vLocal -lt $vUltimo) {
            $desc = if ($vLocal) { "Actualizar mcpFirebird $vLocal -> $vUltimo" } else { "Instalar mcpFirebird $vUltimo" }
            $instalado = Aplicar "$desc desde el release $tag en $McpFirebirdPath (+ npm ci --omit=dev)" {
                $tmp = Join-Path ([IO.Path]::GetTempPath()) "mcpFirebird-$([guid]::NewGuid().ToString('N'))"
                try {
                    Invocar-Nativo gh @('release', 'download', $tag, '-R', $McpFirebirdRepo, '--pattern', '*.zip', '--dir', $tmp)
                    $zip = Get-ChildItem -LiteralPath $tmp -Filter '*.zip' | Select-Object -First 1
                    Expand-Archive -LiteralPath $zip.FullName -DestinationPath (Join-Path $tmp 'zip')
                    # dist\ se reemplaza entero: no quedan archivos que la version nueva ya no trae.
                    $dist = Join-Path $McpFirebirdPath 'dist'
                    if (Test-Path -LiteralPath $dist) { Remove-Item -LiteralPath $dist -Recurse -Force }
                    New-Item -ItemType Directory -Force -Path $McpFirebirdPath | Out-Null
                    Copy-Item -Path (Join-Path $tmp 'zip\*') -Destination $McpFirebirdPath -Recurse -Force
                    Push-Location $McpFirebirdPath
                    try { Invocar-Nativo 'npm.cmd' @('ci', '--omit=dev') } finally { Pop-Location }
                } finally {
                    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
            if ($instalado) { $script:ReiniciarSesion = $true; $sinDeps = $false }
        } else {
            Ok "mcpFirebird al dia con el ultimo release ($tag)"
        }
    }
    if ($vLocal -and $sinDeps) {
        if (Aplicar "Instalar dependencias de mcpFirebird (npm ci --omit=dev en $McpFirebirdPath)" {
                Push-Location $McpFirebirdPath
                try { Invocar-Nativo 'npm.cmd' @('ci', '--omit=dev') } finally { Pop-Location }
            }) { $script:ReiniciarSesion = $true }
    }
} else {
    # Clon con fuente: se actualiza (en cualquier modo) y compila localmente.
    $traido = Sincronizar-Clon $McpFirebirdPath 'mcpFirebird'
    $sinBuild = -not (Test-Path -LiteralPath $cli) -or $sinDeps
    if ($traido -or $sinBuild) {
        $compilado = Aplicar "Compilar mcpFirebird (npm install + npm run build en $McpFirebirdPath)" {
            Push-Location $McpFirebirdPath
            try {
                Invocar-Nativo 'npm.cmd' @('install')
                Invocar-Nativo 'npm.cmd' @('run', 'build')
            } finally {
                Pop-Location
            }
        }
        if ($compilado) { $script:ReiniciarSesion = $true }
    }
}
if (Test-Path -LiteralPath $pkgFork) {
    $vFork = [version](Leer-Json $pkgFork).version
    if ($vFork -lt $McpFirebirdMinimo) {
        Aviso "mcpFirebird $vFork es anterior a $McpFirebirdMinimo (el modo registro, --bases/--activa, lo necesita)."
    } else {
        Ok "mcpFirebird $vFork"
    }
}
if (Test-Path -LiteralPath $cli) { Ok "Compilado: $cli" } else { Aviso "Falta $cli (sin compilar)." }

# --- 5. .env ---------------------------------------------------------------------------------

Escribir-Seccion '.env'
$envPath = Join-Path $RepoPath '.env'
$envEjemplo = Join-Path $RepoPath '.env.example'
if (-not (Test-Path -LiteralPath $envPath)) {
    if (-not $Iniciales -and -not $SoloVerificar) {
        $Iniciales = Read-Host '  Iniciales del desarrollador para DEV_INITIALS (minuscula, sin puntos, ej. ap)'
    }
    if ($SoloVerificar) {
        Aplicar 'Crear .env desde .env.example con DEV_INITIALS' {} | Out-Null
    } elseif ($Iniciales -cnotmatch '^[a-z]+$') {
        Falla "DEV_INITIALS '$Iniciales' no es valido: solo letras minusculas, sin puntos. Volve a correr con -Iniciales."
    } else {
        Aplicar "Crear .env desde .env.example con DEV_INITIALS=$Iniciales" {
            $lineas = Get-Content -LiteralPath $envEjemplo -Encoding UTF8 | ForEach-Object {
                if ($_ -match '^\s*DEV_INITIALS\s*=') { "DEV_INITIALS=$Iniciales" } else { $_ }
            }
            Escribir-Texto $envPath ($lineas -join "`r`n")
        } | Out-Null
    }
} else {
    $envActual = Leer-Env $envPath
    $ini = $envActual['DEV_INITIALS']
    if (-not $ini) { Aviso 'DEV_INITIALS esta vacio en .env: los changes nuevos van a salir sin prefijo.' }
    elseif ($ini -cnotmatch '^[a-z]+$') { Aviso "DEV_INITIALS='$ini' en .env: deberia ir en minuscula, sin puntos." }
    else { Ok "DEV_INITIALS=$ini" }
    if (Test-Path -LiteralPath $envEjemplo) {
        $envEj = Leer-Env $envEjemplo
        $nuevas = @($envEj.Keys | Where-Object { -not $envActual.Contains($_) })
        if ($nuevas.Count -gt 0) {
            Aplicar "Agregar a .env las claves nuevas de .env.example ($($nuevas -join ', ')), con el valor del ejemplo" {
                $lineas = @(Get-Content -LiteralPath $envPath -Encoding UTF8)
                foreach ($k in $nuevas) { $lineas += "$k=$($envEj[$k])" }
                Escribir-Texto $envPath ($lineas -join "`r`n")
            } | Out-Null
        }
    }
}

# --- 5a. Desarrollador en tickets-jkmate-mcp -------------------------------------------------

# El conector de claude.ai identifica al duenio de la cuenta de Claude, que puede ser compartida: los
# pedidos "a mi / mis tareas" usan JKMATE_COD_DESARROLLADOR (ver _shared/tickets-y-tareas.md).
# El script no puede consultar el MCP (es un conector de claude.ai): el codigo se pide a mano.
Escribir-Seccion 'Desarrollador en tickets-jkmate-mcp'
if (-not (Test-Path -LiteralPath $envPath)) {
    Aviso 'Sin .env no se puede revisar JKMATE_COD_DESARROLLADOR: volve a correr el script despues de crearlo.'
} else {
    $codDev = (Leer-Env $envPath)['JKMATE_COD_DESARROLLADOR']
    if ($codDev -match '^\d+$') {
        Ok "JKMATE_COD_DESARROLLADOR=$codDev"
    } else {
        if ($codDev) { Aviso "JKMATE_COD_DESARROLLADOR='$codDev' en .env no es numerico." }
        if (-not $CodDesarrollador -and -not $SoloVerificar) {
            $CodDesarrollador = (Read-Host ('  Tu COD_DESARROLLADOR en tickets-jkmate-mcp (ENTER para dejarlo para despues; ' +
                    'si no lo sabes, pedile a Claude "lista los desarrolladores")')).Trim()
        }
        if ($SoloVerificar) {
            Aplicar 'Completar JKMATE_COD_DESARROLLADOR en .env' {} | Out-Null
        } elseif ($CodDesarrollador -match '^\d+$') {
            Aplicar "Poner JKMATE_COD_DESARROLLADOR=$CodDesarrollador en .env" {
                $lineas = @(Get-Content -LiteralPath $envPath -Encoding UTF8)
                $patron = '^\s*JKMATE_COD_DESARROLLADOR\s*='
                if (@($lineas | Where-Object { $_ -match $patron }).Count -gt 0) {
                    $lineas = @($lineas | ForEach-Object { if ($_ -match $patron) { "JKMATE_COD_DESARROLLADOR=$CodDesarrollador" } else { $_ } })
                } else {
                    $lineas += "JKMATE_COD_DESARROLLADOR=$CodDesarrollador"
                }
                Escribir-Texto $envPath ($lineas -join "`r`n")
            } | Out-Null
        } else {
            if ($CodDesarrollador) { Aviso "'$CodDesarrollador' no es un COD_DESARROLLADOR valido (solo digitos)." }
            Aviso ('JKMATE_COD_DESARROLLADOR vacio: ante "creame una tarea a mi" o "mis tareas" el agente va a preguntar ' +
                'quien sos. Completalo en .env o volve a correr con -CodDesarrollador.')
        }
    }
}

# --- 6. Registro de bases --------------------------------------------------------------------

$clientesDefines = @()
try {
    $defines = Leer-Json (Join-Path $RepoPath 'delphi-defines.json')
    $clientesDefines = @($defines.clientes.PSObject.Properties | ForEach-Object { $_.Name })
} catch {
    Falla "delphi-defines.json no se pudo leer: $($_.Exception.Message)"
}

Escribir-Seccion 'Registro de bases'
if (-not $RegistroBases) { $RegistroBases = Arg-Server $serverActual '--bases' }
if (-not $RegistroBases) { $RegistroBases = Join-Path $env:USERPROFILE '.jkmate\bases-firebird.json' }
$RegistroBases = Normalizar-Ruta $RegistroBases
if (Dentro-De $RegistroBases $RepoPath) { Aviso "El registro $RegistroBases esta dentro del repo: tiene que ir fuera (es por usuario)." }
$passwordEnvs = @()
$aliasBases = @()
$registro = $null

if (-not (Test-Path -LiteralPath $RegistroBases)) {
    # Se crea vacio, solo con defaults: las bases se agregan a mano despues.
    Aplicar "Crear el registro $RegistroBases vacio, solo con la seccion defaults (se piden host, port, user y charset)" {
        Write-Host '  Valores por defecto de las bases (ENTER toma el valor entre corchetes):'
        $defaults = [ordered]@{}
        foreach ($campo in @(
                @{ Nombre = 'host'; Valor = '127.0.0.1' },
                @{ Nombre = 'port'; Valor = '3050' },
                @{ Nombre = 'user'; Valor = 'SYSDBA' },
                @{ Nombre = 'charset'; Valor = 'ISO8859_1' })) {
            $r = (Read-Host "    $($campo.Nombre) [$($campo.Valor)]").Trim()
            if (-not $r) { $r = $campo.Valor }
            $defaults[$campo.Nombre] = $r
        }
        $puerto = 0
        if (-not [int]::TryParse($defaults['port'], [ref]$puerto) -or $puerto -le 0) { throw "port '$($defaults['port'])' no es un numero valido" }
        $defaults['port'] = $puerto
        Escribir-Json $RegistroBases ([pscustomobject]@{ defaults = [pscustomobject]$defaults; bases = [pscustomobject]@{} })
        Write-Host '  Agrega las bases en "bases" (formato en mcpFirebird/examples/bases-firebird.example.json), sin passwords;'
        Write-Host '  "cliente" de cada copia de cliente = clave de clientes en delphi-defines.json.'
    } | Out-Null
} else {
    try {
        $registro = Leer-Json $RegistroBases
        $aliasBases = @($registro.bases.PSObject.Properties | ForEach-Object { $_.Name })
        Ok "$RegistroBases ($($aliasBases.Count) base(s): $($aliasBases -join ', '))"
        if ($aliasBases.Count -eq 0) { Aviso 'El registro no tiene bases: agregalas a mano (sin passwords).' }
        foreach ($p in $registro.bases.PSObject.Properties) {
            if ($p.Value.passwordEnv) { $passwordEnvs += $p.Value.passwordEnv }
            if ($p.Value.password) { Aviso "La base '$($p.Name)' tiene password en el registro: pasala a una variable de entorno (passwordEnv)." }
            if ($p.Value.cliente -and $clientesDefines.Count -gt 0 -and $clientesDefines -notcontains $p.Value.cliente) {
                Aviso "La base '$($p.Name)' tiene cliente '$($p.Value.cliente)', que no esta en delphi-defines.json: compilar para ese cliente da RESULTADO: CONFIG."
            }
        }
    } catch {
        Falla "$RegistroBases no es JSON valido: $($_.Exception.Message)"
    }
}

# Hardlink en .config-local\ para ver y editar el registro desde el explorador del repo, sin moverlo
# del perfil (el hardlink no pide administrador; tiene que estar en el mismo disco). .mcp.json sigue
# apuntando al original: si un editor guarda borrando y recreando el archivo, el link se corta.
$link = Join-Path $RepoPath '.config-local\bases-firebird.json'
if (Test-Path -LiteralPath $RegistroBases) {
    if ((Split-Path -Qualifier $link) -ine (Split-Path -Qualifier $RegistroBases)) {
        Ok "El registro esta en otro disco que el repo: no se puede hacer hardlink en .config-local\ (opcional)."
    } elseif (-not (Test-Path -LiteralPath $link)) {
        Aplicar "Crear hardlink $link -> $RegistroBases" {
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $link) | Out-Null
            New-Item -ItemType HardLink -Path $link -Target $RegistroBases | Out-Null
        } | Out-Null
    } else {
        $nombres = (Probar-Nativo fsutil @('hardlink', 'list', $link)).Salida -split "`r?`n"
        $sinUnidad = $RegistroBases.Substring(2)
        if ($nombres -icontains $sinUnidad) {
            Ok 'Hardlink en .config-local\ vigente'
        } elseif ((Get-FileHash -LiteralPath $link).Hash -eq (Get-FileHash -LiteralPath $RegistroBases).Hash) {
            Aplicar "El hardlink $link se corto (copia identica): reemplazarlo por un hardlink nuevo" {
                Remove-Item -LiteralPath $link -Force
                New-Item -ItemType HardLink -Path $link -Target $RegistroBases | Out-Null
            } | Out-Null
        } else {
            Aviso "$link ya no es hardlink de $RegistroBases y su contenido difiere. Vale el de --bases ($RegistroBases): pasa lo que falte, borra $link y volve a correr el script."
        }
    }
}

# --- 7. .mcp.json ----------------------------------------------------------------------------

Escribir-Seccion '.mcp.json'
$deseado = [ordered]@{
    command = 'node'
    args    = @($cli, '--bases', $RegistroBases, '--activa', '.firebird-activa')
    env     = [ordered]@{ ALLOW_RAW_SQL = 'true' }
}

if (-not $mcpActual) {
    if (-not (Test-Path -LiteralPath $mcpPath)) {
        if (Aplicar "Crear .mcp.json con el server $ServerFirebird (ALLOW_RAW_SQL=true: el agente aplica los scripts que confirmes)" {
            $servers = [ordered]@{}
            $servers[$ServerFirebird] = $deseado
            Escribir-Json $mcpPath ([ordered]@{ mcpServers = $servers })
        }) { $script:ReiniciarSesion = $true }
    }
} else {
    $servers = [ordered]@{}
    foreach ($p in $mcpActual.mcpServers.PSObject.Properties) { $servers[$p.Name] = $p.Value }

    if ($serverActual) {
        if (-not ($serverActual.env -and $serverActual.env.ALLOW_RAW_SQL)) {
            $deseado.Remove('env')
            Ok "$ServerFirebird sin ALLOW_RAW_SQL: escritura deshabilitada a proposito (los scripts los corres a mano), se respeta."
        }
        if ($serverActual.env -and (@($serverActual.env.PSObject.Properties.Name) -match 'PASS|SKIP_SAFETY')) {
            Aviso "$ServerFirebird tiene en env una password o MCP_FIREBIRD_SKIP_SAFETY_CHECK: sacalo (passwords en variables de usuario)."
        }
        $actual = $serverActual | ConvertTo-Json -Depth 20 -Compress
        $esperado = $deseado | ConvertTo-Json -Depth 20 -Compress
        if ($actual -ieq $esperado) {
            Ok "$ServerFirebird coincide con las rutas locales"
        } else {
            Write-Host "  [difiere] $ServerFirebird" -ForegroundColor Yellow
            Write-Host "    actual:   $actual"
            Write-Host "    esperado: $esperado"
            if (Aplicar "Actualizar el server $ServerFirebird en .mcp.json (el resto de los servers queda igual)" {
                $servers[$ServerFirebird] = $deseado
                Escribir-Json $mcpPath ([ordered]@{ mcpServers = $servers })
            }) { $script:ReiniciarSesion = $true }
        }
    } else {
        Aviso "Falta el server $ServerFirebird en .mcp.json (los skills lo buscan con ese nombre)."
        if (Aplicar "Agregar el server $ServerFirebird a .mcp.json (ALLOW_RAW_SQL=true; el resto de los servers queda igual)" {
            $servers[$ServerFirebird] = $deseado
            Escribir-Json $mcpPath ([ordered]@{ mcpServers = $servers })
        }) { $script:ReiniciarSesion = $true }
    }
    foreach ($n in $servers.Keys) {
        if ($n -ne $ServerFirebird -and $n -match '^firebird') {
            Aviso "Server viejo '$n' en .mcp.json: el repo usa un solo server '$ServerFirebird' en modo registro; sacalo."
        }
    }
}

# --- 8. .firebird-activa ---------------------------------------------------------------------

Escribir-Seccion '.firebird-activa (base activa del repo)'
$activaPath = Join-Path $RepoPath '.firebird-activa'
if (Test-Path -LiteralPath $activaPath) {
    $activa = (Get-Content -Raw -LiteralPath $activaPath).Trim()
    if ($aliasBases.Count -gt 0 -and $aliasBases -notcontains $activa) {
        Aviso ".firebird-activa dice '$activa', que no esta en el registro (hay: $($aliasBases -join ', '))."
    } else {
        Ok "Base activa: $activa"
    }
} elseif ($aliasBases.Count -eq 0) {
    Aviso 'Sin bases en el registro no se puede elegir la base activa: cargalas y volve a correr el script.'
} else {
    Aplicar "Elegir la base activa del repo (.firebird-activa; hay: $($aliasBases -join ', '))" {
        $a = (Read-Host '  Alias de la base activa').Trim()
        if ($aliasBases -notcontains $a) { throw "'$a' no esta en el registro" }
        Escribir-Texto $activaPath $a
    } | Out-Null
}

# --- 9. .claude\settings.local.json ----------------------------------------------------------

Escribir-Seccion '.claude\settings.local.json'
$slPath = Join-Path $RepoPath '.claude\settings.local.json'
if (-not (Test-Path -LiteralPath $slPath)) {
    if (Aplicar "Crear .claude\settings.local.json habilitando el server $ServerFirebird de .mcp.json" {
        Escribir-Json $slPath ([pscustomobject]@{ enabledMcpjsonServers = @($ServerFirebird) })
    }) { $script:ReiniciarSesion = $true }
} else {
    $sl = Leer-Json $slPath
    $habilitados = @($sl.enabledMcpjsonServers | Where-Object { $_ })
    if ($habilitados -contains $ServerFirebird) {
        Ok "enabledMcpjsonServers incluye $ServerFirebird"
    } elseif (Aplicar "Agregar $ServerFirebird a enabledMcpjsonServers" {
        $sl | Add-Member -NotePropertyName enabledMcpjsonServers -NotePropertyValue (@($habilitados) + $ServerFirebird) -Force
        Escribir-Json $slPath $sl
    }) { $script:ReiniciarSesion = $true }
}

# --- 10. Compilacion (delphi-build.json) -----------------------------------------------------

Escribir-Seccion 'Compilacion (delphi-build.json)'
$dbPath = Join-Path $RepoPath 'delphi-build.json'
$script:ClienteBuild = $null
if (-not (Test-Path -LiteralPath $dbPath)) {
    Aplicar 'Crear delphi-build.json desde delphi-build.json.example' {
        Copy-Item -LiteralPath (Join-Path $RepoPath 'delphi-build.json.example') -Destination $dbPath
    } | Out-Null
}
$cfg = $null
if (Test-Path -LiteralPath $dbPath) {
    try { $cfg = Leer-Json $dbPath } catch { Falla "delphi-build.json no es JSON valido: $($_.Exception.Message)" }
}
if ($cfg) {
    $dcc = [Environment]::ExpandEnvironmentVariables("$($cfg.dcc32)")
    if ($dcc -and (Test-Path -LiteralPath $dcc)) { Ok "dcc32: $dcc" } else { Falla "No existe dcc32 '$dcc': ajusta dcc32 en delphi-build.json." }

    if ($cfg.salida) {
        $salida = Resolver-Repo $cfg.salida
        if (Dentro-De $salida $Vcsn) { Falla "salida ($salida) cae dentro de VCSN: pisaria los .dcu del repo, ponela afuera (ej. %TEMP%\delphi-build)." }
        else { Ok "salida: $salida" }
    }

    $sinDpr = @()
    $sinUses = @()
    foreach ($p in $cfg.proyectos.PSObject.Properties) {
        if (-not (Test-Path -LiteralPath (Resolver-Repo $p.Value.dpr))) { $sinDpr += $p.Name }
        if ($p.Value.uses -and -not (Test-Path -LiteralPath (Resolver-Repo $p.Value.uses))) { $sinUses += $p.Name }
    }
    $nProy = @($cfg.proyectos.PSObject.Properties).Count
    if ($nProy -eq 0) { Aviso 'delphi-build.json no tiene proyectos: cargalos (ver delphi-build.json.example).' }
    elseif ($sinDpr.Count -eq 0) { Ok "$nProy proyecto(s), todos con su .dpr" }
    else { Aviso "Proyectos con .dpr inexistente: $($sinDpr -join ', ') (ajusta proyectos.<x>.dpr: estan versionados en delphi-proyectos\, ver delphi-build.json.example)." }
    if ($sinUses.Count -gt 0 -and $hayVcsn) { Aviso "Proyectos con UsesModulo*.pas inexistente en VCSN: $($sinUses -join ', ')." }

    $cliCfg = "$($cfg.cliente)"
    if ($cliCfg -and $cliCfg -ne 'activa' -and $clientesDefines -contains $cliCfg) {
        Ok "cliente: $cliCfg"
        $script:ClienteBuild = $cliCfg
    } else {
        if ($cliCfg) { Aviso "cliente '$cliCfg' de delphi-build.json no es una clave de delphi-defines.json." }
        Aplicar "Definir el cliente por defecto de la compilacion en delphi-build.json (hay: $($clientesDefines -join ', '))" {
            $c = (Read-Host '  Cliente').Trim()
            if ($clientesDefines -notcontains $c) { throw "'$c' no es una clave de clientes en delphi-defines.json" }
            # Reemplazo puntual: se conserva el formato y los comentarios "_xxx" del archivo.
            $txt = [IO.File]::ReadAllText($dbPath)
            if ($txt -notmatch '"cliente"\s*:') { throw 'delphi-build.json no tiene la clave "cliente"' }
            $txt = [regex]::Replace($txt, '("cliente"\s*:\s*)"[^"]*"', ('$1"' + $c + '"'))
            [IO.File]::WriteAllText($dbPath, $txt, (New-Object System.Text.UTF8Encoding($false)))
            $script:ClienteBuild = $c
        } | Out-Null
    }

    # Unidades que usa el Library Path del IDE (N:, O:...): sin montar, dcc32 no encuentra las unidades.
    if ($cfg.usarLibraryPathIDE) {
        $ver = '18.0'
        if ($cfg.versionBDS) { $ver = $cfg.versionBDS }
        $clave = "HKCU:\Software\Embarcadero\BDS\$ver\Library\Win32"
        $lib = Get-ItemProperty -LiteralPath $clave -ErrorAction SilentlyContinue
        if (-not $lib) {
            Falla "No existe $clave (versionBDS = $ver): Delphi no esta instalado o versionBDS no coincide."
        } else {
            $unidades = @(($lib.'Search Path' -split ';') | Where-Object { $_ -match '^[A-Za-z]:\\' } |
                ForEach-Object { $_.Substring(0, 2).ToUpper() } | Sort-Object -Unique)
            $sinMontar = @($unidades | Where-Object { -not (Test-Path -LiteralPath "$_\") })
            if ($sinMontar.Count -eq 0) { Ok "Unidades del Library Path montadas: $($unidades -join ', ')" }
            else { Falla "Unidades del Library Path sin montar: $($sinMontar -join ', ') (subst; O: = componentes TMS, JVCL, ICS, JkMt)." }
        }
    }
}

# --- 11. Passwords ---------------------------------------------------------------------------

Escribir-Seccion 'Passwords (variables de entorno del usuario)'
foreach ($v in (@('FIREBIRD_PASSWORD') + $passwordEnvs | Select-Object -Unique)) {
    $valor = [Environment]::GetEnvironmentVariable($v, 'User')
    if (-not $valor) { $valor = [Environment]::GetEnvironmentVariable($v, 'Machine') }
    if ($valor) { Ok "$v definida"; continue }
    if (Aplicar "Definir la variable de usuario $v (la password se pide oculta y no se guarda en ningun archivo)" {
        $seguro = Read-Host -AsSecureString "  Password para $v"
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($seguro)
        try { $plano = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
        if (-not $plano) { throw 'password vacia' }
        [Environment]::SetEnvironmentVariable($v, $plano, 'User')
    }) { $script:ReiniciarSesion = $true }
}

# --- 12. Plugin de Claude Code ---------------------------------------------------------------

Escribir-Seccion "Plugin $Plugin"
if ($SinPlugin) {
    Ok 'Salteado (-SinPlugin)'
} elseif (-not $hayClaude) {
    Aviso "Sin CLI claude: instala el plugin desde Claude Code con /plugin install $Plugin"
} else {
    $mercados = (Probar-Nativo claude @('plugin', 'marketplace', 'list')).Salida
    if ($mercados -notmatch [regex]::Escape($Marketplace)) {
        Aplicar "Agregar el marketplace $MarketplaceRepo" { Invocar-Nativo claude @('plugin', 'marketplace', 'add', $MarketplaceRepo) } | Out-Null
    } elseif ($Modo -eq 'Actualizar') {
        Aplicar "Actualizar el marketplace $Marketplace" { Invocar-Nativo claude @('plugin', 'marketplace', 'update', $Marketplace) } | Out-Null
    } else {
        Ok "Marketplace $Marketplace configurado"
    }
    $instalados = (Probar-Nativo claude @('plugin', 'list')).Salida
    if ($instalados -notmatch [regex]::Escape($Plugin)) {
        if (Aplicar "Instalar el plugin $Plugin (scope user)" { Invocar-Nativo claude @('plugin', 'install', $Plugin, '--scope', 'user') }) {
            $script:ReiniciarSesion = $true
        }
    } elseif ($Modo -eq 'Actualizar') {
        if (Aplicar "Actualizar el plugin $Plugin" { Invocar-Nativo claude @('plugin', 'update', $Plugin) }) {
            $script:ReiniciarSesion = $true
        }
    } else {
        Ok "Plugin $Plugin instalado"
    }
}

# --- 13. Hook de encoding --------------------------------------------------------------------

Escribir-Seccion 'Hook de encoding (.pas/.dfm)'
$testHook = Join-Path $RepoPath '.claude\hooks\proteger-encoding-delphi.test.js'
if (-not $hayNode) {
    Falla 'Sin node el hook proteger-encoding-delphi.js no corre y Edit/Write quedan sin proteccion de encoding.'
} elseif (Test-Path -LiteralPath $testHook) {
    $r = Probar-Nativo node @($testHook)
    if ($r.Codigo -eq 0) { Ok 'Tests del hook OK' }
    else { Falla "Los tests del hook fallan: $((($r.Salida -split "`r?`n") | Select-Object -Last 5) -join ' | ')" }
}

# --- 14. Conectividad ------------------------------------------------------------------------

Escribir-Seccion 'Conectividad con Firebird'
$destinos = [ordered]@{}
if ($registro -and $registro.bases) {
    $hostDef = '127.0.0.1'
    $puertoDef = 3050
    if ($registro.defaults) {
        if ($registro.defaults.host) { $hostDef = $registro.defaults.host }
        if ($registro.defaults.port) { $puertoDef = $registro.defaults.port }
    }
    foreach ($p in $registro.bases.PSObject.Properties) {
        $h = $hostDef
        $pt = $puertoDef
        if ($p.Value.host) { $h = $p.Value.host }
        if ($p.Value.port) { $pt = $p.Value.port }
        $clave = "${h}:$pt"
        if ($destinos.Contains($clave)) { $destinos[$clave] += ", $($p.Name)" } else { $destinos[$clave] = $p.Name }
    }
}
if ($destinos.Count -eq 0) { Ok 'Sin bases en el registro: nada que probar.' }
foreach ($d in $destinos.Keys) {
    $partes = $d -split ':'
    if (Probar-Puerto $partes[0] ([int]$partes[1])) { Ok "$d responde ($($destinos[$d]))" }
    else { Aviso "$d no responde ($($destinos[$d])): servidor apagado, firewall o VPN." }
}

Terminar

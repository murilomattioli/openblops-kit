<#
.SYNOPSIS
  Valida o kit antes de uma release: scripts, traduções, janelas, atualização, executáveis e (com -Game) o jogo.

.DESCRIPTION
  Rápido (padrão), sem abrir o jogo nem mexer no Steam:
    1. Sintaxe de todos os .ps1
    2. Traduções: as mesmas chaves em en, pt-BR e es
    3. Kit.cs e ui.ps1 compilam
    4. Janelas do kit abrem e fecham sem erro (idioma, entrar numa partida, atualização, relatório, painel do F6)
    5. install.ps1 -Update numa instalação de teste em %TEMP%
    6. VERSION.txt bate com o SHA-256 dos executáveis
    7. Patches: cada um corresponde ao código em -SourceDir (se informado)
  -Game (precisa de -SourceDir já compilado e de -GameDir): recompila, abre duas cópias do jogo em janelas pequenas,
  uma hospeda Kino der Toten e a outra entra pelo arquivo de comando do kit (o mesmo caminho do F6); passa se o host
  aceitar o segundo jogador. Abre janelas na tela por uns 3 minutos.

  Termina com código 0 se tudo passou, 1 se algo falhou. Uma linha por verificação: OK / FALHOU / PULADO.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File tests\validate.ps1
  powershell -NoProfile -ExecutionPolicy Bypass -File tests\validate.ps1 -SourceDir <OpenBLOPS-NX> -GameDir <Black Ops> -Game
#>
param(
    [string] $SourceDir,   # checkout do OpenBLOPS-NX com os patches do kit aplicados (e já configurado para compilar)
    [string] $GameDir,     # pasta do Black Ops (com main e zone), para o teste do jogo
    [switch] $Game
)

$ErrorActionPreference = 'Stop'
$kit = Split-Path $PSScriptRoot -Parent
$results = New-Object System.Collections.Generic.List[object]
function Add-Result([string] $name, [string] $state, [string] $detail = '') {
    $results.Add([pscustomobject]@{ Check = $name; State = $state; Detail = $detail })
    $color = @{ OK = 'Green'; FALHOU = 'Red'; PULADO = 'Yellow' }[$state]
    Write-Host ("{0,-7} {1}{2}" -f $state, $name, $(if ($detail) { " - $detail" })) -ForegroundColor $color
}
function Invoke-Check([string] $name, [scriptblock] $body) {
    try { $d = & $body; Add-Result $name 'OK' ([string]$d) } catch { Add-Result $name 'FALHOU' $_.Exception.Message }
}

# 1. Sintaxe
Invoke-Check 'sintaxe dos scripts' {
    $bad = @()
    foreach ($f in Get-ChildItem -LiteralPath $kit -Recurse -Filter '*.ps1' | Where-Object { $_.FullName -notmatch '\\(dist|\.git)\\' }) {
        $errs = $null; [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$errs)
        foreach ($e in $errs) { $bad += "$($f.Name):$($e.Extent.StartLineNumber) $($e.Message)" }
    }
    if ($bad) { throw ($bad -join '; ') }
}

# 2. Traduções
Invoke-Check 'traduções completas' {
    . (Join-Path $kit 'tools\strings.ps1')
    $en = @($Script:KitStrings['en'].Keys)
    $miss = @()
    foreach ($lang in $Script:KitLanguages.Keys) {
        $keys = @($Script:KitStrings[$lang].Keys)
        $miss += $en | Where-Object { $keys -notcontains $_ } | ForEach-Object { "$lang sem $_" }
        $miss += $keys | Where-Object { $en -notcontains $_ } | ForEach-Object { "en sem $_ (de $lang)" }
    }
    if ($miss) { throw ($miss -join '; ') }
    "$($en.Count) chaves x $($Script:KitLanguages.Count) idiomas"
}

# 3 e 4. Compilação e janelas (num processo STA à parte, com fechamento automático)
$uiTest = Join-Path $env:TEMP 'bo1-kit-validate-ui.ps1'
Set-Content -LiteralPath $uiTest -Encoding UTF8 -Value @'
param([string] $Kit)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition (Get-Content -Raw -Encoding UTF8 (Join-Path $Kit 'tools\Kit.cs')) -ReferencedAssemblies System.Drawing
$tmp = Join-Path $env:TEMP 'bo1-kit-validate-dir'
Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue; New-Item -ItemType Directory $tmp | Out-Null
Set-Content (Join-Path $tmp 'hosts.txt') -Value "26.12.34.56`t2026-01-01`t2026-01-02" -Encoding ASCII
$dir = $tmp; $repo = 'example/example'; $icon = $null; $log = Join-Path $tmp 'update.log'
. (Join-Path $Kit 'tools\ui.ps1'); . (Join-Path $Kit 'tools\strings.ps1')
$ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $Kit 'tools\launch.ps1'), [ref]$null, [ref]$null)
foreach ($fn in $ast.FindAll({ $args[0] -is [Management.Automation.Language.FunctionDefinitionAst] }, $true)) { . ([scriptblock]::Create($fn.Extent.Text)) }
function Test-HostMatch { $false }
$timer = New-Object System.Windows.Forms.Timer; $timer.Interval = 400
$timer.add_Tick({ foreach ($f in @([System.Windows.Forms.Application]::OpenForms)) { if ($f.Visible) { $f.Close() } } })
$timer.Start()
foreach ($lang in $Script:KitLanguages.Keys) {
    Set-KitLanguage $lang
    [void](Show-KitDialog -Heading (L 'lang.heading') -Text (L 'lang.text') -Choices (Get-KitLanguageChoices @($Script:KitLanguages.Keys)) -Buttons (L 'lang.continue'))
    [void](Read-HostAddress)
    [void](Show-KitDialog -Title (L 'update.title') -Heading (L 'update.heading') -Text (L 'update.text' 'v9.9.9' 'v1.0.0') -Link ((L 'update.changes') + '|https://example.com') -Buttons (L 'update.go'), (L 'common.later'))
    [void](Show-KitDialog -Title (L 'report.title') -Heading (L 'report.heading') -Text (L 'report.text') -Details (L 'common.privacy') -InputText '' -Placeholder (L 'report.placeholder') -Buttons (L 'report.send'), (L 'common.cancel'))
    [void](Show-KitDialog -Heading (L 'steam.refresh.heading') -Text (L 'steam.refresh.text') -Buttons (L 'steam.refresh.go'), (L 'common.later'))
    Show-Hub
}
'ok'
'@
Invoke-Check 'Kit.cs, ui.ps1 e janelas do kit' {
    $out = & powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File $uiTest -Kit $kit 2>&1 | Out-String
    if ($LASTEXITCODE -or $out.Trim() -notmatch 'ok$') { throw ($out.Trim() -replace '\s+', ' ') }
}

# 5. Atualização numa instalação de teste
Invoke-Check 'install.ps1 -Update' {
    $inst = Join-Path $env:TEMP 'bo1-kit-validate-install'
    Remove-Item -Recurse -Force $inst -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Path $inst | Out-Null
    Set-Content (Join-Path $inst 'launch-args.txt') '+set r_fullscreen 0 +set r_noBorder 1 +set r_mode 1920x1080 +set com_maxfps 60' -Encoding ASCII
    Set-Content (Join-Path $inst 'language.txt') 'en' -Encoding ASCII
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $kit 'install.ps1') -Update -InstallDir $inst 2>&1 | Out-String
    if ($LASTEXITCODE) { throw "código ${LASTEXITCODE}: $($out.Trim())" }
    $need = 'OpenBLOPS.exe', 'OpenBLOPS-MP.exe', 'launch.ps1', 'ui.ps1', 'strings.ps1', 'VERSION.txt', 'setup\install.ps1', 'setup\tools\Kit.cs'
    $missing = $need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $inst $_)) }
    Remove-Item -Recurse -Force $inst -ErrorAction SilentlyContinue
    if ($missing) { throw "faltou: $($missing -join ', ')" }
}

# 6. Executáveis x VERSION.txt
Invoke-Check 'VERSION.txt x executáveis' {
    $v = Get-Content -Raw (Join-Path $kit 'VERSION.txt')
    if ($v -notmatch '(?m)^kit: v\d+\.\d+\.\d+') { throw 'sem a linha "kit: vX.Y.Z"' }
    foreach ($exe in 'OpenBLOPS.exe', 'OpenBLOPS-MP.exe') {
        $h = (Get-FileHash (Join-Path $kit "bin\$exe") -Algorithm SHA256).Hash.ToLower()
        if ($v -notmatch "sha256 $h  $([regex]::Escape($exe))") { throw "$exe não bate com o VERSION.txt" }
    }
    $patches = @(Get-ChildItem (Join-Path $kit 'patches') -Filter '*.patch' | ForEach-Object Name)
    $listed = @($patches | Where-Object { $v -match [regex]::Escape($_) })
    if ($listed.Count -ne $patches.Count) { throw 'VERSION.txt não lista todos os patches' }
}

# 7. Patches x código-fonte
if ($SourceDir) {
    Invoke-Check 'patches presentes no código-fonte' {
        foreach ($p in Get-ChildItem (Join-Path $kit 'patches') -Filter '*.patch' | Sort-Object Name -Descending) {
            & git -C $SourceDir apply --check -R --whitespace=nowarn $p.FullName 2>&1 | Out-Null
            if ($LASTEXITCODE) { throw "$($p.Name) não está aplicado em $SourceDir" }
        }
    }
} else { Add-Result 'patches presentes no código-fonte' 'PULADO' 'sem -SourceDir' }

# Jogo: compila e testa a entrada numa partida pelo arquivo de comando (o caminho do F6)
if ($Game) {
    Invoke-Check 'compilação do jogo' {
        if (-not $SourceDir) { throw 'precisa de -SourceDir' }
        $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
        $vs = & $vswhere -latest -products * -property installationPath
        $cmake = Join-Path $vs 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
        foreach ($m in 'sp', 'mp') {
            $out = & $cmake --build (Join-Path $SourceDir "build-nx\PC-build\$m") --config Release --parallel 2>&1 | Out-String
            if ($LASTEXITCODE) { throw "$m falhou: $(($out -split "`n" | Select-String 'error' | Select-Object -First 3) -join ' | ')" }
        }
        $built = Join-Path $SourceDir 'build-nx\PC-build'
        $diff = 'OpenBLOPS.exe', 'OpenBLOPS-MP.exe' | Where-Object { (Get-FileHash (Join-Path $built $_)).Hash -ne (Get-FileHash (Join-Path $kit "bin\$_")).Hash }
        if ($diff) { "compilado; bin\ difere em: $($diff -join ', ') (copie e atualize o VERSION.txt antes da release)" } else { 'compilado; bin\ igual' }
    }
    Invoke-Check 'duas cópias: host + entrada pelo arquivo de comando' {
        if (-not $GameDir) { throw 'precisa de -GameDir' }
        $root = Join-Path $env:TEMP 'bo1-kit-validate-game'
        $procs = @()
        try {
            foreach ($side in 'host', 'client') {
                $d = Join-Path $root $side
                if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force $d | Out-Null }
                Copy-Item (Join-Path $kit 'bin\OpenBLOPS.exe') $d -Force
                . (Join-Path $kit 'tools\common.ps1'); Install-SteamApi $kit $d
                foreach ($f in 'binkw32.dll', 'localization.txt') { $s = Join-Path $GameDir $f; if (Test-Path $s) { Copy-Item $s $d -Force } }
                foreach ($j in 'main', 'zone') { $l = Join-Path $d $j; if (-not (Test-Path $l)) { New-Item -ItemType Junction -Path $l -Target (Join-Path $GameDir $j) | Out-Null } }
                Get-ChildItem (Join-Path $d 'main') -Filter 'console_mp_*.log' -ErrorAction SilentlyContinue | Out-Null
            }
            $common = '+set r_fullscreen 0 +set r_noBorder 0 +set r_mode 640x360 +set vid_ypos 40'
            $h = Start-Process (Join-Path $root 'host\OpenBLOPS.exe') -WorkingDirectory (Join-Path $root 'host') -PassThru `
                -ArgumentList "$common +set vid_xpos 0 +set systemlink 1 +set onlinegame 0 +set zombiemode 1 +set ui_gametype zom +map zombie_theater"
            $procs += $h
            $udp = New-Object System.Net.Sockets.UdpClient; $udp.Client.ReceiveTimeout = 1500
            $up = $false
            for ($i = 0; $i -lt 60 -and -not $up; $i++) {
                Start-Sleep 3
                $pkt = [byte[]](0xFF, 0xFF, 0xFF, 0xFF) + [Text.Encoding]::ASCII.GetBytes("getchallenge`n")
                [void]$udp.Send($pkt, $pkt.Length, '127.0.0.1', 3074)
                try { $ep = New-Object Net.IPEndPoint([Net.IPAddress]::Any, 0); [void]$udp.Receive([ref]$ep); $up = $true } catch { }
            }
            $udp.Close()
            if (-not $up) { throw 'o host não respondeu na porta 3074 em 3 minutos' }
            $c = Start-Process (Join-Path $root 'client\OpenBLOPS.exe') -WorkingDirectory (Join-Path $root 'client') -PassThru -ArgumentList "$common +set vid_xpos 660"
            $procs += $c
            # Manda o comando e repete enquanto o jogo ainda não o leu (o tempo de carregar o menu varia de PC para PC)
            $cmd = Join-Path $root 'client\kit-command.txt'
            $hostLog = Join-Path $root "host\main\console_mp_$($h.Id).log"
            $clientLog = Join-Path $root "client\main\console_mp_$($c.Id).log"
            $read = $false; $joined = $false
            for ($i = 0; $i -lt 60 -and -not $joined; $i++) {
                Start-Sleep 2
                $read = (Test-Path $clientLog) -and [bool](Select-String -LiteralPath $clientLog -Pattern 'kit-command: connect' -Quiet)
                if (-not $read -and -not (Test-Path $cmd)) {
                    Set-Content "$cmd.tmp" 'set onlinegame 0;set systemlink 1;connect 127.0.0.1:3074' -Encoding ASCII
                    Move-Item "$cmd.tmp" $cmd -Force
                }
                $joined = (Test-Path $hostLog) -and [bool](Select-String -LiteralPath $hostLog -Pattern 'CS_FREE to CS_CONNECTED .*num 1' -Quiet)
            }
            if (-not $read) { throw 'o jogo não leu o kit-command.txt' }
            if (-not $joined) { throw 'o host não recebeu o segundo jogador' }
            'o segundo jogador entrou pelo arquivo de comando'
        } finally {
            foreach ($p in $procs) { if ($p -and -not $p.HasExited) { $p.Kill(); $p.WaitForExit(5000) | Out-Null } }
            # Apaga só os links main/zone (nunca o conteúdo da pasta do jogo) e depois a pasta de teste
            foreach ($side in 'host', 'client') {
                foreach ($j in 'main', 'zone') {
                    $l = Join-Path $root "$side\$j"
                    $item = Get-Item -LiteralPath $l -Force -ErrorAction SilentlyContinue
                    if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { [IO.Directory]::Delete($l, $false) }
                }
            }
            if (-not (Get-ChildItem -Path $root -Recurse -Force -Attributes ReparsePoint -ErrorAction SilentlyContinue)) {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }
} else { Add-Result 'jogo (compilação e duas cópias)' 'PULADO' 'sem -Game' }

$failed = @($results | Where-Object State -eq 'FALHOU').Count
Write-Host ''
if ($failed) { Write-Host "$failed verificação(ões) falharam." -ForegroundColor Red; exit 1 }
Write-Host 'Tudo passou.' -ForegroundColor Green
exit 0

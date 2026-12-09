# Funções comuns ao instalador e ao desinstalador.
$ErrorActionPreference = 'Stop'

$Script:Bo1AppId = 42700
. (Join-Path $PSScriptRoot 'strings.ps1')

function Write-Step([string] $text) { Write-Host "`n==> $text" -ForegroundColor Cyan }
function Write-Ok([string] $text) { Write-Host "    $text" -ForegroundColor Green }
function Write-Info([string] $text) { Write-Host "    $text" }
function Write-Warn2([string] $text) { Write-Host "    $(L 'warn'): $text" -ForegroundColor Yellow }

# Atalhos: os nomes acompanham o idioma escolhido (strings.ps1, chaves name.*).
$Script:StartMenuFolder = 'Black Ops (OpenBLOPS)'
$Script:ShortcutKeys = @('sp', 'mp', 'join', 'ip', 'report')
function Get-ShortcutFile([string] $key) { return (L "name.$key") }
function Get-SteamName([string] $key) { return ((L "name.$key") -replace ' - ', ' ') + ' (OpenBLOPS)' }
function Get-AllShortcutFiles([string[]] $Keys = $Script:ShortcutKeys) {
    # Nomes em todos os idiomas, para limpar variantes antigas ao trocar de idioma ou desinstalar.
    $saved = $Script:KitLanguage; $all = @()
    foreach ($lang in $Script:KitLanguages.Keys) { Set-KitLanguage $lang; $all += $Keys | ForEach-Object { Get-ShortcutFile $_ } }
    Set-KitLanguage $saved
    return @($all | Select-Object -Unique)
}
function Get-AllSteamNames {
    $saved = $Script:KitLanguage; $all = @()
    foreach ($lang in $Script:KitLanguages.Keys) { Set-KitLanguage $lang; $all += 'sp', 'mp', 'join' | ForEach-Object { Get-SteamName $_ } }
    Set-KitLanguage $saved
    return @($all | Select-Object -Unique)
}

function Initialize-KitLanguage([string] $InstallDir, [string] $Requested, [switch] $Ask) {
    # Ordem: -Language; language.txt da instalação; a janela de escolha (se -Ask); o idioma do Windows.
    $file = if ($InstallDir) { Join-Path $InstallDir 'language.txt' } else { $null }
    $code = $Requested
    if (-not $code -and $file -and (Test-Path -LiteralPath $file)) { $code = (Get-Content -Raw -LiteralPath $file).Trim() }
    if (-not $code -and $Ask) { $code = Select-KitLanguage }
    if (-not $code) { $code = Get-KitDefaultLanguage }
    Set-KitLanguage $code
    return $Script:KitLanguage
}

function Select-KitLanguage {
    # Janela de idioma: lista com cada idioma no próprio idioma (e o nome em inglês ao lado); o do Windows vem primeiro.
    if (-not (Get-Command Show-KitDialog -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot 'ui.ps1') }
    $default = Get-KitDefaultLanguage
    $codes = @($default) + @($Script:KitLanguages.Keys | Where-Object { $_ -ne $default })
    Set-KitLanguage $default
    $icon = $null
    $r = Show-KitDialog -Title 'OpenBLOPS Kit' -Heading (L 'lang.heading') -Text (L 'lang.text') `
        -Choices (Get-KitLanguageChoices $codes) -Buttons (L 'lang.continue')
    if ($r.Index -ne 0 -or $null -eq $r.Choice) { return $default }
    return $codes[$r.Choice]
}

function New-LaunchArgs([string] $Resolution, [int] $Refresh, [switch] $Exclusive) {
    # Padrão: janela sem borda do tamanho da tela (r_noBorder, patch do kit). Não troca o modo de vídeo, então
    # Alt+Tab não derruba o jogo. -Exclusive volta para a tela cheia exclusiva do jogo original.
    if ($Exclusive) {
        return "+set r_fullscreen 1 +set r_noBorder 0 +set r_mode $Resolution +set r_displayRefresh `"$Refresh Hz`" +set com_maxfps $Refresh +set r_monitor 0 +set vid_xpos 0 +set vid_ypos 0"
    }
    return "+set r_fullscreen 0 +set r_noBorder 1 +set r_mode $Resolution +set com_maxfps $Refresh +set vid_xpos 0 +set vid_ypos 0"
}

function Get-LaunchSettings([string] $InstallDir) {
    # Lê resolução, Hz e o modo de tela de uma instalação existente (launch-args.txt + marcador exclusive-fullscreen).
    $file = Join-Path $InstallDir 'launch-args.txt'
    $text = if (Test-Path -LiteralPath $file) { Get-Content -Raw -LiteralPath $file } else { '' }
    $res = if ($text -match 'r_mode\s+(\d+x\d+)') { $Matches[1] } else { $null }
    $hz = if ($text -match 'com_maxfps\s+(\d+)') { [int]$Matches[1] } else { 0 }
    return @{ Resolution = $res; Refresh = $hz; Exclusive = (Test-Path -LiteralPath (Join-Path $InstallDir 'exclusive-fullscreen')) }
}

# O iniciador é o OpenBLOPSKit.exe da pasta de instalação (tools\KitLauncher.cs, compilado aqui pelo instalador): o
# Windows mostra o nome e o ícone do kit, nunca o PowerShell. Sem ele (compilação falhou), roda pelo conhost --headless.
$Script:LauncherExeName = 'OpenBLOPSKit.exe'

function Get-LauncherHost([string] $InstallDir) {
    $exe = Join-Path $InstallDir $Script:LauncherExeName
    if (Test-Path -LiteralPath $exe) { return $exe }
    return (Join-Path $env:SystemRoot 'System32\conhost.exe')
}

function Get-LauncherArgs([string] $InstallDir, [string] $Extra) {
    if (Test-Path -LiteralPath (Join-Path $InstallDir $Script:LauncherExeName)) { return "$Extra".Trim() }
    $launcher = Join-Path $InstallDir 'launch.ps1'
    return "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$launcher`" $Extra"
}

function New-KitLauncherExe([string] $Kit, [string] $InstallDir, [string] $IconPath) {
    # Compila tools\KitLauncher.cs em <instalação>\OpenBLOPSKit.exe com o ícone do kit. Devolve $true se deu certo.
    try {
        $out = Join-Path $InstallDir $Script:LauncherExeName
        $oldExe = Join-Path $InstallDir 'BlackOpsKit.exe'
        if (Test-Path -LiteralPath $oldExe) { Remove-Item -LiteralPath $oldExe -Force -ErrorAction SilentlyContinue }
        $provider = New-Object Microsoft.CSharp.CSharpCodeProvider
        $cp = New-Object System.CodeDom.Compiler.CompilerParameters
        $cp.GenerateExecutable = $true; $cp.OutputAssembly = $out
        $cp.CompilerOptions = '/target:winexe /optimize' + $(if ($IconPath -and (Test-Path -LiteralPath $IconPath)) { " /win32icon:`"$IconPath`"" })
        foreach ($r in 'System.dll', 'System.Core.dll', 'System.Windows.Forms.dll', ([psobject].Assembly.Location)) { [void]$cp.ReferencedAssemblies.Add($r) }
        $result = $provider.CompileAssemblyFromFile($cp, (Join-Path $Kit 'tools\KitLauncher.cs'))
        if ($result.Errors.HasErrors) { throw (($result.Errors | Select-Object -First 3 | ForEach-Object { $_.ToString() }) -join '; ') }
        return $true
    } catch {
        Write-Warn2 (L 'inst.noexe' $_.Exception.Message)
        return $false
    }
}

function New-LauncherShortcut([string] $Path, [string] $InstallDir, [string] $Extra, [string] $IconPath) {
    # Atalho .lnk que abre o iniciador sem janela de console.
    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut($Path)
    $lnk.TargetPath = Get-LauncherHost $InstallDir
    $lnk.Arguments = Get-LauncherArgs $InstallDir $Extra
    $lnk.WorkingDirectory = $InstallDir
    if ($IconPath) { $lnk.IconLocation = "$IconPath,0" }
    $lnk.WindowStyle = 7
    $lnk.Save()
}

function Assert-NoSmartAppControl {
    # O Controle Inteligente de Aplicativos do Windows 11 bloqueia programas sem assinatura digital (o jogo) e deixa o
    # PowerShell em modo restrito (o instalador). Não há exceção por programa: só desligando. Este código evita
    # chamadas .NET porque também precisa rodar no modo restrito.
    $policy = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue
    $state = if ($policy) { $policy.VerifiedAndReputablePolicyState } else { $null }   # 0 desligado, 1 ligado, 2 avaliação
    $restricted = $ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage'
    if ($state -ne 1 -and -not $restricted) { return }

    Write-Host ''
    Write-Host ('==> ' + (L 'sac.heading')) -ForegroundColor Yellow
    Write-Host ('    ' + (L 'sac.l1'))
    Write-Host ('    ' + (L 'sac.l2'))
    Write-Host ('    ' + (L 'sac.l3'))
    Write-Host ''
    Write-Host ('    ' + (L 'sac.l4'))
    Write-Host ('    ' + (L 'sac.l5'))
    Write-Host ''
    Read-Host ('    ' + (L 'sac.enter')) | Out-Null
    Start-Process 'windowsdefender://smartapp'
    exit 1
}

function Format-DisplayPath([string] $path) {
    # Mostra caminhos sem o nome de usuário (ex.: %LOCALAPPDATA%\OpenBLOPS-Kit).
    foreach ($v in 'LOCALAPPDATA', 'APPDATA', 'USERPROFILE') {
        $root = [Environment]::GetEnvironmentVariable($v)
        if ($root -and $path.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { return "%$v%" + $path.Substring($root.Length) }
    }
    return $path
}

function Install-SteamApi([string] $Kit, [string] $InstallDir) {
    # O steam_api.dll (Steamworks, da Valve) não vem no zip: sai do código do OpenBLOPS-NX no commit do VERSION.txt
    # e só é usado se o SHA-256 bater. O do jogo é antigo demais (não tem as funções SteamInternal_* do executável).
    $version = Get-Content -LiteralPath (Join-Path $Kit 'VERSION.txt') -Encoding UTF8
    $commit = ($version | Where-Object { $_ -match '^OpenBLOPS-NX commit ([0-9a-f]{40})' } | Select-Object -First 1) -replace '^OpenBLOPS-NX commit ', ''
    $want = ($version | Where-Object { $_ -match '^sha256 [0-9a-f]{64}\s+steam_api\.dll$' } | Select-Object -First 1) -replace '^sha256 ([0-9a-f]{64}).*$', '$1'
    if (-not $commit -or -not $want) { throw (L 'inst.steamapi.fail' 'VERSION.txt') }
    $dest = Join-Path $InstallDir 'steam_api.dll'
    $ok = { param($p) (Test-Path -LiteralPath $p) -and (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -eq $want }
    if (& $ok $dest) { return }
    $local = Join-Path $Kit 'bin\steam_api.dll'   # existe quando o kit foi compilado neste PC (build-from-source.ps1)
    if (& $ok $local) { Copy-Item -LiteralPath $local -Destination $dest -Force; return }
    Write-Info (L 'inst.steamapi.get')
    $tmp = Join-Path $env:TEMP ("steam_api-" + [guid]::NewGuid().ToString('N') + '.dll')
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $url = "https://raw.githubusercontent.com/HDErick/OpenBLOPS-NX/$commit/src/steam/redistributable_bin/steam_api.dll"
        try { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp } catch { throw (L 'inst.steamapi.fail' $_.Exception.Message) }
        if (-not (& $ok $tmp)) { throw (L 'inst.steamapi.fail' 'SHA-256') }
        New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
        Move-Item -LiteralPath $tmp -Destination $dest -Force
    } finally { Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue }
}

function Import-Kit {
    if (-not ('Bo1Kit.Steam' -as [type])) {
        $src = Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot 'Kit.cs')
        Add-Type -TypeDefinition $src -ReferencedAssemblies System.Drawing
    }
}

function Get-SteamRoot {
    $key = Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
    if ($key -and $key.SteamPath -and (Test-Path -LiteralPath $key.SteamPath)) {
        return (Resolve-Path -LiteralPath $key.SteamPath).Path
    }
    foreach ($p in "${env:ProgramFiles(x86)}\Steam", "$env:ProgramFiles\Steam") {
        if (Test-Path -LiteralPath (Join-Path $p 'steam.exe')) { return $p }
    }
    return $null
}

function Get-SteamLibraries([string] $steamRoot) {
    $libs = New-Object System.Collections.Generic.List[string]
    if ($steamRoot) { $libs.Add($steamRoot) }
    $vdf = Join-Path $steamRoot 'steamapps\libraryfolders.vdf'
    if ($steamRoot -and (Test-Path -LiteralPath $vdf)) {
        foreach ($m in [regex]::Matches((Get-Content -Raw -LiteralPath $vdf), '"path"\s+"([^"]+)"')) {
            $p = $m.Groups[1].Value -replace '\\\\', '\'
            if (-not $libs.Contains($p)) { $libs.Add($p) }
        }
    }
    return $libs
}

function Test-GameDir([string] $dir) {
    # [IO.Path]::Combine em vez de Join-Path: Join-Path dá erro quando o disco do caminho não existe
    if (-not $dir) { return $false }
    try {
        return (Test-Path -LiteralPath ([IO.Path]::Combine($dir, 'BlackOps.exe'))) -and
            (Test-Path -LiteralPath ([IO.Path]::Combine($dir, 'main'))) -and
            (Test-Path -LiteralPath ([IO.Path]::Combine($dir, 'zone')))
    } catch { return $false }
}

function Find-GameDir([string] $steamRoot) {
    # 1) bibliotecas que o Steam deste PC conhece; 2) pastas comuns em todos os discos
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($steamRoot) { foreach ($l in (Get-SteamLibraries $steamRoot)) { $candidates.Add($l) } }
    foreach ($drive in [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }) {
        foreach ($sub in 'SteamLibrary', 'Steam', 'Games\Steam', 'Jogos\Steam', 'Program Files (x86)\Steam', 'Program Files\Steam') {
            $candidates.Add((Join-Path $drive.RootDirectory.FullName $sub))
        }
    }
    foreach ($lib in $candidates) {
        # bibliotecas antigas do Steam podem apontar para um disco que não existe mais neste PC: pula
        if (-not (Test-Path -LiteralPath $lib)) { continue }
        $acf = [IO.Path]::Combine($lib, "steamapps\appmanifest_$Script:Bo1AppId.acf")
        $name = 'Call of Duty Black Ops'
        if (Test-Path -LiteralPath $acf) {
            $m = [regex]::Match((Get-Content -Raw -LiteralPath $acf), '"installdir"\s+"([^"]+)"')
            if ($m.Success) { $name = $m.Groups[1].Value }
        }
        $dir = [IO.Path]::Combine($lib, "steamapps\common\$name")
        if (Test-GameDir $dir) { return $dir }
    }
    return $null
}

function Select-GameDir {
    # Janela para a pessoa escolher a pasta do jogo. Aceita a própria pasta ou uma pasta acima dela
    # (ex.: ...\steamapps\common). Devolve $null se cancelar.
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Escolha a pasta "Call of Duty Black Ops" (a que tem BlackOps.exe)'
    $dialog.ShowNewFolderButton = $false
    for (;;) {
        if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        $picked = $dialog.SelectedPath
        foreach ($dir in $picked, (Join-Path $picked 'Call of Duty Black Ops'), (Join-Path $picked 'steamapps\common\Call of Duty Black Ops')) {
            if (Test-GameDir $dir) { return $dir }
        }
        [System.Windows.Forms.MessageBox]::Show("Essa pasta não tem o Black Ops (BlackOps.exe, main e zone):`n$picked", 'OpenBLOPS Kit') | Out-Null
    }
}

function Get-SteamAccounts([string] $steamRoot) {
    # Contas deste PC que têm o Black Ops; se nenhuma tiver, a última conta usada.
    $userdata = Join-Path $steamRoot 'userdata'
    if (-not (Test-Path -LiteralPath $userdata)) { return @() }
    $withGame = @()
    foreach ($d in Get-ChildItem -LiteralPath $userdata -Directory | Where-Object { $_.Name -match '^\d+$' -and $_.Name -ne '0' }) {
        $cfg = Join-Path $d.FullName 'config\localconfig.vdf'
        if ((Test-Path -LiteralPath $cfg) -and (Select-String -LiteralPath $cfg -Pattern "`"$Script:Bo1AppId`"" -SimpleMatch -Quiet)) {
            $withGame += $d.Name
        }
    }
    if ($withGame.Count) { return $withGame }
    $login = Join-Path $steamRoot 'config\loginusers.vdf'
    if (Test-Path -LiteralPath $login) {
        $text = Get-Content -Raw -LiteralPath $login
        foreach ($m in [regex]::Matches($text, '"(\d{17})"\s*\{([^}]*)\}')) {
            if ($m.Groups[2].Value -match '"MostRecent"\s+"1"') {
                return @([string]([uint64]$m.Groups[1].Value - 76561197960265728))
            }
        }
    }
    return @()
}

function Test-SteamRunning { return [bool](Get-Process -Name steam -ErrorAction SilentlyContinue) }

function Stop-SteamClient([string] $steamRoot, [switch] $Yes) {
    if (-not (Test-SteamRunning)) { return $false }
    if (-not $Yes) {
        $a = Read-Host ('    ' + (L 'steam.close'))
        if ($a -and $a -notmatch '^[sSyY]') { throw (L 'steam.cancelled') }
    }
    Start-Process -FilePath (Join-Path $steamRoot 'steam.exe') -ArgumentList '-shutdown'
    for ($i = 0; $i -lt 60 -and (Test-SteamRunning); $i++) { Start-Sleep -Seconds 1 }
    if (Test-SteamRunning) { throw (L 'steam.stuck') }
    return $true
}

function Start-SteamClient([string] $steamRoot) {
    # Abre o Steam como processo independente (via WMI). Se ele for filho deste console, ao iniciar do zero
    # ele derruba a janela do instalador, e a pessoa não vê o fim nem os erros.
    $exe = Join-Path $steamRoot 'steam.exe'
    $r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = "`"$exe`""; CurrentDirectory = $steamRoot }
    if ($r.ReturnValue -ne 0) { Write-Warn2 (L 'steam.noreopen' $r.ReturnValue) }
}

function Remove-Junction([string] $path) {
    # Apaga só o link, nunca o conteúdo da pasta do jogo.
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        [IO.Directory]::Delete($path, $false)
        return $true
    }
    return $false
}

function Remove-GridFiles([string] $grid, [uint32] $appid) {
    foreach ($suffix in 'p.jpg', '.jpg', '_hero.jpg', '_logo.png', '_icon.ico', '_icon.png', '.json') {
        $f = Join-Path $grid "$appid$suffix"
        if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force }
    }
}

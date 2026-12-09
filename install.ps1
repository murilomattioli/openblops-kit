<#
.SYNOPSIS
  Instala o OpenBLOPS (Black Ops 1 nativo, com split-screen) usando os arquivos do seu Black Ops de PC.

.DESCRIPTION
  1. Pergunta o idioma na primeira vez (English, Português (Brasil), Español) ou usa -Language.
  2. Acha o Black Ops em qualquer disco (bibliotecas do Steam deste PC). Se não achar, abre uma janela para escolher
     a pasta do jogo. Também dá para indicar com -GameDir.
  3. Copia os arquivos do kit para -InstallDir e liga as pastas main/zone do jogo (sem copiar nem alterar o jogo).
  4. Janela sem borda na resolução e nos Hz do monitor principal (FPS = Hz); -ExclusiveFullscreen para tela cheia.
  5. Gera ícone e logo com selo de split-screen a partir dos arquivos do próprio jogo.
  6. Cria atalhos no Menu Iniciar (abrem direto) e na Área de Trabalho (abrem pelo Steam), com nomes no idioma escolhido.
     Entrar numa partida, Meu IP, Controles e Reportar problema ficam no painel do F6, dentro do jogo.
  7. Adiciona Zumbis e Multiplayer ao Steam com capa, ícone e logo (Steam Input funciona).
  Guarda em <instalação>\setup o necessário para o iniciador refazer o Steam depois (-SteamRefresh), sem o zip.

.EXAMPLE
  .\install.ps1
  .\install.ps1 -Language en -GameDir "<pasta do jogo>\Call of Duty Black Ops" -NoSteam
#>
param(
    [string] $GameDir,
    [string] $InstallDir = (Join-Path $env:LOCALAPPDATA 'OpenBLOPS-Kit'),
    [switch] $NoSteam,              # não mexe no Steam
    [switch] $Yes,                  # não pergunta antes de fechar o Steam
    [string] $Resolution,           # ex.: 1920x1080 (padrão: a do monitor principal)
    [int]    $Refresh,              # ex.: 165 (padrão: o do monitor principal)
    [ValidateSet('', 'en', 'pt-BR', 'es')] [string] $Language = '', # idioma das janelas e atalhos
    [string] $TestSteamUserdata,    # só para testes: pasta userdata alternativa; não fecha o Steam
    [switch] $Update,               # usado pelo iniciador: só troca os arquivos do kit (sem Steam e sem atalhos do Steam)
    [switch] $SteamRefresh,         # usado pelo iniciador: refaz só as entradas do Steam e os atalhos (fecha e reabre o Steam)
    [ValidateSet('', 'sp', 'mp')] [string] $RelaunchGame = '', # após -SteamRefresh, abre o jogo com o iniciador novo
    [switch] $RelaunchJoin,
    [switch] $ExclusiveFullscreen   # tela cheia exclusiva do jogo original em vez da janela sem borda (Alt+Tab pode travar)
)

. (Join-Path $PSScriptRoot 'tools\common.ps1')
[void](Initialize-KitLanguage $InstallDir $Language)   # mensagens do aviso abaixo já no idioma salvo ou do Windows
Assert-NoSmartAppControl

$kitFiles = @('bin\OpenBLOPS.exe', 'bin\OpenBLOPS-MP.exe', 'bin\LICENSE-OpenBLOPS-GPL3.txt',
    'VERSION.txt', 'tools\ui.ps1', 'tools\strings.ps1')

$setupFiles = @('install.ps1', 'VERSION.txt', 'tools\common.ps1', 'tools\Kit.cs', 'tools\KitLauncher.cs', 'tools\strings.ps1', 'tools\ui.ps1')

function Copy-SetupFiles([string] $from) {
    # Cópia do instalador na pasta de instalação, para o iniciador refazer o Steam (-SteamRefresh) sem o zip do kit.
    $setup = Join-Path $InstallDir 'setup'
    New-Item -ItemType Directory -Force -Path (Join-Path $setup 'tools') | Out-Null
    foreach ($f in $setupFiles) { Copy-Item -LiteralPath (Join-Path $from $f) -Destination (Join-Path $setup $f) -Force }
}

function Set-StartMenuShortcuts([string] $startDir, [string] $iconPath) {
    # Apaga os atalhos do kit em qualquer idioma e cria os do idioma atual.
    New-Item -ItemType Directory -Force -Path $startDir | Out-Null
    foreach ($n in Get-AllShortcutFiles) {
        $p = Join-Path $startDir "$n.lnk"
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
    }
    New-LauncherShortcut (Join-Path $startDir "$(Get-ShortcutFile sp).lnk") $InstallDir '-Game sp' $iconPath
    New-LauncherShortcut (Join-Path $startDir "$(Get-ShortcutFile mp).lnk") $InstallDir '-Game mp' $iconPath
}

if ($Update) {
    # Atualização feita pelo iniciador (launch.ps1): troca executáveis, textos, VERSION e o próprio iniciador. O jogo,
    # o Steam e as configurações ficam como estão. Falha (por exemplo, jogo aberto) devolve código 1.
    if (-not (Test-Path -LiteralPath (Join-Path $InstallDir 'launch-args.txt'))) { Write-Warn2 (L 'inst.oldinstall'); exit 1 }
    foreach ($f in $kitFiles) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination $InstallDir -Force }
    try { Install-SteamApi $PSScriptRoot $InstallDir } catch { Write-Warn2 $_.Exception.Message; exit 1 }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'tools\launch.ps1') -Destination (Join-Path $InstallDir 'launch.ps1') -Force
    Copy-SetupFiles $PSScriptRoot
    Get-ChildItem -LiteralPath $InstallDir -File | Unblock-File

    # Migração: opções de tela no formato atual (janela sem borda, a menos que a pessoa tenha escolhido
    # -ExclusiveFullscreen), idioma salvo e os atalhos do Menu Iniciar, se eles apontam para esta instalação.
    $settings = Get-LaunchSettings $InstallDir
    if ($settings.Resolution -and $settings.Refresh) {
        Set-Content -LiteralPath (Join-Path $InstallDir 'launch-args.txt') -Value (New-LaunchArgs $settings.Resolution $settings.Refresh -Exclusive:$settings.Exclusive) -Encoding ASCII
    }
    Set-Content -LiteralPath (Join-Path $InstallDir 'language.txt') -Value $Script:KitLanguage -Encoding ASCII
    $icon = Join-Path $InstallDir 'art\icon.ico'
    [void](New-KitLauncherExe $PSScriptRoot $InstallDir $icon)
    $startDir = Join-Path ([Environment]::GetFolderPath('Programs')) $Script:StartMenuFolder
    $shell = New-Object -ComObject WScript.Shell
    $owned = @(Get-ChildItem -LiteralPath $startDir -Filter '*.lnk' -ErrorAction SilentlyContinue |
        Where-Object { $l = $shell.CreateShortcut($_.FullName); $l.Arguments -like "*$InstallDir*" -or $l.TargetPath -like "$InstallDir*" })
    if ($owned.Count) {
        Set-StartMenuShortcuts $startDir $icon
        # Entrar numa partida, Meu IP e Reportar problema foram para o painel do F6: saem da Área de Trabalho
        $desktop = [Environment]::GetFolderPath('Desktop')
        foreach ($n in Get-AllShortcutFiles 'join', 'ip', 'report') {
            foreach ($ext in '.url', '.lnk') { $p = Join-Path $desktop "$n$ext"; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } }
        }
    }
    Write-Ok (L 'inst.updated' (Get-Content -LiteralPath (Join-Path $InstallDir 'VERSION.txt') | Select-Object -First 1))
    exit 0
}

Import-Kit
Add-Type -AssemblyName System.Windows.Forms

# Idioma: -Language, o já salvo nesta instalação, ou a janela de escolha (primeira instalação)
. (Join-Path $PSScriptRoot 'tools\ui.ps1')
$lang = Initialize-KitLanguage $InstallDir $Language -Ask:(-not $SteamRefresh)
$kit = $PSScriptRoot
if ($SteamRefresh) {
    # Sem console: qualquer erro vira uma janela do kit e uma linha no update.log.
    trap {
        $msg = $_.Exception.Message
        try { Add-Content -LiteralPath (Join-Path $InstallDir 'update.log') -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + "  install -SteamRefresh falhou: $msg") -Encoding UTF8 } catch { }
        [void](Show-KitDialog -IconPath (Join-Path $InstallDir 'art\icon.ico') -Title 'OpenBLOPS Kit' -Heading (L 'steam.refresh.fail.heading') -Text (L 'steam.refresh.fail.text' $msg) -Buttons (L 'common.close'))
        exit 1
    }
    if (-not (Test-Path -LiteralPath (Join-Path $InstallDir 'launch-args.txt'))) { throw (L 'inst.oldinstall') }
}
$version = Get-Content -Raw -LiteralPath (Join-Path $kit 'VERSION.txt')

Write-Host "OpenBLOPS Kit" -ForegroundColor White
Write-Host (($version.Trim() -split "`n")[0..1] -join ' · ')
Write-Host (L 'inst.lang' $Script:KitLanguages[$lang])

if ($SteamRefresh) {
    # Só Steam e atalhos: usa a arte que a instalação já gerou.
    $steamRoot = Get-SteamRoot
    $art = Join-Path $InstallDir 'art'
    $iconPath = Join-Path $art 'icon.ico'
    $existing = { param($f) $p = Join-Path $art $f; if (Test-Path -LiteralPath $p) { $p } else { $null } }
    $capsule = & $existing 'capsule.jpg'; $header = & $existing 'header.jpg'; $hero = & $existing 'hero.jpg'; $logo = & $existing 'logo.png'
} else {
    # --- 1. Jogo -------------------------------------------------------------------------------
    Write-Step (L 'inst.searching')
    $steamRoot = Get-SteamRoot
    if ($GameDir) {
        if (-not (Test-GameDir $GameDir)) { throw (L 'inst.badgamedir' $GameDir) }
    } else {
        $GameDir = Find-GameDir $steamRoot
        if (-not $GameDir) {
            Write-Info (L 'inst.pickfolder')
            $GameDir = Select-GameDir
            if (-not $GameDir) { throw (L 'inst.cancelled') }
        }
    }
    $GameDir = (Resolve-Path -LiteralPath $GameDir).Path
    $zones = @(Get-ChildItem -LiteralPath (Join-Path $GameDir 'zone') -Recurse -Filter 'zombie_*.ff' | Where-Object { $_.Name -notmatch '_patch' })
    Write-Ok (L 'inst.game' (Format-DisplayPath $GameDir))
    Write-Info (L 'inst.maps' $zones.Count)

    # --- 2. Arquivos ---------------------------------------------------------------------------
    Write-Step (L 'inst.installing' (Format-DisplayPath $InstallDir))
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    foreach ($f in $kitFiles) { Copy-Item -LiteralPath (Join-Path $kit $f) -Destination $InstallDir -Force }
    Install-SteamApi $kit $InstallDir
    Copy-Item -LiteralPath (Join-Path $kit 'tools\launch.ps1') -Destination (Join-Path $InstallDir 'launch.ps1') -Force
    Copy-SetupFiles $kit
    Set-Content -LiteralPath (Join-Path $InstallDir 'language.txt') -Value $lang -Encoding ASCII
    foreach ($f in 'binkw32.dll', 'localization.txt') {
        $src = Join-Path $GameDir $f
        if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination $InstallDir -Force }
        else { Write-Warn2 (L 'inst.missingfile' $f) }
    }
    foreach ($name in 'main', 'zone') {
        $link = Join-Path $InstallDir $name
        $target = Join-Path $GameDir $name
        if (Test-Path -LiteralPath $link) {
            if (-not (Remove-Junction $link)) { throw (L 'inst.notlink' $link) }
        }
        New-Item -ItemType Junction -Path $link -Target $target | Out-Null
    }
    Get-ChildItem -LiteralPath $InstallDir -File | Unblock-File
    Write-Ok (L 'inst.copied')

    # --- 3. Vídeo ------------------------------------------------------------------------------
    Write-Step (L 'inst.display')
    $mode = [Bo1Kit.Monitor]::CurrentMode([System.Windows.Forms.Screen]::PrimaryScreen.DeviceName)
    if (-not $Resolution) { $Resolution = "$($mode[0])x$($mode[1])" }
    if (-not $Refresh) { $Refresh = $mode[2] }
    $launch = New-LaunchArgs $Resolution $Refresh -Exclusive:$ExclusiveFullscreen
    Set-Content -LiteralPath (Join-Path $InstallDir 'launch-args.txt') -Value $launch -Encoding ASCII
    $marker = Join-Path $InstallDir 'exclusive-fullscreen'
    if ($ExclusiveFullscreen) {
        Set-Content -LiteralPath $marker -Value 'install -ExclusiveFullscreen' -Encoding ASCII
        Write-Ok (L 'inst.exclusive' $Resolution $Refresh)
    } else {
        if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker -Force }
        Write-Ok (L 'inst.borderless' $Resolution $Refresh)
    }

    # --- 4. Arte -------------------------------------------------------------------------------
    Write-Step (L 'inst.art')
    $art = Join-Path $InstallDir 'art'
    New-Item -ItemType Directory -Force -Path $art | Out-Null
    $iconSrc = [Bo1Kit.IconExtractor]::Largest((Join-Path $GameDir 'BlackOps.exe'))
    $icon = [Bo1Kit.Art]::Icon($iconSrc)
    $icon.Save((Join-Path $art 'icon.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    [Bo1Kit.Art]::SaveIco($icon, (Join-Path $art 'icon.ico'))
    $iconPath = Join-Path $art 'icon.ico'
    Write-Ok (L 'inst.icon')
    [void](New-KitLauncherExe $kit $InstallDir $iconPath)

    function Get-SteamArt([string] $file, [string[]] $cacheNames) {
        # Primeiro o cache local do Steam (imagens que o Steam já baixou para o seu jogo), depois o servidor público de imagens da Steam.
        $out = Join-Path $art $file
        if ($steamRoot) {
            foreach ($n in $cacheNames) {
                foreach ($c in (Join-Path $steamRoot "appcache\librarycache\$Script:Bo1AppId\$n"), (Join-Path $steamRoot "appcache\librarycache\${Script:Bo1AppId}_$n")) {
                    if (Test-Path -LiteralPath $c) { Copy-Item -LiteralPath $c -Destination $out -Force; return $out }
                }
            }
        }
        foreach ($n in $cacheNames) {
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                Invoke-WebRequest -UseBasicParsing -Uri "https://cdn.cloudflare.steamstatic.com/steam/apps/$Script:Bo1AppId/$n" -OutFile $out
                return $out
            } catch { }
        }
        return $null
    }

    $capsule = $null
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $capsule = Join-Path $art 'capsule.jpg'
        Invoke-WebRequest -UseBasicParsing -Uri "https://cdn.cloudflare.steamstatic.com/steam/apps/$Script:Bo1AppId/library_600x900_2x.jpg" -OutFile $capsule
    } catch { $capsule = Get-SteamArt 'capsule.jpg' @('library_600x900.jpg') }
    $header = Get-SteamArt 'header.jpg' @('header.jpg')
    $hero = Get-SteamArt 'hero.jpg' @('library_hero.jpg')
    $logoSrc = Get-SteamArt 'logo-original.png' @('logo.png')
    $logo = $null
    if ($logoSrc) {
        $logoBmp = New-Object System.Drawing.Bitmap $logoSrc
        $logoImg = [Bo1Kit.Art]::Logo($logoBmp)
        $logoBmp.Dispose()
        $logo = Join-Path $art 'logo.png'
        $logoImg.Save($logo, [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Ok (L 'inst.logo')
    } else { Write-Warn2 (L 'inst.nologo') }
    if (-not $capsule -or -not $hero) { Write-Warn2 (L 'inst.nocovers') }
}

# --- 5. Atalhos ----------------------------------------------------------------------------
Write-Step (L 'inst.shortcuts')
# Em teste (-TestSteamUserdata), os atalhos vão para uma pasta de teste e não substituem os reais.
$shortcutRoot = if ($TestSteamUserdata) { Join-Path $TestSteamUserdata '_atalhos' } else { $null }
$startDir = if ($shortcutRoot) { Join-Path $shortcutRoot 'MenuIniciar' } else { Join-Path ([Environment]::GetFolderPath('Programs')) $Script:StartMenuFolder }
# Todos os atalhos abrem o iniciador (launch.ps1), que verifica atualizações e então abre o jogo.
Set-StartMenuShortcuts $startDir $iconPath
Write-Ok (L 'inst.startmenu' $Script:StartMenuFolder)
$games = @(
    @{ key = 'sp';   extra = '-Game sp' },
    @{ key = 'mp';   extra = '-Game mp' }
)

# --- 6. Steam ------------------------------------------------------------------------------
$runIds = @{}
if (-not $NoSteam -and ($steamRoot -or $TestSteamUserdata)) {
    Write-Step (L 'inst.steam')
    if ($TestSteamUserdata) {
        $accounts = @(Get-ChildItem -LiteralPath $TestSteamUserdata -Directory | Where-Object { $_.Name -match '^\d+$' } | ForEach-Object Name)
        $userdata = $TestSteamUserdata; $wasRunning = $false
    } else {
        $accounts = @(Get-SteamAccounts $steamRoot)
        $userdata = Join-Path $steamRoot 'userdata'
        if ($accounts.Count) { $wasRunning = Stop-SteamClient $steamRoot -Yes:$Yes }
    }
    if (-not $accounts.Count) { Write-Warn2 (L 'inst.noaccount') }
    $backupDir = Join-Path $InstallDir 'backup'
    $currentNames = @($games | ForEach-Object { Get-SteamName $_.key })
    $otherNames = @(Get-AllSteamNames | Where-Object { $currentNames -notcontains $_ })
    foreach ($acc in $accounts) {
        $cfg = Join-Path $userdata "$acc\config"
        $vdfPath = Join-Path $cfg 'shortcuts.vdf'
        $grid = Join-Path $cfg 'grid'
        New-Item -ItemType Directory -Force -Path $grid, $backupDir | Out-Null
        if (Test-Path -LiteralPath $vdfPath) {
            Copy-Item -LiteralPath $vdfPath -Destination (Join-Path $backupDir ("shortcuts-$acc-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.vdf'))
        }
        $root = [Bo1Kit.Steam]::Load($vdfPath)
        # entradas do kit em outro idioma (troca de idioma) saem, com a arte delas
        foreach ($e in @($root.Children)) {
            $n = $e.Get('AppName')
            if ($n -and $otherNames -contains $n.Text) { Remove-GridFiles $grid $e.Get('appid').Int }
        }
        [void][Bo1Kit.Steam]::Remove($root, $otherNames)
        foreach ($g in $games) {
            $name = Get-SteamName $g.key
            # appid antigo (outra pasta de instalação) para limpar a arte órfã
            $old = $root.Children | Where-Object { $_.Get('AppName') -and $_.Get('AppName').Text -eq $name } | ForEach-Object { $_.Get('appid').Int }
            $appid = [Bo1Kit.Steam]::Upsert($root, $name, (Get-LauncherHost $InstallDir), $InstallDir, $iconPath, (Get-LauncherArgs $InstallDir $g.extra))
            foreach ($o in @($old)) { if ($o -and $o -ne $appid) { Remove-GridFiles $grid $o } }
            if ($capsule) { Copy-Item -LiteralPath $capsule -Destination (Join-Path $grid "${appid}p.jpg") -Force }
            if ($header)  { Copy-Item -LiteralPath $header  -Destination (Join-Path $grid "$appid.jpg") -Force }
            if ($hero)    { Copy-Item -LiteralPath $hero    -Destination (Join-Path $grid "${appid}_hero.jpg") -Force }
            if ($logo)    {
                Copy-Item -LiteralPath $logo -Destination (Join-Path $grid "${appid}_logo.png") -Force
                Set-Content -LiteralPath (Join-Path $grid "$appid.json") -Encoding ASCII -Value '{"nVersion":1,"logoPosition":{"pinnedPosition":"BottomLeft","nWidthPct":36,"nHeightPct":62}}'
            }
            $runIds[$g.key] = [Bo1Kit.Steam]::RunGameId($appid)
        }
        [Bo1Kit.Steam]::Save($root, $vdfPath)
        Write-Ok (L 'inst.steamdone')
    }
    if ($wasRunning) { Start-SteamClient $steamRoot; Write-Info (L 'inst.steamreopen') }
    # Formato atual das entradas no Steam, para o iniciador saber que não precisa refazer
    if ($accounts.Count -and -not $TestSteamUserdata) {
        Set-Content -LiteralPath (Join-Path $InstallDir 'steam-layout.txt') -Value "$Script:SteamLayout $lang" -Encoding ASCII
        Remove-Item -LiteralPath (Join-Path $InstallDir 'steam-refresh-later.txt') -ErrorAction SilentlyContinue
    }
}

$desktop = if ($shortcutRoot) { Join-Path $shortcutRoot 'AreaDeTrabalho' } else { [Environment]::GetFolderPath('Desktop') }
New-Item -ItemType Directory -Force -Path $desktop | Out-Null
foreach ($n in Get-AllShortcutFiles) {   # atalhos do kit em qualquer idioma saem; os do idioma atual voltam abaixo
    foreach ($ext in '.url', '.lnk') { $p = Join-Path $desktop "$n$ext"; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } }
}
foreach ($g in $games) {
    $file = Get-ShortcutFile $g.key
    if ($runIds[$g.key]) {
        Set-Content -LiteralPath (Join-Path $desktop "$file.url") -Encoding ASCII -Value @('[InternetShortcut]', "URL=steam://rungameid/$($runIds[$g.key])", "IconFile=$iconPath", 'IconIndex=0')
    } else {
        New-LauncherShortcut (Join-Path $desktop "$file.lnk") $InstallDir $g.extra $iconPath
    }
}
Write-Ok $(if ($runIds.Count) { L 'inst.desktop.steam' } else { L 'inst.desktop.direct' })

if ($SteamRefresh) {
    if ($RelaunchGame) {
        $exe = Join-Path $InstallDir $Script:LauncherExeName
        $extra = @('-Game', $RelaunchGame) + $(if ($RelaunchJoin) { @('-Join') } else { @() })
        if (Test-Path -LiteralPath $exe) { Start-Process -FilePath $exe -ArgumentList $extra }
        else {
            $relaunch = @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$(Join-Path $InstallDir 'launch.ps1')`"") + $extra
            Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\conhost.exe') -ArgumentList $relaunch
        }
        exit 0
    }
    [void](Show-KitDialog -IconPath $iconPath -Title 'OpenBLOPS Kit' -Heading (L 'steam.refresh.done.heading') -Text (L 'steam.refresh.done.text') -Buttons (L 'common.close'))
    exit 0
}
Write-Host ("`n" + (L 'inst.done')) -ForegroundColor Green

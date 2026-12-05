<#
.SYNOPSIS
  Iniciador do kit: vê se há versão nova nas releases do GitHub, atualiza se a pessoa aceitar e abre o jogo.

.DESCRIPTION
  Fica na pasta de instalação (launch.ps1, com ui.ps1 ao lado) e é o alvo dos atalhos do Steam, da Área de Trabalho e
  do Menu Iniciar, pelo OpenBLOPSKit.exe (KitLauncher.cs): roda em segundo plano e só mostra as janelas do kit (ui.ps1).
  - Sem internet, GitHub fora do ar ou qualquer erro na verificação: abre o jogo normalmente.
  - A atualização troca só os arquivos do kit (install.ps1 -Update); não mexe no Steam nem nos atalhos.
  - Espera o jogo fechar, para o Steam manter o jogo "em execução" (Steam Input e sobreposição).
  - -Join: pergunta o IP do host (lembra o último) e abre o jogo já entrando na partida, sem console.
  - Com o jogo aberto, F6 abre o painel do kit (Online, Controles, Ajuda) por cima do jogo; o jogo executa o que o painel
    pede lendo kit-command.txt (patch 0003): entrar numa partida e trocar o controle do jogador 2.
  - Ao abrir: divide os controles do split-screen (com 1 controle, ele vai para o jogador 2 e o teclado fica com o 1).
  - -ShowIp: mostra o IP do Radmin VPN de quem vai hospedar e copia.
  - -Report: janela para descrever o problema e enviar o relatório com os logs (sem dados pessoais).
  - Ao fechar o jogo: se fechou com erro, oferece o relatório; se não, de vez em quando agradece e pede feedback.
  - Arquivos na pasta de instalação: "noupdate" desliga a atualização; "noreport" desliga as perguntas; "autoreport"
    envia relatórios de crash sem perguntar; "nofeedback" desliga o "Obrigado por jogar".
#>
param(
    [ValidateSet('sp', 'mp')] [string] $Game = 'sp',
    [switch] $Join,
    [switch] $ShowIp,
    [switch] $Report
)

$ErrorActionPreference = 'Stop'
$dir = $PSScriptRoot
$repo = 'murilomattioli/openblops-kit'
$Script:ReportRelay = 'https://bo1-kit-reports.bo1-kit.workers.dev/report'   # relay/worker.js na Cloudflare
$log = Join-Path $dir 'update.log'
$icon = Join-Path $dir 'art\icon.ico'
. (Join-Path $dir 'ui.ps1')
. (Join-Path $dir 'strings.ps1')
# Idioma: o salvo (language.txt); na primeira vez, pergunta, já sugerindo o do Windows
$languageFile = Join-Path $dir 'language.txt'
if (Test-Path -LiteralPath $languageFile) { Set-KitLanguage (Get-Content -Raw -LiteralPath $languageFile).Trim() }
else {
    $default = Get-KitDefaultLanguage
    $codes = @($default) + @($Script:KitLanguages.Keys | Where-Object { $_ -ne $default })
    Set-KitLanguage $default
    $pick = Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading (L 'lang.heading') -Text (L 'lang.text') `
        -Choices (Get-KitLanguageChoices $codes) -Buttons (L 'lang.continue')
    $chosen = if ($pick.Index -eq 0 -and $null -ne $pick.Choice) { $codes[$pick.Choice] } else { $default }
    Set-KitLanguage $chosen
    Set-Content -LiteralPath $languageFile -Value $chosen -Encoding ASCII
}

function Write-Log([string] $text) {
    try { Add-Content -LiteralPath $log -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $text) -Encoding UTF8 } catch { }
}

function Get-InstalledTag {
    $file = Join-Path $dir 'VERSION.txt'
    if (Test-Path -LiteralPath $file) {
        $m = Select-String -LiteralPath $file -Pattern '^kit:\s*(v[0-9][0-9.]*)' | Select-Object -First 1
        if ($m) { return $m.Matches[0].Groups[1].Value }
    }
    return 'v0.0.0'
}

function ConvertTo-KitVersion([string] $tag) {
    try { return [version]($tag.TrimStart('v')) } catch { return [version]'0.0' }
}

function Test-IPv4Address([string] $text) {
    if ($text -notmatch '^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})(:(\d{1,5}))?$') { return $false }
    return @($Matches[1], $Matches[2], $Matches[3], $Matches[4] | Where-Object { [int]$_ -gt 255 }).Count -eq 0
}

function Show-MyIp {
    # Para quem vai hospedar: mostra o IP do Radmin VPN em destaque e já copia.
    $all = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' })
    $radmin = @($all | Where-Object { $_.InterfaceAlias -like '*Radmin*' })[0]
    $others = @($all | Where-Object { -not $radmin -or $_.IPAddress -ne $radmin.IPAddress } | ForEach-Object { "$($_.IPAddress)  ($($_.InterfaceAlias))" })
    if ($radmin) {
        Set-Clipboard -Value $radmin.IPAddress
        $details = (L 'ip.details') + $(if ($others.Count) { "`n`n" + (L 'ip.samehouse' ($others -join ', ')) })
        $r = Show-KitDialog -IconPath $icon -Title (L 'ip.title') -Heading (L 'ip.heading') -Text (L 'ip.text') `
            -Big $radmin.IPAddress -Details $details -Buttons (L 'ip.copyagain'), (L 'common.close')
        if ($r.Index -eq 0) { Set-Clipboard -Value $radmin.IPAddress }
    } else {
        $r = Show-KitDialog -IconPath $icon -Title (L 'ip.title') -Heading (L 'ip.noradmin.heading') -Text (L 'ip.noradmin.text') `
            -Details $(if ($others.Count) { L 'ip.noradmin.lan' ($others -join ', ') }) -Buttons (L 'ip.noradmin.get'), (L 'common.close')
        if ($r.Index -eq 0) { Start-Process 'https://www.radmin-vpn.com/' }
    }
}

function Test-HostMatch([string] $address, [int] $timeoutMs = 2000) {
    # Pergunta ao host se há partida aberta: o servidor do jogo responde "challengeResponse" a um "getchallenge"
    # (o primeiro passo de qualquer conexão, sem efeito colateral). Sem resposta: IP errado, host sem partida aberta,
    # Radmin desligado ou Firewall bloqueando.
    $ip, $port = $address -split ':', 2
    if (-not $port) { $port = 3074 }
    $udp = New-Object System.Net.Sockets.UdpClient
    try {
        $udp.Client.ReceiveTimeout = $timeoutMs
        $packet = [byte[]](0xFF, 0xFF, 0xFF, 0xFF) + [Text.Encoding]::ASCII.GetBytes("getchallenge`n")
        [void]$udp.Send($packet, $packet.Length, $ip, [int]$port)
        $remote = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
        $data = $udp.Receive([ref]$remote)
        return ([Text.Encoding]::ASCII.GetString($data) -match 'challengeResponse')
    } catch { return $false } finally { $udp.Close() }
}

function Get-IpFromText([string] $text) {
    # Acha um IP (com porta opcional) dentro de qualquer texto, por exemplo "meu ip é 26.12.34.56".
    foreach ($m in [regex]::Matches("$text", '\b\d{1,3}(\.\d{1,3}){3}(:\d{1,5})?\b')) {
        if (Test-IPv4Address $m.Value) { return $m.Value }
    }
    return $null
}

function Read-KitHosts([string] $file) {
    # hosts.txt: uma linha por IP, "ip<TAB>adicionado<TAB>último uso" (datas yyyy-MM-dd); linhas antigas só com o IP valem
    $list = @()
    if (-not (Test-Path -LiteralPath $file)) { return $list }
    foreach ($line in Get-Content -LiteralPath $file) {
        $f = $line.Trim() -split "`t"
        if (-not (Test-IPv4Address $f[0])) { continue }
        $d = { param($x) $v = [datetime]::MinValue; if ($x -and [datetime]::TryParseExact($x, 'yyyy-MM-dd', $null, 'None', [ref]$v)) { $v } else { $null } }
        $list += [pscustomobject]@{ Ip = $f[0]; Added = (& $d $f[1]); Used = (& $d $f[2]) }
    }
    return $list
}

function Format-KitDay($date) {
    # "hoje", "ontem", "há 3 dias" até uma semana; depois a data curta no idioma do kit (ex.: 12 nov)
    $days = ((Get-Date).Date - $date.Date).Days
    if ($days -le 0) { return L 'common.today' }
    if ($days -eq 1) { return L 'common.yesterday' }
    if ($days -lt 7) { return L 'common.daysago' $days }
    $culture = try { [Globalization.CultureInfo]::GetCultureInfo($(if ($Script:KitLanguage -eq 'en') { 'en-US' } else { $Script:KitLanguage })) } catch { [Globalization.CultureInfo]::InvariantCulture }
    return $date.ToString('d MMM', $culture).TrimEnd('.')
}

function Get-HostFieldArgs {
    # Argumentos do campo de IP (New-KitInputField): IPs recentes com datas, colar, X para remover.
    $hostsFile = Join-Path $dir 'hosts.txt'
    $recent = @(Read-KitHosts $hostsFile)
    $clip = try { Get-IpFromText ([System.Windows.Forms.Clipboard]::GetText()) } catch { $null }
    $initial = if ($clip) { $clip } elseif ($recent.Count) { $recent[0].Ip } else { '' }
    $args_ = @{
        InputLabel = (L 'join.label'); InputText = $initial; Placeholder = (L 'join.placeholder')
        PasteButton = $true; PasteLabel = (L 'join.paste'); PasteFilter = { param($t) $ip = Get-IpFromText $t; if ($ip) { $ip } else { $t } }
    }
    if ($recent.Count) {
        $details = @($recent | ForEach-Object { if ($_.Used -and $_.Added) { L 'join.used' (Format-KitDay $_.Used) (Format-KitDay $_.Added) } else { '' } })
        $args_.Chips = @($recent | ForEach-Object Ip); if (($details -join '')) { $args_.ChipsDetail = $details }
        $args_.ChipRemoveTip = L 'join.remove.tip'
        $args_.ChipRemove = {
            param($ip)
            $c = Show-KitDialog -IconPath $icon -Title (L 'join.title') -Heading (L 'join.remove.heading') -Text (L 'join.remove.text' $ip) `
                -Buttons (L 'join.remove.go'), (L 'common.cancel')
            if ($c.Index -ne 0) { return $false }
            $f = Join-Path $dir 'hosts.txt'
            $keep = @(Get-Content -LiteralPath $f | Where-Object { ($_.Trim() -split "`t")[0] -ne $ip })
            Set-Content -LiteralPath $f -Value $keep -Encoding ASCII
            return $true
        }
    }
    return $args_
}

function Save-HostUse([string] $ip) {
    # Guarda o IP no topo dos recentes (até 8), mantendo a data em que entrou e marcando o último uso hoje.
    $hostsFile = Join-Path $dir 'hosts.txt'
    $recent = @(Read-KitHosts $hostsFile)
    $today = (Get-Date).ToString('yyyy-MM-dd')
    $same = @($recent | Where-Object Ip -eq $ip)[0]
    $added = if ($same -and $same.Added) { $same.Added.ToString('yyyy-MM-dd') } else { $today }
    $lines = @("$ip`t$added`t$today") + @($recent | Where-Object Ip -ne $ip | ForEach-Object {
        if ($_.Added) { "$($_.Ip)`t$($_.Added.ToString('yyyy-MM-dd'))`t$($_.Used.ToString('yyyy-MM-dd'))" } else { $_.Ip }
    }) | Select-Object -First 8
    Set-Content -LiteralPath $hostsFile -Value $lines -Encoding ASCII
}

function Send-GameCommand([string] $command) {
    # O jogo (patch 0003) lê kit-command.txt a cada 1/4 de segundo e executa só comandos de rede e o controle do
    # jogador 2. Grava num temporário e renomeia, para nunca ler pela metade; junta com um comando ainda não lido.
    $cmdFile = Join-Path $dir 'kit-command.txt'
    $pending = if (Test-Path -LiteralPath $cmdFile) { (Get-Content -Raw -LiteralPath $cmdFile -ErrorAction SilentlyContinue) } else { '' }
    $text = (@($pending.Trim(), $command) | Where-Object { $_ }) -join ';'
    Set-Content -LiteralPath "$cmdFile.tmp" -Value $text -Encoding ASCII
    Move-Item -LiteralPath "$cmdFile.tmp" -Destination $cmdFile -Force
    Write-Log "comando para o jogo: $command"
}

function Get-KitPads {
    # Controles conectados (slots XInput). $Script:KitFakePads simula controles nos testes das janelas.
    if ($null -ne $Script:KitFakePads) { return @($Script:KitFakePads) }
    return @([Bo1KitUi.Native]::ConnectedPads())
}

function Get-PlayerTwoPad {
    # Controle do jogador 2 (slot XInput): o escolhido no painel, se estiver conectado; senão, com 1 controle ele vai
    # para o jogador 2 (o teclado fica com o 1); com 2 ou mais, o segundo controle. -1 = nenhum controle.
    $pads = @(Get-KitPads)
    $saved = Join-Path $dir 'controller-p2.txt'
    if (Test-Path -LiteralPath $saved) {
        $n = -1
        if ([int]::TryParse((Get-Content -Raw -LiteralPath $saved).Trim(), [ref]$n) -and $pads -contains $n) { return $n }
    }
    if ($pads.Count -eq 0) { return -1 }
    if ($pads.Count -eq 1) { return $pads[0] }
    return $pads[1]
}

function Add-HubOnline($page) {
    $ui = $Script:KitUi
    $page.Controls.Add((New-KitSectionTitle (L 'join.heading') 2))
    $page.Controls.Add((New-KitLabel (L 'hub.join.short') (New-KitFont 9.5) $ui.Muted 4 0))
    # Campo + Entrar na mesma linha, com a mesma altura
    $joinRow = New-Object System.Windows.Forms.FlowLayoutPanel
    $joinRow.AutoSize = $true; $joinRow.WrapContents = $false; $joinRow.Margin = New-Object System.Windows.Forms.Padding(0, 12, 0, 0)
    $joinRow.BackColor = $ui.Bg
    $fieldArgs = Get-HostFieldArgs
    $fieldArgs.Remove('InputLabel')
    $fieldArgs.InputSize = 12.5; $fieldArgs.Width = $ui.Width - 132
    $field = New-KitInputField @fieldArgs
    foreach ($c in $field.Controls) { $c.Margin = New-Object System.Windows.Forms.Padding(0); $joinRow.Controls.Add($c) }
    $Script:HubBox = $field.Box; $Script:HubBox.Tag = 'focus'
    $join = New-KitButton (L 'join.go') $true
    $join.AutoSize = $false; $join.Size = New-Object System.Drawing.Size(120, $ui.Control); $join.MinimumSize = $join.Size
    $join.Margin = New-Object System.Windows.Forms.Padding(12, 0, 0, 0)
    $joinRow.Controls.Add($join); $page.Tag = $join
    $page.Controls.Add($joinRow)
    $Script:HubError = New-KitLabel '' (New-KitFont 9.5) $ui.Error 8 0
    $Script:HubError.Visible = $false
    $page.Controls.Add($Script:HubError)
    $page.Controls.Add((New-KitLabel (L 'join.hint') (New-KitFont 9) $ui.Muted 8 0))
    $Script:JoinProbeFailed = $null
    $join.Add_Click({
        $ip = Get-IpFromText $Script:HubBox.Text
        $Script:HubError.Visible = $true
        if (-not $ip) { $Script:HubError.ForeColor = $Script:KitUi.Error; $Script:HubError.Text = (L 'join.invalid'); $Script:HubBox.Focus() | Out-Null; return }
        $address = if ($ip -match ':\d+$') { $ip } else { "${ip}:3074" }
        if ($Script:JoinProbeFailed -ne $address) {
            $Script:HubError.ForeColor = $Script:KitUi.Muted; $Script:HubError.Text = (L 'join.searching')
            $Script:KitHubForm.Cursor = [System.Windows.Forms.Cursors]::WaitCursor; [System.Windows.Forms.Application]::DoEvents()
            $ok = Test-HostMatch $address
            $Script:KitHubForm.Cursor = [System.Windows.Forms.Cursors]::Default
            if (-not $ok) {
                $Script:JoinProbeFailed = $address
                $Script:HubError.ForeColor = $Script:KitUi.Error; $Script:HubError.Text = (L 'join.notfound' $ip); return
            }
        }
        Save-HostUse ($ip -replace ':\d+$', '')
        Send-GameCommand "set onlinegame 0;set systemlink 1;connect $address"
        $Script:KitHubForm.Close()
    })

    $page.Controls.Add((New-KitDivider 20 16))
    $page.Controls.Add((New-KitSectionTitle (L 'hub.myip.short') 0))
    $radmin = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceAlias -like '*Radmin*' })[0]
    if ($radmin) {
        # Mesmo campo do IP do host, só para ler, com Copiar dentro
        $frame = New-Object System.Windows.Forms.Panel
        $frame.Size = New-Object System.Drawing.Size($ui.Width, $ui.Control); $frame.BackColor = $ui.Border; $frame.Padding = New-Object System.Windows.Forms.Padding(1)
        $frame.Margin = New-Object System.Windows.Forms.Padding(0, 10, 0, 0)
        $inner = New-Object System.Windows.Forms.Panel
        $inner.Dock = 'Fill'; $inner.BackColor = $ui.Surface
        $value = New-Object System.Windows.Forms.Label
        $value.Text = $radmin.IPAddress; $value.Dock = 'Fill'; $value.TextAlign = 'MiddleLeft'; $value.ForeColor = $ui.Text
        $value.Font = New-KitFont 12.5 'Bold' 'Segoe UI Semibold'; $value.Padding = New-Object System.Windows.Forms.Padding(12, 0, 0, 0)
        $copy = New-Object Bo1KitUi.KitFieldButton
        $copy.Dock = 'Right'; $copy.BackColor = $ui.Surface; $copy.Font = New-KitFont 10; $copy.Icon = 'copy'; $copy.Text = (L 'hub.myip.copy')
        $Script:HubMyIp = $radmin.IPAddress; $Script:HubCopy = $copy
        $Script:HubCopyTimer = New-Object System.Windows.Forms.Timer; $Script:HubCopyTimer.Interval = 1600
        $Script:HubCopyTimer.Add_Tick({ $Script:HubCopyTimer.Stop(); $Script:HubCopy.Icon = 'copy'; $Script:HubCopy.Text = (L 'hub.myip.copy') })
        $copy.Add_Click({
            Set-Clipboard -Value $Script:HubMyIp
            $Script:HubCopy.Icon = 'check'; $Script:HubCopy.Text = (L 'hub.myip.copied')
            $Script:HubCopyTimer.Stop(); $Script:HubCopyTimer.Start()
        })
        $inner.Controls.Add($value); $inner.Controls.Add($copy)
        $frame.Controls.Add($inner); $page.Controls.Add($frame)
        $page.Controls.Add((New-KitLabel (L 'hub.myip.hint2') (New-KitFont 9) $ui.Muted 8 0))
    } else {
        $page.Controls.Add((New-KitLabel (L 'hub.myip.none') (New-KitFont 9.5) $ui.Muted 6 0))
        $get = New-KitButton (L 'hub.myip.get') $false
        $get.Margin = New-Object System.Windows.Forms.Padding(0, 12, 0, 0)
        $get.Add_Click({ Start-Process 'https://www.radmin-vpn.com/' })
        $page.Controls.Add($get)
    }
}

function Update-HubControls {
    # Atualiza a aba Controles com os controles conectados agora.
    $pads = @(Get-KitPads)
    $key = $pads -join ','
    if ($key -eq $Script:HubPadsKey) { return }
    $Script:HubPadsKey = $key
    $Script:HubPads = $pads
    $Script:HubUpdating = $true
    if ($pads.Count) {
        $Script:HubP2.Items = [string[]]@($pads | ForEach-Object { L 'ctl.pad' ($_ + 1) })
        $current = Get-PlayerTwoPad
        $Script:HubP2.SelectedIndex = [Math]::Max(0, [array]::IndexOf($pads, $current))
        $Script:HubP2.Visible = $true; $Script:HubNoPad.Visible = $false
    } else {
        $Script:HubP2.Items = [string[]]@(); $Script:HubP2.SelectedIndex = -1
        $Script:HubP2.Visible = $false; $Script:HubNoPad.Visible = $true
    }
    $Script:HubUpdating = $false
    Update-HubPlayerOne
}

function Update-HubPlayerOne {
    $p2 = if ($Script:HubPads.Count -and $Script:HubP2.SelectedIndex -ge 0) { $Script:HubPads[$Script:HubP2.SelectedIndex] } else { -1 }
    # O jogador 1 fica com o teclado e com o 1º controle (slot 0), se ele não for do jogador 2
    $Script:HubP1.Text = if ($Script:HubPads -contains 0 -and $p2 -ne 0) { L 'ctl.p1.withpad' 1 } else { L 'ctl.keyboard' }
}

function New-HubPlayerRow([string] $number, [string] $name, $badge, $device) {
    $row = New-KitRow 64
    $tag = New-Object Bo1KitUi.KitPlayerTag
    $tag.Number = $number; $tag.Text = $name; $tag.Badge = $badge; $tag.BackColor = $Script:KitUi.Bg
    $tag.Font = New-KitFont 10.5 'Bold' 'Segoe UI Semibold'; $tag.Size = New-Object System.Drawing.Size(150, 40); $tag.Anchor = 'Left'
    $tag.Margin = New-Object System.Windows.Forms.Padding(0)
    $device.Anchor = 'Right'; $device.Margin = New-Object System.Windows.Forms.Padding(0)
    $row.Controls.Add($tag, 0, 0); $row.Controls.Add($device, 1, 0)
    return $row
}

function Add-HubControls($page) {
    $ui = $Script:KitUi
    $page.Controls.Add((New-KitLabel (L 'ctl.text') (New-KitFont 9.5) $ui.Muted 2 12))
    $p1 = New-Object Bo1KitUi.KitDeviceLabel
    $p1.Icon = 'keyboard'; $p1.BackColor = $ui.Bg; $p1.Font = New-KitFont 10.5; $p1.Size = New-Object System.Drawing.Size(288, 40)
    $Script:HubP1 = $p1
    $page.Controls.Add((New-KitDivider 0 0))
    $page.Controls.Add((New-HubPlayerRow '1' (L 'ctl.p1') $ui.Accent $p1))
    $page.Controls.Add((New-KitDivider 0 0))
    # Jogador 2: o select ou o aviso de nenhum controle, no mesmo lugar
    $slot = New-Object System.Windows.Forms.Panel
    $slot.Size = New-Object System.Drawing.Size(288, $ui.Control); $slot.BackColor = $ui.Bg
    $sel = New-Object Bo1KitUi.KitSelect
    $sel.Dock = 'Fill'; $sel.Font = New-KitFont 10.5; $sel.Icon = 'gamepad'; $sel.Tag = 'focus'
    $none = New-Object Bo1KitUi.KitDeviceLabel
    $none.Dock = 'Fill'; $none.Icon = 'gamepad'; $none.TextColor = $ui.Muted; $none.BackColor = $ui.Bg; $none.Font = New-KitFont 10.5
    $none.Text = (L 'ctl.nopad.short'); $none.Visible = $false
    $slot.Controls.Add($sel); $slot.Controls.Add($none)
    $Script:HubP2 = $sel; $Script:HubNoPad = $none
    $page.Controls.Add((New-HubPlayerRow '2' (L 'ctl.p2') ([System.Drawing.Color]::FromArgb(46, 120, 214)) $slot))
    $page.Controls.Add((New-KitDivider 0 0))
    $page.Controls.Add((New-KitLabel (L 'ctl.tip') (New-KitFont 9) $ui.Muted 14 0))
    $Script:HubPadsKey = $null
    $sel.Add_SelectedIndexChanged({
        if ($Script:HubUpdating -or $Script:HubP2.SelectedIndex -lt 0) { return }
        $slot = $Script:HubPads[$Script:HubP2.SelectedIndex]
        Set-Content -LiteralPath (Join-Path $dir 'controller-p2.txt') -Value $slot -Encoding ASCII
        Send-GameCommand "splitguest_controller $slot"
        Update-HubPlayerOne
    })
    Update-HubControls
    # controle ligado ou desligado com o painel aberto
    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 1000
    $timer.Add_Tick({ if (-not $Script:KitHubForm -or $Script:KitHubForm.IsDisposed) { return }; Update-HubControls })
    $timer.Start()
    $Script:HubTimer = $timer
}

function Add-HubHelp($page) {
    $ui = $Script:KitUi
    $page.Controls.Add((New-KitDivider 0 0))
    $report = New-KitButton (L 'thanks.report') $true
    $report.Tag = 'focus'
    $report.Add_Click({ $Script:KitHubForm.Hide(); try { Show-ReportDialog $null } finally { $Script:KitHubForm.Close() } })
    $guide = New-KitButton (L 'help.guide.open') $false
    $Script:HubReadme = if ($Script:KitLanguage -eq 'pt-BR') { "https://github.com/$repo/blob/main/README.pt-BR.md" } else { "https://github.com/$repo#readme" }
    $guide.Add_Click({ Start-Process $Script:HubReadme })
    $star = New-KitButton (L 'star.button') $false
    $star.Add_Click({ Start-Process "https://github.com/$repo" })
    # Os três botões com a mesma largura: a do maior texto no idioma atual
    $bw = [Math]::Max(150, (($report, $guide, $star | ForEach-Object { $_.GetPreferredSize([System.Drawing.Size]::Empty).Width }) | Measure-Object -Maximum).Maximum)
    foreach ($b in $report, $guide, $star) { $b.AutoSize = $false; $b.Size = New-Object System.Drawing.Size([int]$bw, $ui.Control) }
    $page.Controls.Add((New-KitActionRow (L 'help.report.title') (L 'help.report.text') $report)); $page.Tag = $report
    $page.Controls.Add((New-KitDivider 0 0))
    $page.Controls.Add((New-KitActionRow (L 'help.guide.title') (L 'help.guide.text') $guide))
    $page.Controls.Add((New-KitDivider 0 0))
    $page.Controls.Add((New-KitActionRow (L 'help.star.title') (L 'help.star.text') $star))
    $page.Controls.Add((New-KitDivider 0 0))
    $page.Controls.Add((New-KitLabel (L 'help.meta' (Get-InstalledTag)) (New-KitFont 9) $ui.Muted 16 0))
}

function Show-Hub([int] $Tab = 0) {
    try {
        Show-KitHub -IconPath $icon -Title 'OpenBLOPS Kit' -Heading 'OpenBLOPS Kit' -Tab $Tab -CloseLabel (L 'common.close') -Tabs @(
            @{ Name = (L 'hub.tab.online'); Build = { param($page) Add-HubOnline $page } },
            @{ Name = (L 'hub.tab.controls'); Build = { param($page) Add-HubControls $page } },
            @{ Name = (L 'hub.tab.help'); Build = { param($page) Add-HubHelp $page } }
        )
    } finally {
        if ($Script:HubTimer) { $Script:HubTimer.Stop(); $Script:HubTimer.Dispose(); $Script:HubTimer = $null }
    }
}

function Read-HostAddress {
    # Pede o IP do host. Devolve "ip:porta" ou $null se cancelar. Guarda os 8 últimos em hosts.txt, com a data em
    # que entraram e o último uso, mostrados na lista do campo. Antes de abrir o jogo, testa se há partida naquele IP.
    $hostsFile = Join-Path $dir 'hosts.txt'
    $legacy = Join-Path $dir 'last-host.txt'
    $recent = @(Read-KitHosts $hostsFile)
    if (-not $recent.Count -and (Test-Path -LiteralPath $legacy)) {
        $old = (Get-Content -Raw -LiteralPath $legacy).Trim()
        if (Test-IPv4Address $old) { $recent = @([pscustomobject]@{ Ip = $old; Added = $null; Used = $null }) }
    }
    $details = @($recent | ForEach-Object {
        if ($_.Used -and $_.Added) { L 'join.used' (Format-KitDay $_.Used) (Format-KitDay $_.Added) } else { '' }
    })
    # Se já tem um IP copiado (o amigo mandou no chat), ele entra direto no campo
    $clip = try { Get-IpFromText ([System.Windows.Forms.Clipboard]::GetText()) } catch { $null }
    $initial = if ($clip) { $clip } elseif ($recent.Count) { $recent[0].Ip } else { '' }
    $Script:JoinProbe = @{ Failed = $null }   # IP que já falhou: clicar em Entrar de novo tenta mesmo assim
    $Script:RemovedHosts = New-Object System.Collections.Generic.List[string]
    $Script:HostsFile = $hostsFile   # usados pelo X (o bloco roda dentro da janela, fora desta função)
    $dialog = @{
        IconPath = $icon; Title = (L 'join.title'); Heading = (L 'join.heading'); Text = (L 'join.text')
        InputLabel = (L 'join.label'); InputText = $initial; Placeholder = (L 'join.placeholder')
        PasteButton = $true; PasteLabel = (L 'join.paste'); PasteFilter = { param($t) $ip = Get-IpFromText $t; if ($ip) { $ip } else { $t } }
        Busy = (L 'join.searching'); Hint = ((L 'join.hint') + ' ' + (L 'join.hotkey')); Buttons = @((L 'join.go'), (L 'common.cancel'))
        Validate = {
            param($v)
            $ip = Get-IpFromText $v
            if (-not $ip) { return (L 'join.invalid') }
            $address = if ($ip -match ':\d+$') { $ip } else { "${ip}:3074" }
            if ($Script:JoinProbe.Failed -eq $address) { return $null }
            if (Test-HostMatch $address) { return $null }
            $Script:JoinProbe.Failed = $address
            return (L 'join.notfound' $ip)
        }
    }
    if ($recent.Count) {
        $dialog.Chips = @($recent | ForEach-Object Ip); if (($details -join '')) { $dialog.ChipsDetail = $details }
        $dialog.ChipRemoveTip = L 'join.remove.tip'
        $dialog.ChipRemove = {
            param($ip)
            $c = Show-KitDialog -IconPath $icon -Title (L 'join.title') -Heading (L 'join.remove.heading') -Text (L 'join.remove.text' $ip) `
                -Buttons (L 'join.remove.go'), (L 'common.cancel')
            if ($c.Index -ne 0) { return $false }
            $Script:RemovedHosts.Add($ip)
            $keep = @(Get-Content -LiteralPath $Script:HostsFile | Where-Object { ($_.Trim() -split "`t")[0] -ne $ip })
            Set-Content -LiteralPath $Script:HostsFile -Value $keep -Encoding ASCII
            return $true
        }
    }
    $r = Show-KitDialog @dialog
    if ($r.Index -ne 0) { return $null }
    $ip = Get-IpFromText $r.Input
    $recent = @($recent | Where-Object { $Script:RemovedHosts -notcontains $_.Ip })
    $today = (Get-Date).ToString('yyyy-MM-dd')
    $same = @($recent | Where-Object Ip -eq $ip)[0]
    $added = if ($same -and $same.Added) { $same.Added.ToString('yyyy-MM-dd') } else { $today }
    $lines = @("$ip`t$added`t$today") + @($recent | Where-Object Ip -ne $ip | ForEach-Object {
        if ($_.Added) { "$($_.Ip)`t$($_.Added.ToString('yyyy-MM-dd'))`t$($_.Used.ToString('yyyy-MM-dd'))" } else { $_.Ip }
    }) | Select-Object -First 8
    Set-Content -LiteralPath $hostsFile -Value $lines -Encoding ASCII
    if (Test-Path -LiteralPath $legacy) { Remove-Item -LiteralPath $legacy -Force -ErrorAction SilentlyContinue }
    if ($ip -match ':\d+$') { return $ip }
    return "${ip}:3074"
}




function Protect-Text([string] $text) {
    # Tira dados pessoais dos logs antes de publicar: pasta do usuário, nome do PC, IDs longos e parte dos IPs.
    if (-not $text) { return '' }
    $text = $text -replace '(?i)[A-Z]:\\Users\\[^\\\s"'']+', 'C:\Users\<usuario>'
    $text = $text -replace '(?im)^(Hostname|Alias):.*$', '$1: <pc>'
    $text = $text -replace [regex]::Escape($env:COMPUTERNAME), '<pc>'
    $text = $text -replace '\b\d{15,20}\b', '<id>'
    $text = [regex]::Replace($text, '\b(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})\b', {
        param($m)
        if ($m.Value -in '127.0.0.1', '0.0.0.0') { return $m.Value }
        return "$($m.Groups[1].Value).*.*.$($m.Groups[4].Value)"
    })
    return $text
}

function Get-CrashFacts([string] $consoleLog, [string[]] $assertLogs) {
    # Extrai o essencial: assert, exceção, erros de script e marcos de rede.
    $facts = [ordered]@{ Title = $null; Error = @(); Recent = @() }
    foreach ($a in @($assertLogs | Where-Object { $_ -and (Test-Path -LiteralPath $_) })) {
        $t = Get-Content -Raw -LiteralPath $a
        $file = if ($t -match 'File:\s*(.+)') { ($Matches[1].Trim() -split '\\')[-1] } else { '?' }
        $line = if ($t -match 'Line:\s*(\d+)') { $Matches[1] } else { '?' }
        $expr = if ($t -match 'Expression:\s*(.+)') { $Matches[1].Trim() } else { '' }
        $facts.Error += "assert em ${file}:$line  $expr"
        if (-not $facts.Title) { $facts.Title = "Assert em ${file}:$line ($expr)" }
    }
    if ($consoleLog -and (Test-Path -LiteralPath $consoleLog)) {
        $lines = Get-Content -LiteralPath $consoleLog
        $ex = ($lines | Select-String -Pattern '^Exception: (.+)$' | Select-Object -Last 1)
        if ($ex) {
            $addr = ($lines | Select-String -Pattern '^Exception Address: (.+)$' | Select-Object -Last 1)
            $facts.Error += "exceção: $($ex.Matches[0].Groups[1].Value) $(if ($addr) { 'em ' + $addr.Matches[0].Groups[1].Value })"
            $start = [Math]::Max(0, $ex.LineNumber - 12)
            $facts.Error += $lines[$start..([Math]::Min($lines.Count - 1, $ex.LineNumber + 18))]
            if (-not $facts.Title) { $facts.Title = "Crash $($ex.Matches[0].Groups[1].Value)" + $(if ($addr) { " em $($addr.Matches[0].Groups[1].Value)" }) }
        }
        $script = @($lines | Select-String -Pattern 'script runtime error' -Context 0, 3 | Select-Object -Last 3)
        foreach ($s in $script) { $facts.Error += $s.Context.PostContext[0..2] }
        $com = ($lines | Select-String -CaseSensitive -Pattern 'Com_ERROR:|^ERROR: |Com_Error|PLATFORM_DISCONNECTED' |
            Where-Object { $_.Line -notmatch 'Could not load|couldn.t (exec|open)' } | Select-Object -Last 5)
        foreach ($c in $com) { $facts.Error += $c.Line }
        if (-not $facts.Title -and $com) { $facts.Title = "Erro: " + (@($com)[-1].Line.Trim()) }
        $pattern = 'resolved to|connecting with|CG_ParseServerinfo|Directory host|SP map mode|map_rotate|forcing map_restart|Going from CS_|Waiting for server|disconnect'
        $facts.Recent = @($lines | Select-String -Pattern $pattern | Where-Object { $_.Line -notmatch '^\s+[A-Za-z_0-9]+ "|Could not load|dvar set' } |
            Select-Object -Last 25 | ForEach-Object { $_.Line })
    }
    if (-not $facts.Title) { $facts.Title = 'Problema relatado pelo kit' }
    return $facts
}

function Test-GameCrashed($process, [datetime] $started) {
    # Fechou com erro se: código de saída diferente de 0, um assert novo, ou exceção no log desta execução.
    if ($process.ExitCode -ne 0) { return $true }
    if (Get-ChildItem -LiteralPath $dir -Filter 'assert_*.log' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $started }) { return $true }
    $log = Join-Path $dir "main\console_mp_$($process.Id).log"
    return (Test-Path -LiteralPath $log) -and [bool](Select-String -LiteralPath $log -Pattern '^Exception: ' -Quiet)
}


function New-GitHubIssue([string] $Title, [string] $Body) {
    # Manda o relatório para o relay do kit (relay/worker.js), que guarda a chave do GitHub e abre a issue.
    # Devolve a issue (number, html_url), ou $null se o relay recusar ou estiver fora do ar.
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $payload = @{ title = $Title; body = $Body } | ConvertTo-Json -Depth 3
        return Invoke-RestMethod -Method Post -Uri $Script:ReportRelay -TimeoutSec 20 -UserAgent 'openblops-kit' `
            -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($payload))
    } catch {
        Write-Log "envio para o GitHub falhou: $($_.Exception.Message)"
        return $null
    }
}

function Open-GitHubIssueForm([string] $Title, [string] $Body, [string] $Template) {
    if ($Body.Length -gt 6500) { $Body = $Body.Substring(0, 6500) + "`n(cortado / truncated)" }
    $url = "https://github.com/$repo/issues/new?" + $(if ($Template) { "template=$Template&" }) +
        'title=' + [Uri]::EscapeDataString($Title) + '&body=' + [Uri]::EscapeDataString($Body)
    Start-Process $url
}

function Show-Sent($issue, [string] $heading, [string] $text) {
    $r = Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading $heading -Text $text -Buttons (L 'sent.github'), (L 'common.close')
    if ($r.Index -eq 0) { Start-Process $issue.html_url }
}

function Show-StarRequest([string] $heading, [string] $text) {
    # Estrela no GitHub: ajuda outras pessoas a acharem o kit (abre a página do projeto; a estrela é com a pessoa).
    $r = Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading $heading -Text $text -Buttons (L 'star.button'), (L 'common.close')
    if ($r.Index -eq 0) { Start-Process "https://github.com/$repo" }
}

function Send-CrashReport([string] $consoleLog, [string] $Description, [switch] $Quiet) {
    # Junta os logs (sem dados pessoais) e envia pelo relay; se ele falhar, abre o GitHub preenchido com um .zip dos logs.
    $mainDir = Join-Path $dir 'main'
    if (-not $consoleLog -or -not (Test-Path -LiteralPath $consoleLog)) {
        $consoleLog = Get-ChildItem -LiteralPath $mainDir -Filter 'console_mp_*.log' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
    }
    $since = (Get-Date).AddHours(-12)
    $asserts = @(Get-ChildItem -LiteralPath $dir -Filter 'assert_*.log' -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -gt $since } | Sort-Object LastWriteTime -Descending | Select-Object -First 3 -ExpandProperty FullName)
    $facts = Get-CrashFacts $consoleLog $asserts

    $version = (Get-Content -LiteralPath (Join-Path $dir 'VERSION.txt') -ErrorAction SilentlyContinue | Select-Object -First 2) -join ' / ' -replace '^kit:\s*'
    $os = (Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Caption) $($_.Version)" })
    $errorText = Protect-Text (($facts.Error | Select-Object -First 45) -join "`n")
    $recentText = Protect-Text ($facts.Recent -join "`n")
    $Description = Protect-Text $Description
    $title = if ($Description -and -not $facts.Error) { $Description } else { Protect-Text $facts.Title }
    if ($title.Length -gt 120) { $title = $title.Substring(0, 117) + '...' }
    $summary = @(
        '### O que aconteceu? / What happened?', '', $(if ($Description) { $Description } else { '_(não informado / not provided)_' }), '',
        '### Resumo automático / Automatic summary', '',
        "- Kit: $version", "- Windows: $os", "- Log: $(if ($consoleLog) { Split-Path $consoleLog -Leaf })", '',
        '#### Erro / Error', '```text', $(if ($errorText) { $errorText } else { '(nenhum erro encontrado nos logs)' }), '```', '',
        '#### Rede e mapa / Network and map', '```text', $(if ($recentText) { $recentText } else { '(nada)' }), '```'
    ) -join "`n"

    # 1) Envio pelo relay do kit (sem conta no GitHub)
    $tail = if ($consoleLog) { Protect-Text ((Get-Content -LiteralPath $consoleLog -Tail 250) -join "`n") } else { '' }
    $apiBody = $summary + "`n`n<details><summary>Últimas 250 linhas do log / Last 250 log lines</summary>`n`n``````text`n" + $tail +
        "`n```````n</details>`n`n_Enviado pelo iniciador do kit, com os logs sem dados pessoais. / Sent by the kit launcher._"
    $marker = "`n`n_Enviado pelo iniciador do kit, com os logs sem dados pessoais. / Sent by the kit launcher._"
    if ($apiBody.Length -gt 40000) { $apiBody = $apiBody.Substring(0, 40000) + "`n```````n(cortado / truncated)`n</details>" + $marker }
    $issue = New-GitHubIssue $title $apiBody
    if ($issue) {
        Write-Log "relatório enviado: issue #$($issue.number)"
        if (-not $Quiet) { Show-Sent $issue (L 'report.sent.heading') (L 'report.sent.text' $issue.number) }
        return
    }

    # 2) Relay fora do ar ou limite atingido: .zip dos logs na Área de Trabalho + GitHub preenchido
    $stamp = Get-Date -Format 'yyyyMMdd-HHmm'
    $work = Join-Path $env:TEMP "bo1-relatorio-$stamp"
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
    New-Item -ItemType Directory -Path $work | Out-Null
    $files = @($asserts) + @(Get-ChildItem -LiteralPath $mainDir -Filter 'console_mp_*.log' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 2 -ExpandProperty FullName)
    foreach ($extra in 'update.log', 'VERSION.txt', 'launch-args.txt') { $p = Join-Path $dir $extra; if (Test-Path -LiteralPath $p) { $files += $p } }
    foreach ($f in ($files | Where-Object { $_ } | Select-Object -Unique)) {
        Set-Content -LiteralPath (Join-Path $work (Split-Path $f -Leaf)) -Value (Protect-Text (Get-Content -Raw -LiteralPath $f)) -Encoding UTF8
    }
    $zip = Join-Path ([Environment]::GetFolderPath('Desktop')) "bo1-relatorio-$stamp.zip"
    Compress-Archive -Path (Join-Path $work '*') -DestinationPath $zip -Force
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    Open-GitHubIssueForm $title ($summary + "`n`nLogs: arraste o ``$(Split-Path $zip -Leaf)`` da Área de Trabalho para esta caixa. / Drag ``$(Split-Path $zip -Leaf)`` from your Desktop here.") 'crash-report.md'
    Start-Process explorer.exe -ArgumentList "/select,`"$zip`""
    Write-Log "relatório preparado para envio manual: $(Split-Path $zip -Leaf)"
    [void](Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading (L 'report.manual.heading') `
        -Text (L 'report.manual.text' (Split-Path $zip -Leaf)) -Details (L 'common.privacy') -Buttons (L 'report.manual.ok'))
}


function Show-ReportDialog([string] $consoleLog) {
    $r = Show-KitDialog -IconPath $icon -Title (L 'report.title') -Heading (L 'report.heading') -Text (L 'report.text') `
        -Details (L 'common.privacy') -InputText '' -Placeholder (L 'report.placeholder') -InputSize 11 `
        -Buttons (L 'report.send'), (L 'common.cancel')
    if ($r.Index -eq 0) { Send-CrashReport $consoleLog $r.Input }
}

function Show-AfterGame($process, [datetime] $started) {
    $consoleLog = Join-Path $dir "main\console_mp_$($process.Id).log"
    if (Test-Path -LiteralPath (Join-Path $dir 'noreport')) { return }
    if (Test-GameCrashed $process $started) {
        Write-Log "o jogo fechou com erro (código $($process.ExitCode))"
        if (Test-Path -LiteralPath (Join-Path $dir 'autoreport')) { Send-CrashReport $consoleLog '' -Quiet; return }
        $r = Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading (L 'crash.heading') -Text (L 'crash.text') `
            -Details (L 'common.privacy') -InputText '' -Placeholder (L 'crash.placeholder') -InputSize 11 `
            -Checkbox (L 'crash.always') -Buttons (L 'report.send'), (L 'common.later')
        if ($r.Index -ne 0) { return }
        if ($r.Checked) { Set-Content -LiteralPath (Join-Path $dir 'autoreport') -Value 'enviar relatórios de crash sem perguntar' -Encoding UTF8 }
        Send-CrashReport $consoleLog $r.Input
        return
    }
    # Fechou normalmente: agradece de vez em quando (partida de 10 min ou mais, no máximo a cada 3 dias)
    if (Test-Path -LiteralPath (Join-Path $dir 'nofeedback')) { return }
    if (((Get-Date) - $started).TotalMinutes -lt 10) { return }
    $stateFile = Join-Path $dir 'feedback-last.txt'
    if (Test-Path -LiteralPath $stateFile) {
        $last = [datetime]::MinValue
        if ([datetime]::TryParse((Get-Content -Raw -LiteralPath $stateFile).Trim(), [ref]$last) -and ((Get-Date) - $last).TotalDays -lt 3) { return }
    }
    Set-Content -LiteralPath $stateFile -Value (Get-Date -Format 's') -Encoding ASCII
    $r = Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading (L 'thanks.heading') -Text (L 'thanks.text') `
        -Link ((L 'thanks.message') + "|https://github.com/$repo/issues/new?labels=feedback&title=Feedback") `
        -Checkbox (L 'thanks.never') -Buttons (L 'star.button'), (L 'thanks.report'), (L 'common.close')
    if ($r.Checked) { Set-Content -LiteralPath (Join-Path $dir 'nofeedback') -Value 'nofeedback' -Encoding UTF8 }
    switch ($r.Index) {
        0 { Start-Process "https://github.com/$repo" }
        1 { Show-ReportDialog $consoleLog }
    }
}

function Test-SteamRefreshNeeded {
    # As entradas do kit no Steam estão num formato antigo (nome, alvo ou lista)? Só se o kit já está no Steam.
    if (Test-Path -LiteralPath (Join-Path $dir 'nosteamrefresh')) { return $false }
    if (-not (Test-Path -LiteralPath (Join-Path $dir 'setup\install.ps1'))) { return $false }
    $stamp = Join-Path $dir 'steam-layout.txt'
    if ((Test-Path -LiteralPath $stamp) -and (Get-Content -Raw -LiteralPath $stamp).Trim() -eq "$Script:SteamLayout $Script:KitLanguage") { return $false }
    $later = Join-Path $dir 'steam-refresh-later.txt'
    if (Test-Path -LiteralPath $later) {
        $when = [datetime]::MinValue
        if ([datetime]::TryParse((Get-Content -Raw -LiteralPath $later).Trim(), [ref]$when) -and ((Get-Date) - $when).TotalDays -lt 7) { return $false }
    }
    $key = Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
    if (-not $key -or -not $key.SteamPath) { return $false }
    $latin1 = [Text.Encoding]::GetEncoding(28591)
    foreach ($vdf in Get-ChildItem -Path (Join-Path $key.SteamPath 'userdata\*\config\shortcuts.vdf') -ErrorAction SilentlyContinue) {
        if ($latin1.GetString([IO.File]::ReadAllBytes($vdf.FullName)).Contains('(OpenBLOPS)')) { return $true }
    }
    return $false
}

function Show-SteamRefresh([switch] $BeforeGame) {
    # Oferece refazer as entradas do Steam. O Steam fecha e reabre, então roda num processo à parte (via WMI, fora da
    # árvore de processos do Steam), sem console. Antes do jogo, sai logo para o Steam fechar limpo e reabre o jogo depois.
    if (-not (Test-SteamRefreshNeeded)) { return }
    $r = Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading (L 'steam.refresh.heading') -Text (L 'steam.refresh.text') `
        -Buttons (L 'steam.refresh.go'), (L 'common.later')
    if ($r.Index -ne 0) {
        Set-Content -LiteralPath (Join-Path $dir 'steam-refresh-later.txt') -Value (Get-Date -Format 's') -Encoding ASCII
        Write-Log 'atualização da biblioteca do Steam adiada'
        return
    }
    $installer = Join-Path $dir 'setup\install.ps1'
    $relaunchArgs = if ($BeforeGame) { " -RelaunchGame $Game" + $(if ($Join) { ' -RelaunchJoin' } else { '' }) } else { '' }
    $cmd = "`"$(Join-Path $env:SystemRoot 'System32\conhost.exe')`" --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$installer`" -SteamRefresh -Yes -InstallDir `"$dir`"$relaunchArgs"
    $p = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = $dir }
    Write-Log "atualização da biblioteca do Steam iniciada (código $($p.ReturnValue))"
    if ($BeforeGame) { exit 0 }
}

if ($ShowIp) { Show-MyIp; exit 0 }
if ($Report) { Show-ReportDialog $null; exit 0 }

if (-not (Test-Path -LiteralPath (Join-Path $dir 'noupdate'))) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        # A página releases/latest redireciona para a tag mais nova. Ela não tem o limite de 60 consultas por hora
        # da API do GitHub sem login, que vários PCs na mesma rede esgotam rápido.
        $nextUrl = "https://github.com/$repo/releases/latest"
        $location = $null
        for ($hop = 0; $hop -lt 5; $hop++) {
            $request = [System.Net.HttpWebRequest]::Create($nextUrl)
            $request.AllowAutoRedirect = $false
            $request.UserAgent = 'openblops-kit'
            $request.Timeout = 5000
            $response = $request.GetResponse()
            try { $location = $response.Headers['Location'] } finally { $response.Close() }
            if (-not $location -or $location -match '/releases/tag/(v[0-9][0-9.]*)$') { break }
            $nextUrl = $location
        }
        if ($location -notmatch '/releases/tag/(v[0-9][0-9.]*)$') { throw "resposta inesperada do GitHub: '$location'" }
        $latest = $Matches[1]
        $installed = Get-InstalledTag
        if ((ConvertTo-KitVersion $latest) -gt (ConvertTo-KitVersion $installed)) {
            $answer = Show-KitDialog -IconPath $icon -Title (L 'update.title') -Heading (L 'update.heading') `
                -Text (L 'update.text' $latest $installed) -Link ((L 'update.changes') + "|https://github.com/$repo/releases/tag/$latest") `
                -Buttons (L 'update.go'), (L 'common.later')
            if ($answer.Index -eq 0) {
                $tmp = Join-Path $env:TEMP ('openblops-kit-' + $latest)
                if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
                New-Item -ItemType Directory -Path $tmp | Out-Null
                $zip = Join-Path $tmp 'kit.zip'
                Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$repo/releases/download/$latest/openblops-kit.zip" `
                    -OutFile $zip -TimeoutSec 180
                Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
                $installer = Join-Path $tmp 'openblops-kit\install.ps1'
                # captura a saída como texto e grava pelo Write-Log, para o update.log ficar todo em UTF-8
                $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $installer -Update -InstallDir $dir 2>&1 | Out-String
                $code = $LASTEXITCODE
                if ($output.Trim()) { Write-Log ('install -Update: ' + ($output.Trim() -replace '\s*\r?\n\s*', ' | ')) }
                if ($code) { throw "install.ps1 -Update terminou com código $code" }
                Write-Log "atualizado de $installed para $latest"
                Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
                # O iniciador novo (e as opções de tela novas) valem a partir daqui: reabre com os mesmos parâmetros.
                $exe = Join-Path $dir 'OpenBLOPSKit.exe'
                $extra = @('-Game', $Game) + $(if ($Join) { @('-Join') } else { @() })
                if (Test-Path -LiteralPath $exe) { Start-Process -FilePath $exe -ArgumentList $extra }
                else {
                    $relaunch = @('--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$(Join-Path $dir 'launch.ps1')`"") + $extra
                    Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\conhost.exe') -ArgumentList $relaunch
                }
                exit 0
            } else {
                Write-Log "atualização para $latest recusada"
            }
        }
    } catch {
        Write-Log "verificação de atualização falhou: $($_.Exception.Message)"
    }
}

try { Show-SteamRefresh -BeforeGame } catch { Write-Log "atualização do Steam falhou: $($_.Exception.Message)" }

function Get-VcRuntimeVersion {
    # O jogo é 32 bits: usa o MSVCP140.dll de SysWOW64 (ou System32 num Windows 32 bits).
    $sys = Join-Path $env:SystemRoot 'SysWOW64'
    if (-not (Test-Path -LiteralPath $sys)) { $sys = Join-Path $env:SystemRoot 'System32' }
    $dll = Join-Path $sys 'msvcp140.dll'
    if (-not (Test-Path -LiteralPath $dll)) { return $null }
    $v = (Get-Item -LiteralPath $dll).VersionInfo
    return [version]::new($v.FileMajorPart, $v.FileMinorPart, $v.FileBuildPart, $v.FilePrivatePart)
}

function Confirm-VcRuntime {
    # Os .exe são compilados com MSVC 14.4x: com um runtime anterior ao 14.40, o std::mutex quebra dentro do
    # MSVCP140.dll (0xC0000005) e o jogo fecha ao entrar numa partida.
    $min = [version]'14.40.0.0'
    $atual = Get-VcRuntimeVersion
    if ($atual -and $atual -ge $min) { return }
    $shown = if ($atual) { $atual.ToString() } else { '-' }
    Write-Log "Visual C++ x86 desatualizado ($shown); mínimo $min"
    $r = Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading (L 'vcrt.heading') -Text (L 'vcrt.text' $shown) `
        -Buttons (L 'vcrt.install'), (L 'common.later')
    if ($r.Index -ne 0) { return }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $setup = Join-Path $env:TEMP 'vc_redist.x86.exe'
        Invoke-WebRequest -Uri 'https://aka.ms/vs/17/release/vc_redist.x86.exe' -OutFile $setup -UseBasicParsing -TimeoutSec 180
        $sig = Get-AuthenticodeSignature -LiteralPath $setup
        if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { throw 'assinatura do instalador inválida' }
        $p = Start-Process -FilePath $setup -ArgumentList '/install', '/quiet', '/norestart' -Verb RunAs -Wait -PassThru
        Write-Log "vc_redist.x86 terminou com código $($p.ExitCode); agora $(Get-VcRuntimeVersion)"
        Remove-Item -LiteralPath $setup -Force -ErrorAction SilentlyContinue
        $depois = Get-VcRuntimeVersion
        if (-not $depois -or $depois -lt $min) { throw "versão continua $depois" }
    } catch {
        Write-Log "instalação do Visual C++ falhou: $($_.Exception.Message)"
        [void](Show-KitDialog -IconPath $icon -Title 'OpenBLOPS Kit' -Heading (L 'vcrt.heading') -Text (L 'vcrt.failed') -Buttons (L 'common.close'))
    }
}
try { Confirm-VcRuntime } catch { Write-Log "verificação do Visual C++ falhou: $($_.Exception.Message)" }

# Abre o jogo com as opções de tela gravadas pelo instalador e espera ele fechar.
$exe = Join-Path $dir $(if ($Game -eq 'mp') { 'OpenBLOPS-MP.exe' } else { 'OpenBLOPS.exe' })
$argsFile = Join-Path $dir 'launch-args.txt'
$gameArgs = if (Test-Path -LiteralPath $argsFile) { (Get-Content -Raw -LiteralPath $argsFile).Trim() } else { '' }
if ($Join) {
    # Mesmos ajustes que o navegador de servidores do jogo faz antes de conectar (sem systemlink 1, quem entra recebe
    # as informações da partida vazias e trava). O jogo só executa o connect quando o menu principal termina de
    # carregar, então não é preciso abrir o console nem estar no lobby.
    $address = Read-HostAddress
    if (-not $address) { exit 0 }
    $gameArgs = "$gameArgs +set onlinegame 0 +set systemlink 1 +connect $address".Trim()
    Write-Log "entrando na partida em $address"
}
# Split-screen: com 1 controle, ele vai para o jogador 2 e o teclado fica com o 1 (o padrão do jogo daria tudo ao 1)
try {
    $p2 = Get-PlayerTwoPad
    if ($p2 -ge 0) { $gameArgs = "$gameArgs +set splitguest_controller $p2".Trim(); Write-Log "jogador 2 no controle $($p2 + 1)" }
} catch { Write-Log "divisão dos controles falhou: $($_.Exception.Message)" }
$started = Get-Date
$process = if ($gameArgs) {
    Start-Process -FilePath $exe -ArgumentList $gameArgs -WorkingDirectory $dir -PassThru
} else {
    Start-Process -FilePath $exe -WorkingDirectory $dir -PassThru
}
# Enquanto o jogo roda: F6 abre o painel do kit por cima do jogo (Online, Controles, Ajuda).
$Script:GameProcess = $process
$Script:PanelOpen = $false
$hotkey = $null
try {
    $hotkey = New-Object Bo1KitUi.HotkeyWindow -ArgumentList 0, 0x75   # F6
    if (-not $hotkey.Registered) { Write-Log 'F6 já está em uso por outro programa; o painel dentro do jogo fica desligado' }
    $hotkey.add_Pressed({
        if ($Script:PanelOpen) { return }
        $Script:PanelOpen = $true
        try {
            Show-Hub
        } catch { Write-Log "painel do jogo falhou: $($_.Exception.Message)" }
        finally {
            $Script:PanelOpen = $false
            try { $Script:GameProcess.Refresh(); [void][Bo1KitUi.Native]::SetForegroundWindow($Script:GameProcess.MainWindowHandle) } catch { }
        }
    })
} catch { Write-Log "tecla F6 indisponível: $($_.Exception.Message)" }
$watch = New-Object System.Windows.Forms.Timer
$watch.Interval = 500
$watch.add_Tick({ if ($Script:GameProcess.HasExited -and -not $Script:PanelOpen) { $watch.Stop(); [System.Windows.Forms.Application]::ExitThread() } })
$watch.Start()
[System.Windows.Forms.Application]::Run()
if ($hotkey) { $hotkey.Dispose() }
$process.WaitForExit()

try { Show-AfterGame $process $started } catch { Write-Log "janela pós-jogo falhou: $($_.Exception.Message)" }
try { Show-SteamRefresh } catch { Write-Log "atualização do Steam falhou: $($_.Exception.Message)" }

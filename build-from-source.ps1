<#
.SYNOPSIS
  Recompila os executáveis de bin\ a partir do código do OpenBLOPS-NX (versão fixada em VERSION.txt).

.DESCRIPTION
  Precisa do Visual Studio 2022 Build Tools com "Desenvolvimento para desktop com C++" (traz MSVC e CMake) e do git.
  Baixa o DirectX SDK de junho/2010 da Microsoft (confere a assinatura digital) e o 7-Zip, só extraídos, sem instalar.
  Use -Commit para outra versão; todos que jogam juntos precisam da mesma.
#>
param(
    [string] $Commit,
    [string] $WorkDir = (Join-Path $env:LOCALAPPDATA 'OpenBLOPS-build'),
    [int] $Jobs = [Environment]::ProcessorCount
)
. (Join-Path $PSScriptRoot 'tools\common.ps1')

$repoUrl = 'https://github.com/HDErick/OpenBLOPS-NX'
if (-not $Commit) {
    $Commit = ([regex]::Match((Get-Content -Raw (Join-Path $PSScriptRoot 'VERSION.txt')), 'commit\s+([0-9a-f]{40})')).Groups[1].Value
}
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Step 'Ferramentas'
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = if (Test-Path $vswhere) { & $vswhere -latest -products * -version '[17.0,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath }
if (-not $vs) { throw 'Instale o Visual Studio 2022 Build Tools com "Desenvolvimento para desktop com C++".' }
$cmake = Join-Path $vs 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'
if (-not (Test-Path $cmake)) { throw "CMake não veio com o Visual Studio em $vs; adicione o componente 'C++ CMake tools'." }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'Instale o git.' }
Write-Ok "Visual Studio: $vs"

Write-Step 'DirectX SDK (junho/2010)'
$dx = Join-Path $WorkDir 'dxsdk\DXSDK'
if (-not (Test-Path (Join-Path $dx 'Lib\x86\d3dx9.lib'))) {
    $z = Join-Path $WorkDir '7zip\Files\7-Zip\7z.exe'
    if (-not (Test-Path $z)) {
        $msi = Join-Path $WorkDir '7z.msi'
        Invoke-WebRequest -UseBasicParsing 'https://www.7-zip.org/a/7z2301-x64.msi' -OutFile $msi
        Start-Process msiexec -Wait -ArgumentList '/a', "`"$msi`"", '/qn', "TARGETDIR=`"$(Join-Path $WorkDir '7zip')`""
    }
    $exe = Join-Path $WorkDir 'DXSDK_Jun10.exe'
    if (-not (Test-Path $exe)) {
        Invoke-WebRequest -UseBasicParsing 'https://download.microsoft.com/download/A/E/7/AE743F1F-632B-4809-87A9-AA1BB3458E31/DXSDK_Jun10.exe' -OutFile $exe
    }
    $sig = Get-AuthenticodeSignature $exe
    if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { throw 'Assinatura do DirectX SDK inválida; apague o arquivo e tente de novo.' }
    & $z x -y "-o$(Join-Path $WorkDir 'dxsdk')" $exe | Out-Null
}
Write-Ok $dx

Write-Step "OpenBLOPS-NX $Commit"
$src = Join-Path $WorkDir 'OpenBLOPS-NX'
if (-not (Test-Path (Join-Path $src '.git'))) { git clone $repoUrl $src }
git -C $src fetch --depth 1 origin $Commit
git -C $src checkout --force $Commit
# Correções do kit sobre o código original (patches\*.patch, em ordem)
$patches = @(Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'patches') -Filter '*.patch' -ErrorAction SilentlyContinue | Sort-Object Name)
foreach ($patch in $patches) {
    git -C $src apply --whitespace=nowarn $patch.FullName
    if ($LASTEXITCODE) { throw "O patch $($patch.Name) não se aplica ao commit $Commit." }
    Write-Ok "patch aplicado: $($patch.Name)"
}

Write-Step 'Compilando (32 bits, split-screen ligado)'
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $src 'tools\pc\build.ps1') -CMake $cmake -DirectXSdk $dx -Jobs $Jobs
if ($LASTEXITCODE) { throw 'A compilação falhou; veja o log acima.' }
$out = Join-Path $src 'build-nx\PC-build'
foreach ($f in 'OpenBLOPS.exe', 'OpenBLOPS-MP.exe') { Copy-Item (Join-Path $out $f) (Join-Path $PSScriptRoot 'bin') -Force }
# steam_api.dll fica só neste PC (.gitignore); o install.ps1 baixa o mesmo arquivo do OpenBLOPS-NX e confere o SHA-256
Copy-Item (Join-Path $src 'src\steam\redistributable_bin\steam_api.dll') (Join-Path $PSScriptRoot 'bin') -Force
Copy-Item (Join-Path $src 'LICENSE') (Join-Path $PSScriptRoot 'bin\LICENSE-OpenBLOPS-GPL3.txt') -Force

$hashes = Get-FileHash (Join-Path $PSScriptRoot 'bin\OpenBLOPS.exe'), (Join-Path $PSScriptRoot 'bin\OpenBLOPS-MP.exe'), (Join-Path $PSScriptRoot 'bin\steam_api.dll') -Algorithm SHA256
# a linha "kit: vX.Y.Z" é a versão do kit que o iniciador compara com as releases; mantém a atual
$kitLine = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'VERSION.txt') -ErrorAction SilentlyContinue | Where-Object { $_ -match '^kit:' } | Select-Object -First 1
$v = @()
if ($kitLine) { $v += $kitLine }
$v += @("OpenBLOPS-NX commit $Commit", "fonte: $repoUrl")
if ($patches.Count) { $v += 'patches do kit: ' + (($patches | ForEach-Object Name) -join ', ') }
$v += @("compilado: $(Get-Date -Format 'yyyy-MM-dd')", 'opções: Win32, Release, KISAK_DIRECT_CONNECT=ON, KISAK_EXPERIMENTAL_SPLITSCREEN=ON')
$v += $hashes | ForEach-Object { "sha256 $($_.Hash.ToLower())  $(Split-Path $_.Path -Leaf)" }
Set-Content -LiteralPath (Join-Path $PSScriptRoot 'VERSION.txt') -Value $v -Encoding UTF8
Write-Ok 'bin\ e VERSION.txt atualizados. Rode install.ps1 de novo em cada PC.'

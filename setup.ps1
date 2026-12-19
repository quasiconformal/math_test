param([switch]$SkipJuliaInstall)
$ErrorActionPreference = 'Stop'

# Installs Julia for the current user through the official Windows Store package.
if (-not (Get-Command julia -ErrorAction SilentlyContinue)) {
    if ($SkipJuliaInstall) { throw 'Julia が見つかりません。' }
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw 'winget が見つかりません。https://julialang.org/install/ から Julia を導入し、このスクリプトを再実行してください。'
    }
    Write-Host 'Julia の公式 Windows パッケージ（Juliaup）を導入します。'
    & winget install --id 9NJNWW8PVKMN --exact --source msstore --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { throw "Julia 導入に失敗しました (exit code $LASTEXITCODE)。Store が利用できない場合は README の手順を参照してください。" }
    $env:Path += ";$env:LOCALAPPDATA\Microsoft\WindowsApps"
}

$julia = Get-Command julia -ErrorAction SilentlyContinue
if (-not $julia) { throw 'Julia の導入後に PATH が反映されていません。新しい PowerShell を開いて再実行してください。' }
$juliaPath = $julia.Source

$channel = @()
if (Get-Command juliaup -ErrorAction SilentlyContinue) {
    & juliaup add 1.10
    if ($LASTEXITCODE -ne 0) { throw 'Julia 1.10 チャンネルの導入に失敗しました。' }
    $channel = @('+1.10')
}

Push-Location $PSScriptRoot
try {
    & $juliaPath @channel -e 'VERSION.major == 1 && VERSION.minor == 10 || exit(1)'
    if ($LASTEXITCODE -ne 0) { throw 'この環境では Julia 1.10 を使用してください。' }
    # Julia's native-code package caches are unsigned DLLs. Smart App Control
    # may block them, so use the portable .ji cache and check actual imports.
    & $juliaPath @channel --pkgimages=no --project=. -e 'using Pkg; Pkg.instantiate(); using Chevie, JSON'
    if ($LASTEXITCODE -ne 0) { throw "依存パッケージの導入または読み込みに失敗しました (exit code $LASTEXITCODE)。" }
}
finally { Pop-Location }

Write-Host '準備完了。ブラウザ画面は .\start.ps1 で起動できます。'

param([ValidateRange(1024, 65535)][int]$Port = 8080)
$ErrorActionPreference = 'Stop'
& "$PSScriptRoot\setup.ps1"

$channel = @()
if (Get-Command juliaup -ErrorAction SilentlyContinue) { $channel = @('+1.10') }
$julia = (Get-Command julia -ErrorAction Stop).Source
Push-Location $PSScriptRoot
try {
    Write-Host "ブラウザで http://127.0.0.1:$Port/ を開いてください。"
    & $julia @channel --pkgimages=no --project=. .\web.jl $Port
    if ($LASTEXITCODE -ne 0) { throw "ブラウザ画面の起動に失敗しました (exit code $LASTEXITCODE)。" }
}
finally { Pop-Location }

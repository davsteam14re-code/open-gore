# ============================================================
# OPEN GORE - build do aplicativo nativo (Windows)
# Gera dist\OpenGore.exe com PyInstaller (onefile + windowed).
# Uso:  .\build_gore.ps1
# ============================================================
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

Write-Host "== OPEN GORE - build ==" -ForegroundColor Red

Write-Host "`n[1/3] Gerando icone..." -ForegroundColor Yellow
python .\desktop\make_icon.py

Write-Host "`n[2/3] Limpando build anterior..." -ForegroundColor Yellow
Remove-Item -Recurse -Force .\build, .\dist -ErrorAction SilentlyContinue

Write-Host "`n[3/3] Empacotando com PyInstaller..." -ForegroundColor Yellow
python -m PyInstaller `
    --noconfirm --clean --onefile --windowed `
    --name OpenGore `
    --icon .\desktop\icon.ico `
    --distpath .\dist `
    --workpath .\build `
    --add-data "index.html;." `
    --add-data "style.css;." `
    --add-data "game.js;." `
    --add-data "lib\three.min.js;lib" `
    .\desktop\launcher.py

if (Test-Path .\dist\OpenGore.exe) {
    $exe = Get-Item .\dist\OpenGore.exe
    Write-Host "`nOK: $($exe.FullName) ($([math]::Round($exe.Length / 1MB, 1)) MB)" -ForegroundColor Green
} else {
    Write-Host "`nFALHOU: dist\OpenGore.exe nao foi gerado" -ForegroundColor Red
    exit 1
}
